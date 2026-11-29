#import "GLMController.h"
#import "GLMMainWindow.h"

static const NSTimeInterval PanelGrace = 2.0;

static NSURL *Canonical(NSURL *url) {
    return url.URLByStandardizingPath.URLByResolvingSymlinksInPath;
}

static BOOL LooksLikeGLM(NSBundle *bundle) {
    if (!bundle.bundleIdentifier.length ||
        [bundle.bundleIdentifier isEqualToString:@"org.qingaudio.GLMTray"] ||
        ![bundle.bundleURL.pathExtension.lowercaseString isEqualToString:@"app"] ||
        ![[NSFileManager defaultManager] isExecutableFileAtPath:bundle.executablePath]) return NO;
    NSArray *names = @[bundle.executableURL.lastPathComponent ?: @"",
                       [bundle objectForInfoDictionaryKey:@"CFBundleName"] ?: @"",
                       [bundle objectForInfoDictionaryKey:@"CFBundleDisplayName"] ?: @"",
                       bundle.bundleURL.lastPathComponent.stringByDeletingPathExtension ?: @""];
    for (NSString *name in names) {
        NSString *s = name.lowercaseString;
        if ([s containsString:@"genelec loudspeaker manager"] ||
            [s rangeOfString:@"^(genelec[ ._-]*)?glm([ ._-]*v?[0-9]+([._-][0-9]+)*)?$"
                     options:NSRegularExpressionSearch].location != NSNotFound) return YES;
    }
    return NO;
}

@implementation GLMController {
    NSUserDefaults *_defaults;
    NSString *_bundleID;
    NSURL *_selectedURL;
    NSRunningApplication *_target;
    NSTimeInterval _delay;
    NSTimer *_timer;
    BOOL _waitingForSwitch;
    BOOL _hidTarget;
    GLMMainWindow *_mainWindow;
    NSTimer *_panelTimer;
    NSUInteger _visibilityRequest;
}
@synthesize selectedURL = _selectedURL, target = _target;

- (instancetype)initWithDefaults:(NSUserDefaults *)defaults delay:(NSTimeInterval)delay {
    if ((self = [super init])) {
        _defaults = defaults;
        _delay = delay;
        [_defaults registerDefaults:@{@"AutoHide": @YES, @"KeepHidden": @YES}];
        NSDictionary *selection = [_defaults dictionaryForKey:@"GLMSelection"];
        if ([selection[@"path"] isKindOfClass:NSString.class] && [selection[@"id"] isKindOfClass:NSString.class]) {
            _selectedURL = Canonical([NSURL fileURLWithPath:selection[@"path"] isDirectory:YES]);
            _bundleID = [selection[@"id"] copy];
        }
        NSNotificationCenter *center = NSWorkspace.sharedWorkspace.notificationCenter;
        [center addObserver:self selector:@selector(launched:) name:NSWorkspaceDidLaunchApplicationNotification object:nil];
        [center addObserver:self selector:@selector(terminated:) name:NSWorkspaceDidTerminateApplicationNotification object:nil];
        [center addObserver:self selector:@selector(activated:) name:NSWorkspaceDidActivateApplicationNotification object:nil];
        [center addObserver:self selector:@selector(unhidden:) name:NSWorkspaceDidUnhideApplicationNotification object:nil];
        [self attachIfRunning];
    }
    return self;
}

- (BOOL)matches:(NSRunningApplication *)app {
    return app && !app.terminated && [_bundleID isEqualToString:app.bundleIdentifier] &&
           [_selectedURL isEqual:Canonical(app.bundleURL)];
}

- (void)cancelStartupHide {
    [_timer invalidate];
    _timer = nil;
    _waitingForSwitch = NO;
}
- (void)cancelPending {
    [self cancelStartupHide];
    [_panelTimer invalidate];
    _panelTimer = nil;
}

- (void)restoreOwnedHide {
    [self cancelPending];
    _visibilityRequest++;
    BOOL restoreApp = _hidTarget && _target.hidden && !_target.terminated;
    _hidTarget = NO;
    [_mainWindow restoreForUser:NO];
    if (restoreApp && ![_target unhide]) {
        // AppKit can decline unhide for a background caller. Activate the existing process only.
        [self activateTarget];
    }
}

- (BOOL)activateTarget {
    if (!_target || _target.terminated) return NO;
    if (@available(macOS 14.0, *)) {
        [NSApp yieldActivationToApplication:_target];
        return [_target activateWithOptions:NSApplicationActivateAllWindows];
    }
    return [_target activateWithOptions:NSApplicationActivateIgnoringOtherApps | NSApplicationActivateAllWindows];
}

- (BOOL)targetInForeground {
    NSRunningApplication *front = NSWorkspace.sharedWorkspace.frontmostApplication;
    return front ? [front isEqual:_target] : _target.active;
}

- (void)hideWhenInBackground {
    if (!_waitingForSwitch || !_target || _target.terminated) return;
    if ([self targetInForeground]) return;
    _waitingForSwitch = NO;
    [self hideTargetYieldingToForeground:YES completion:nil];
}

- (void)timerFired:(NSTimer *)sender {
    if (sender != _timer) return;
    _timer = nil;
    _waitingForSwitch = YES;
    [self hideWhenInBackground];
}

- (void)scheduleAutomaticHide {
    [self cancelStartupHide];
    if (!self.automaticallyHide || !_target || _target.terminated) return;
    _timer = [NSTimer timerWithTimeInterval:_delay target:self selector:@selector(timerFired:) userInfo:nil repeats:NO];
    [NSRunLoop.mainRunLoop addTimer:_timer forMode:NSRunLoopCommonModes];
}

- (void)attach:(NSRunningApplication *)app {
    if (![self matches:app] || [_target isEqual:app]) return;
    [self restoreOwnedHide];
    _target = app;
    __weak GLMController *weakSelf = self;
    _mainWindow = [[GLMMainWindow alloc] initWithPID:app.processIdentifier onChange:^{
        [weakSelf mainWindowChanged];
    }];
    [self scheduleAutomaticHide];
}

- (void)attachIfRunning {
    if (!_bundleID.length) return;
    for (NSRunningApplication *app in [NSRunningApplication runningApplicationsWithBundleIdentifier:_bundleID]) {
        if ([self matches:app]) { [self attach:app]; return; }
    }
}

- (BOOL)selectApplication:(NSURL *)url {
    NSURL *location = Canonical(url);
    NSBundle *bundle = location ? [NSBundle bundleWithURL:location] : nil;
    if (!LooksLikeGLM(bundle)) return NO;
    [self restoreOwnedHide];
    _target = nil;
    _mainWindow = nil;
    _bundleID = [bundle.bundleIdentifier copy];
    _selectedURL = location;
    [_defaults setObject:@{@"path": location.path, @"id": _bundleID} forKey:@"GLMSelection"];
    [self attachIfRunning];
    return YES;
}

- (BOOL)automaticallyHide { return [_defaults boolForKey:@"AutoHide"]; }
- (BOOL)keepHidden { return [_defaults boolForKey:@"KeepHidden"]; }
- (void)setKeepHidden:(BOOL)value {
    [_defaults setBool:value forKey:@"KeepHidden"];
    if (!value && _panelTimer) {
        [self cancelPending];
        _visibilityRequest++;
        if (!_target.hidden) _hidTarget = NO;
    }
}
- (BOOL)inBackground { return _target.hidden || _mainWindow.minimized; }
- (void)mainWindowChanged { [_mainWindow maintainMinimize:self.keepHidden]; }
- (NSURL *)validatedLaunchURL {
    if (!_selectedURL) return nil;
    NSBundle *bundle = [NSBundle bundleWithURL:_selectedURL];
    return LooksLikeGLM(bundle) && [_bundleID isEqualToString:bundle.bundleIdentifier] ? _selectedURL : nil;
}
- (void)setAutomaticallyHide:(BOOL)value {
    [_defaults setBool:value forKey:@"AutoHide"];
    [self scheduleAutomaticHide];
}

- (void)launched:(NSNotification *)note { [self attach:note.userInfo[NSWorkspaceApplicationKey]]; }
- (void)terminated:(NSNotification *)note {
    if (![_target isEqual:note.userInfo[NSWorkspaceApplicationKey]]) return;
    [self cancelPending];
    _hidTarget = NO;
    _mainWindow = nil;
    _target = nil;
    [self attachIfRunning];
}
- (void)activated:(NSNotification *)note {
    NSRunningApplication *app = note.userInfo[NSWorkspaceApplicationKey];
    if (!_target || _target.terminated) [self attach:app];
    if ([_target isEqual:app]) {
        [self mainWindowChanged];
        if (_hidTarget && self.keepHidden && !_target.hidden) [self allowPanelToDisplay];
    } else if (_waitingForSwitch) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self hideWhenInBackground]; });
    }
}

// App-wide hiding is the fallback when GLM's main window cannot be minimized.
// Let the native panel remain visible and invalidate retries from the previous hide.
- (void)allowPanelToDisplay {
    if (_panelTimer) {
        [self routedControlDidChange];
        return;
    }
    _visibilityRequest++;
    _panelTimer = [NSTimer timerWithTimeInterval:PanelGrace target:self selector:@selector(panelTimeElapsed:)
                                       userInfo:nil repeats:NO];
    [NSRunLoop.mainRunLoop addTimer:_panelTimer forMode:NSRunLoopCommonModes];
}

- (void)routedControlDidChange {
    if (_panelTimer) _panelTimer.fireDate = [NSDate dateWithTimeIntervalSinceNow:PanelGrace];
}

- (void)panelTimeElapsed:(NSTimer *)timer {
    if (timer != _panelTimer) return;
    _panelTimer = nil;
    if (_hidTarget && self.keepHidden && _target && !_target.hidden && !_target.terminated)
        [self hideTargetWithCompletion:nil];
}

- (void)unhidden:(NSNotification *)note {
    NSRunningApplication *app = note.userInfo[NSWorkspaceApplicationKey];
    if (!_target || _target.terminated) [self attach:app];
    if (![_target isEqual:app]) return;
    if (!_hidTarget) {
        // Launch Services may report unhide while starting GLM. Keep its initial hide scheduled.
        [self mainWindowChanged];
        return;
    }
    if (self.keepHidden) {
        [self allowPanelToDisplay];
        return;
    }
    [self cancelPending];
    _visibilityRequest++;
    _hidTarget = NO;
}

- (void)hideTargetWithCompletion:(void (^)(BOOL))completion {
    [self hideTargetYieldingToForeground:NO completion:completion];
}

- (void)hideTargetYieldingToForeground:(BOOL)yieldToForeground completion:(void (^)(BOOL))completion {
    [self cancelPending];
    NSRunningApplication *app = _target;
    if (!app || app.terminated || app.hidden) {
        if (completion) completion(app && !app.terminated && app.hidden);
        return;
    }
    NSUInteger request = ++_visibilityRequest;
    GLMWindowResult result = [_mainWindow minimize];
    if (result == GLMWindowMinimized) {
        _hidTarget = NO;
        if (completion) completion(YES);
        return;
    }
    if (result == GLMWindowHasDialog) {
        if (completion) completion(NO);
        return;
    }
    _hidTarget = YES;
    [app hide];
    // Workspace visibility is a run-loop snapshot. Confirm the transition after AppKit delivers it.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 400 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        if (request != self->_visibilityRequest || ![app isEqual:self->_target] || app.terminated) return;
        if (app.hidden) { if (completion) completion(YES); return; }
        if (yieldToForeground && [self targetInForeground]) { self->_hidTarget = NO; return; }
        [app hide];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 600 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
            if (request != self->_visibilityRequest || ![app isEqual:self->_target] || app.terminated) return;
            self->_hidTarget = app.hidden;
            if (completion) completion(app.hidden);
        });
    });
}

- (BOOL)showTarget {
    [self cancelPending];
    _visibilityRequest++;
    if (!_target || _target.terminated) return NO;
    _hidTarget = NO;
    BOOL unhidden = !_target.hidden || [_target unhide];
    BOOL restored = [_mainWindow restoreForUser:YES];
    if ([self activateTarget] && unhidden && restored) return YES;
    // A user explicitly asked to show GLM. Launch Services routes a reopen to this installation.
    NSURL *url = [self validatedLaunchURL];
    if (!url || ![self matches:_target]) return NO;
    NSWorkspaceOpenConfiguration *config = NSWorkspaceOpenConfiguration.configuration;
    config.createsNewApplicationInstance = NO;
    config.addsToRecentItems = NO;
    [NSWorkspace.sharedWorkspace openApplicationAtURL:url configuration:config completionHandler:nil];
    return YES;
}

- (void)stop {
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
    [self restoreOwnedHide];
    _mainWindow = nil;
    _target = nil;
}
@end
