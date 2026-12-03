#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>
#import <CoreMIDI/CoreMIDI.h>
#import <libproc.h>
#import <sys/resource.h>
#import "../GLMController.h"
#import "../GLMMainWindow.h"

static NSMutableArray<NSString *> *checks;
static void Check(BOOL ok, NSString *name) {
    if (!ok) { fprintf(stderr, "FAILED: %s\n", name.UTF8String); exit(1); }
    [checks addObject:name]; printf("PASS %s\n", name.UTF8String); fflush(stdout);
}

static BOOL Wait(NSTimeInterval timeout, BOOL (^check)(void)) {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:timeout];
    do {
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.04]];
        if (check()) return YES;
    } while (deadline.timeIntervalSinceNow > 0);
    return NO;
}

static void Spin(NSTimeInterval duration) { [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:duration]]; }
static NSDictionary *PanelState(NSRunningApplication *app, NSString *action) {
    NSString *readyFile = [NSString stringWithFormat:@"glmtray-ready-%d.txt", app.processIdentifier];
    NSString *ready = [NSTemporaryDirectory() stringByAppendingPathComponent:readyFile];
    if (![NSFileManager.defaultManager fileExistsAtPath:ready] &&
        !Wait(8, ^BOOL{ return [NSFileManager.defaultManager fileExistsAtPath:ready]; })) {
        NSLog(@"Fixture %d did not register its notification observer", app.processIdentifier);
        exit(1);
    }
    NSString *request = NSUUID.UUID.UUIDString;
    NSString *file = [NSString stringWithFormat:@"glmtray-panel-%d.json", app.processIdentifier];
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:file];
    [NSDistributedNotificationCenter.defaultCenter postNotificationName:@"org.qingaudio.GLMTray.TestPanel"
        object:[@(app.processIdentifier) stringValue] userInfo:@{@"action": action, @"id": request} deliverImmediately:YES];
    __block NSDictionary *state = nil;
    BOOL received = Wait(4, ^BOOL{
        NSData *reply = [NSData dataWithContentsOfFile:path];
        state = reply ? [NSJSONSerialization JSONObjectWithData:reply options:0 error:NULL] : nil;
        return [state[@"id"] isEqual:request];
    });
    if (!received) { NSLog(@"Fixture failed to answer %@", action); exit(1); }
    return state;
}

static BOOL WakeWithPanel(NSRunningApplication *app) {
    if (app.hidden) [app unhide];
    if (!Wait(1.6, ^BOOL{ return !app.hidden; })) {
        NSLog(@"External application unhide was not observed");
        return NO;
    }
    NSDictionary *initial = PanelState(app, @"panel");
    if ([initial[@"panel"] boolValue]) return YES;
    __block NSDictionary *last = initial;
    BOOL appeared = Wait(0.8, ^BOOL{
        last = PanelState(app, @"read");
        return [last[@"panel"] boolValue];
    });
    if (!appeared) NSLog(@"Fixture window state after unhide: %@", last);
    return appeared;
}

static void CheckExternalAX(NSRunningApplication *app) {
    PanelState(app, @"identify");
    Check(WakeWithPanel(app), @"AX fixture panel is visible before minimizing");
    GLMMainWindow *main = [[GLMMainWindow alloc] initWithPID:app.processIdentifier onChange:nil];
    Check([main minimize] == GLMWindowMinimized && main.ownsMinimize, @"Public Accessibility minimizes the separate fixture's main window");
    Spin(2.15);
    NSDictionary *state = PanelState(app, @"read");
    Check([state[@"mainMinimized"] boolValue] && [state[@"panel"] boolValue], @"The second process still displays its own panel while minimized");
    Check([main restoreForUser:NO] && Wait(4, ^BOOL{ return !main.minimized; }), @"Public Accessibility restores only the main window");
}
static NSRunningApplication *Open(NSURL *url, BOOL activate) {
    __block NSRunningApplication *result = nil;
    __block BOOL finished = NO;
    NSWorkspaceOpenConfiguration *cfg = NSWorkspaceOpenConfiguration.configuration;
    cfg.activates = activate;
    [NSWorkspace.sharedWorkspace openApplicationAtURL:url configuration:cfg completionHandler:^(NSRunningApplication *app, NSError *err) {
        if (err) NSLog(@"Open %@: %@", url, err);
        dispatch_async(dispatch_get_main_queue(), ^{ result = app; finished = YES; });
    }];
    if (!Wait(12, ^BOOL{ return finished && (result == nil || result.finishedLaunching); })) return nil;
    return result;
}

static BOOL SwitchAway(NSRunningApplication *fixture, NSURL *finderURL) {
    if (!fixture || !Open(finderURL, YES)) return NO;
    // macOS 14+ lets the foreground app yield focus. A background test driver cannot promise
    // that Finder itself will be chosen when another app is already in the foreground.
    PanelState(fixture, @"switchAway");
    BOOL background = Wait(6, ^BOOL{
        NSRunningApplication *front = NSWorkspace.sharedWorkspace.frontmostApplication;
        return front && front.processIdentifier != fixture.processIdentifier;
    });
    if (!background) NSLog(@"Focus after switch: foreground %@, fixture %d, active %d",
        NSWorkspace.sharedWorkspace.frontmostApplication.bundleIdentifier, fixture.processIdentifier, fixture.active);
    return background;
}

static void End(NSRunningApplication *app) {
    [app terminate];
    Check(Wait(12, ^BOOL{ return app.terminated; }), @"App exited normally");
}

static uint64_t CPU(pid_t pid) {
    struct rusage_info_v2 ru = {0};
    if (proc_pid_rusage(pid, RUSAGE_INFO_V2, (rusage_info_t *)&ru) < 0) { perror("proc_pid_rusage"); exit(2); }
    return ru.ri_user_time + ru.ri_system_time;
}

static NSDictionary *MeasureIdle(pid_t pid) {
    const NSUInteger n = NSProcessInfo.processInfo.activeProcessorCount;
    Spin(3);
    uint64_t initial = CPU(pid), last = initial;
    NSTimeInterval start = NSProcessInfo.processInfo.systemUptime, prior = start, now = start;
    double peak = 0;
    NSUInteger over = 0;
    NSMutableArray *aboveLimit = [NSMutableArray new];
    for (NSUInteger i = 0; i < 120; i++) {
        Spin(1);
        uint64_t cpu = CPU(pid);
        now = NSProcessInfo.processInfo.systemUptime;
        double pct = 100.0 * (cpu-last) / (1.0e9 * (now-prior) * n);
        peak = MAX(peak, pct);
        if (pct > 0.05) {
            over++;
            [aboveLimit addObject:@{@"sample": @(i + 1), @"percent": @(pct), @"cpuMilliseconds": @((cpu-last)/1.0e6)}];
        }
        prior = now; last = cpu;
    }
    return @{@"seconds": @(now-start), @"samples": @120, @"logicalCPUs": @(n),
             @"meanPercent": @(100.0 * (last-initial) / (1.0e9 * (now-start) * n)),
             @"maxPercent": @(peak), @"samplesAbove005": @(over), @"intervalsAbove005": aboveLimit};
}

int main(int argc, const char **argv) {
    @autoreleasepool {
        if (argc != 4) return 2;
        [NSApplication sharedApplication];
        checks = [NSMutableArray new];
        NSURL *fixture = [NSURL fileURLWithPath:@(argv[1]) isDirectory:YES];
        NSURL *helper = [NSURL fileURLWithPath:@(argv[2]) isDirectory:YES];
        NSString *domain = @"org.qingaudio.GLMTray.TestPreferences";
        NSUserDefaults *prefs = [[NSUserDefaults alloc] initWithSuiteName:domain];
        [prefs removePersistentDomainForName:domain];
        GLMController *c = [[GLMController alloc] initWithDefaults:prefs delay:0.6];
        Check(![c selectApplication:helper], @"Refuses to target itself");
        Check([c selectApplication:fixture] && c.validatedLaunchURL != nil && c.target == nil, @"Selects GLM without starting it");
        NSRunningApplication *a = Open(fixture, YES);
        Check(a && Wait(8, ^BOOL{ return [c.target isEqual:a] && a.active; }), @"Tracks the selected running app by identity and path");
        c.automaticallyHide = YES;
        // Reproduce the launch-time unhide that Launch Services can send after the attach.
        [NSWorkspace.sharedWorkspace.notificationCenter postNotificationName:NSWorkspaceDidUnhideApplicationNotification
            object:nil userInfo:@{NSWorkspaceApplicationKey:a}];
        Spin(1.2);
        Check(!a.hidden, @"Automatic hide leaves foreground GLM available");
        NSURL *finderURL = [NSWorkspace.sharedWorkspace URLForApplicationWithBundleIdentifier:@"com.apple.finder"];
        Check(finderURL != nil && SwitchAway(a, finderURL), @"Switches away from the GLM fixture");
        Check(Wait(8, ^BOOL{ return a.hidden; }), @"A launch-time unhide preserves automatic hide when switching away");
        Check([c showTarget] && Wait(6, ^BOOL{ return !a.hidden; }), @"Show restores the running GLM process");
        Spin(1.1);
        Check(!a.hidden, @"Manual show cancels the pending automatic hide");
        __block BOOL hideConfirmed = NO;
        [c hideTargetWithCompletion:^(BOOL hidden) { hideConfirmed = hidden; }];
        BOOL hid = Wait(5, ^BOOL{ return a.hidden && hideConfirmed; });
        if (!hid) NSLog(@"Hide state: selected=%d observed=%d hidden=%d active=%d confirmed=%d",
                        c.target.processIdentifier, a.processIdentifier, a.hidden, a.active, hideConfirmed);
        Check(hid && !a.terminated, @"Manual hide keeps the target alive");
        __block BOOL externalShow = NO;
        NSNotificationCenter *center = NSWorkspace.sharedWorkspace.notificationCenter;
        id observer = [center addObserverForName:NSWorkspaceDidUnhideApplicationNotification object:nil queue:nil
            usingBlock:^(NSNotification *note) { if ([a isEqual:note.userInfo[NSWorkspaceApplicationKey]]) externalShow = YES; }];
        Check(WakeWithPanel(a), @"External wake displays the independent native level panel");
        Spin(1.10);
        Check(externalShow && [PanelState(a, @"read")[@"panel"] boolValue], @"The native level panel remains visible after the first second");
        [c routedControlDidChange];
        Spin(1.05);
        Check([PanelState(a, @"read")[@"panel"] boolValue], @"A routed control extends panel visibility beyond the original two seconds");
        Check(Wait(4, ^BOOL{ return a.hidden; }), @"Fallback returns GLM to the background after the last control");
        [center removeObserver:observer];
        Check(WakeWithPanel(a), @"A new adjustment reopens the level panel");
        Check([c showTarget] && Wait(6,^BOOL{ return !a.hidden; }), @"Explicit Show releases the background hold");
        Spin(2.25); Check(!a.hidden, @"Explicit Show cancels an outstanding panel timer");
        [c hideTargetWithCompletion:nil];
        Check(Wait(5,^BOOL{ return a.hidden; }), @"Helper owns the last hide before exit");
        [c stop];
        Check(Wait(5, ^BOOL{ return !a.hidden && !a.terminated; }), @"Stopping the controller restores only its own hide");
        [a hide]; Check(Wait(5, ^BOOL{ return a.hidden; }), @"User hides GLM independently");
        c = [[GLMController alloc] initWithDefaults:prefs delay:0.5];
        Check([c.target isEqual:a], @"Selection persists and attaches to an already running app");
        [c stop]; Spin(0.4);
        Check(a.hidden, @"A previously hidden app stays hidden on helper exit");
        BOOL externalAX = AXIsProcessTrusted();
        if (externalAX) CheckExternalAX(a);
        End(a);

        // Exercise the installed release binary through Launch Services with the same preferences the picker writes.
        NSString *prodID = [NSBundle bundleWithURL:helper].bundleIdentifier;
        NSUserDefaults *actual = [[NSUserDefaults alloc] initWithSuiteName:prodID];
        [actual setObject:[prefs dictionaryForKey:@"GLMSelection"] forKey:@"GLMSelection"];
        [actual setBool:YES forKey:@"OfferedSelection"];
        [actual setBool:YES forKey:@"AutoHide"];
        MIDIClientRef idleClient = 0;
        MIDIEndpointRef idleKnob = 0;
        Check(MIDIClientCreateWithBlock(CFSTR("GLM Tray idle verification"), &idleClient, ^(const MIDINotification *n){}) == noErr &&
              MIDISourceCreateWithProtocol(idleClient, CFSTR("Idle test knob"), kMIDIProtocol_1_0, &idleKnob) == noErr,
              @"A Core MIDI knob is present during the installed helper idle measurement");
        CFStringRef rawName = NULL;
        if (MIDIObjectGetStringProperty(idleKnob,kMIDIPropertyDisplayName,&rawName) != noErr || !rawName)
            MIDIObjectGetStringProperty(idleKnob,kMIDIPropertyName,&rawName);
        NSString *idleName = CFBridgingRelease(rawName);
        Check(idleName.length > 0, @"The idle knob has a selectable Core MIDI device name");
        [actual setObject:@{idleName: @1} forKey:@"MIDISources"];
        [actual setBool:YES forKey:@"MIDIEnabled"];
        [actual synchronize];
        NSRunningApplication *resident = Open(helper, NO);
        Check(resident && resident.activationPolicy == NSApplicationActivationPolicyAccessory, @"Installed release runs as a menu-bar agent");
        Check([NSRunningApplication runningApplicationsWithBundleIdentifier:[NSBundle bundleWithURL:fixture].bundleIdentifier].count == 0,
              @"Starting the installed helper leaves GLM stopped");
        a = Open(fixture, NO);
        Check(SwitchAway(a, finderURL) && Wait(22, ^BOOL{ return a.hidden; }), @"Installed release automatically hides GLM");
        NSTimeInterval adjustment = NSProcessInfo.processInfo.systemUptime;
        Check(WakeWithPanel(a), @"An external adjustment opens the panel with the installed helper running");
        // The app-wide grace period starts at unhide. IPC and Launch Services can spend
        // part of it reporting the panel; sample 1.15 s after the adjustment itself.
        NSTimeInterval remaining = adjustment + 1.15 - NSProcessInfo.processInfo.systemUptime;
        if (remaining > 0) Spin(remaining);
        Check([PanelState(a, @"read")[@"panel"] boolValue], @"The installed helper gives the panel time to be read");
        Check(Wait(5, ^BOOL{ return a.hidden; }), @"The installed helper returns to the background after feedback");
        pid_t pid = resident.processIdentifier;
        NSDictionary *idle = MeasureIdle(pid);
        NSLog(@"Installed helper idle measurement: %@", idle);
        NSRunningApplication *reopened = Open(helper, YES);
        Check(reopened.processIdentifier == pid && Wait(6, ^BOOL{ return !a.hidden; }), @"Reopening the installed helper shows GLM with one running helper");
        End(a);
        a = Open(fixture, NO);
        Check(SwitchAway(a, finderURL), @"The relaunched fixture has yielded focus to another app");
        BOOL followed = Wait(22, ^BOOL{ return a.hidden; });
        if (!followed) NSLog(@"Replacement process %d, active %d, foreground %@, resident alive %d, fixture %@",
            a.processIdentifier, a.active, NSWorkspace.sharedWorkspace.frontmostApplication.bundleIdentifier,
            !resident.terminated, PanelState(a, @"read"));
        Check(followed, @"Installed helper follows a replacement GLM process");
        End(resident);
        Check(Wait(5, ^BOOL{ return !a.hidden && !a.terminated; }), @"Quitting the installed helper restores GLM without terminating it");
        End(a);
        MIDIClientDispose(idleClient);
        NSDictionary *report = @{@"passed": @YES, @"checks": checks, @"idle": idle, @"externalAXVerified": @(externalAX),
            @"idleRouting": @"enabled with a selected Core MIDI virtual knob",
            @"version": [[NSBundle bundleWithURL:helper] objectForInfoDictionaryKey:@"CFBundleShortVersionString"],
            @"platform": NSProcessInfo.processInfo.operatingSystemVersionString,
            @"commit": NSProcessInfo.processInfo.environment[@"GITHUB_SHA"] ?: @"local"};
        NSData *json = [NSJSONSerialization dataWithJSONObject:report options:NSJSONWritingPrettyPrinted error:NULL];
        if (![json writeToFile:@(argv[3]) atomically:YES]) return 2;
    }
    return 0;
}
