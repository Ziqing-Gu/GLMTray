#import "GLMMainWindow.h"
#import <ApplicationServices/ApplicationServices.h>

@interface GLMMainWindow ()
- (void)windowNotification:(CFStringRef)name element:(AXUIElementRef)element;
@end

static void WindowChanged(AXObserverRef observer, AXUIElementRef element, CFStringRef name, void *context) {
    [(__bridge GLMMainWindow *)context windowNotification:name element:element];
}

@implementation GLMMainWindow {
    pid_t _pid;
    AXUIElementRef _application;
    AXObserverRef _observer;
    id _owned;
    void (^_change)(void);
}

- (instancetype)initWithPID:(pid_t)pid onChange:(void (^)(void))change {
    if ((self = [super init])) {
        _pid = pid;
        _application = AXUIElementCreateApplication(pid);
        if (_application) AXUIElementSetMessagingTimeout(_application, 0.3);
        _change = [change copy];
    }
    return self;
}

- (id)value:(CFStringRef)attribute on:(id)element {
    if (!element) return nil;
    CFTypeRef result = NULL;
    AXError error = AXUIElementCopyAttributeValue((__bridge AXUIElementRef)element, attribute, &result);
    return error == kAXErrorSuccess ? CFBridgingRelease(result) : nil;
}

- (NSArray *)windows {
    if (!AXIsProcessTrusted() || !_application) return nil;
    id windows = [self value:kAXWindowsAttribute on:(__bridge id)_application];
    if (![windows isKindOfClass:NSArray.class]) return nil;
    for (id window in windows) AXUIElementSetMessagingTimeout((__bridge AXUIElementRef)window, 0.3);
    return windows;
}

- (id)mainWindowIn:(NSArray *)windows {
    id match = nil;
    for (id window in windows) {
        if (![[self value:kAXRoleAttribute on:window] isEqual:(__bridge NSString *)kAXWindowRole]) continue;
        NSString *subrole = [self value:kAXSubroleAttribute on:window];
        if ([subrole isEqual:(__bridge NSString *)kAXFloatingWindowSubrole] ||
            [subrole isEqual:(__bridge NSString *)kAXDialogSubrole] ||
            [subrole isEqual:(__bridge NSString *)kAXSystemDialogSubrole]) continue;
        NSString *title = [self value:kAXTitleAttribute on:window];
        if (![title isKindOfClass:NSString.class]) continue;
        // Matches the GLM title, including the version and optional [setup.sam].
        // The meter, settings and setup dialogs are independently titled windows.
        NSString *pattern = @"^\\s*(?:Genelec\\s+)?GLM\\s*(?:v?\\d+(?:\\.\\d+)*\\s*)?(?:\\[[^\\r\\n]*\\]\\s*)?\\*?\\s*$";
        if ([title rangeOfString:pattern options:NSRegularExpressionSearch | NSCaseInsensitiveSearch].location == NSNotFound) continue;
        if (match) return nil;
        match = window;
    }
    return match;
}

- (BOOL)dialogOpenIn:(NSArray *)windows {
    for (id window in windows) {
        if ([[self value:kAXModalAttribute on:window] boolValue]) return YES;
        if ([[self value:kAXRoleAttribute on:window] isEqual:(__bridge NSString *)kAXSheetRole]) return YES;
        NSArray *children = [self value:kAXChildrenAttribute on:window];
        for (id child in children) {
            if ([[self value:kAXRoleAttribute on:child] isEqual:(__bridge NSString *)kAXSheetRole]) return YES;
        }
    }
    return NO;
}

- (BOOL)setMinimized:(BOOL)flag on:(id)window {
    AXUIElementRef element = (__bridge AXUIElementRef)window;
    Boolean writable = false;
    return AXUIElementIsAttributeSettable(element, kAXMinimizedAttribute, &writable) == kAXErrorSuccess && writable &&
           AXUIElementSetAttributeValue(element, kAXMinimizedAttribute, flag ? kCFBooleanTrue : kCFBooleanFalse) == kAXErrorSuccess;
}

- (void)forgetWindow {
    if (_observer) {
        CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(_observer), kCFRunLoopCommonModes);
        CFRelease(_observer);
        _observer = NULL;
    }
    _owned = nil;
}

- (void)observeWindow:(id)window {
    if (AXObserverCreate(_pid, WindowChanged, &_observer) != kAXErrorSuccess) return;
    void *context = (__bridge void *)self;
    AXUIElementRef element = (__bridge AXUIElementRef)window;
    AXObserverAddNotification(_observer, element, kAXWindowDeminiaturizedNotification, context);
    AXObserverAddNotification(_observer, element, kAXUIElementDestroyedNotification, context);
    AXObserverAddNotification(_observer, _application, kAXMainWindowChangedNotification, context);
    CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(_observer), kCFRunLoopCommonModes);
}

- (void)windowNotification:(CFStringRef)name element:(AXUIElementRef)element {
    if (CFEqual(name, kAXUIElementDestroyedNotification)) {
        if ([_owned isEqual:(__bridge id)element]) [self forgetWindow];
    } else if (_owned && _change) {
        _change();
    }
}

- (BOOL)ownsMinimize { return _owned != nil; }

- (BOOL)minimized {
    id window = _owned ?: [self mainWindowIn:[self windows]];
    return window && [[self value:kAXMinimizedAttribute on:window] boolValue];
}

- (GLMWindowResult)minimize {
    NSArray *windows = [self windows];
    if ([self dialogOpenIn:windows]) return GLMWindowHasDialog;
    id window = [self mainWindowIn:windows];
    if (!window) return GLMWindowUnavailable;
    NSNumber *minimized = [self value:kAXMinimizedAttribute on:window];
    if (![minimized isKindOfClass:NSNumber.class]) return GLMWindowUnavailable;
    if (minimized.boolValue) return GLMWindowMinimized; // Leave a user's existing minimize alone on quit.
    if (![self setMinimized:YES on:window]) return GLMWindowUnavailable;
    if (![_owned isEqual:window]) {
        [self forgetWindow];
        _owned = window;
        [self observeWindow:window];
    }
    return GLMWindowMinimized;
}

- (void)maintainMinimize:(BOOL)hold {
    if (!_owned) return;
    NSNumber *state = [self value:kAXMinimizedAttribute on:_owned];
    if (!state || state.boolValue) return;
    if (!hold) { [self forgetWindow]; return; }
    NSArray *windows = [self windows];
    if ([windows containsObject:_owned] && ![self dialogOpenIn:windows]) [self setMinimized:YES on:_owned];
}

- (BOOL)restoreForUser:(BOOL)explicitShow {
    id window = _owned ?: (explicitShow ? [self mainWindowIn:[self windows]] : nil);
    [self forgetWindow]; // Release the background hold before restoring an intentional Show.
    if (!window || ![[self value:kAXMinimizedAttribute on:window] boolValue]) return YES;
    return [self setMinimized:NO on:window];
}

- (void)dealloc {
    [self forgetWindow];
    if (_application) CFRelease(_application);
}
@end
