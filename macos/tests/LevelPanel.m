#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>
#import "../GLMMainWindow.h"

// Keep window selection, ownership and restoration in the production implementation.
// For a runner without external Accessibility consent, operate its own AppKit windows directly.
@interface LocalWindowAccess : GLMMainWindow
@property(copy) NSArray<NSWindow *> *available;
@end
@implementation LocalWindowAccess
- (NSArray *)windows { return self.available; }
- (id)value:(CFStringRef)key on:(NSWindow *)window {
    if (CFEqual(key, kAXRoleAttribute)) return (__bridge NSString *)(window.sheetParent ? kAXSheetRole : kAXWindowRole);
    if (CFEqual(key, kAXSubroleAttribute)) return (__bridge NSString *)([window isKindOfClass:NSPanel.class] ?
                                                                           kAXFloatingWindowSubrole : kAXStandardWindowSubrole);
    if (CFEqual(key, kAXTitleAttribute)) return window.title;
    if (CFEqual(key, kAXChildrenAttribute)) return window.sheets;
    if (CFEqual(key, kAXMinimizedAttribute)) return @(window.miniaturized);
    return nil;
}
- (void)observeWindow:(id)window {}
- (BOOL)setMinimized:(BOOL)flag on:(NSWindow *)window {
    if (flag) [window miniaturize:nil]; else [window deminiaturize:nil];
    return YES;
}
@end

static NSMutableArray *checks;
static void Check(BOOL pass, NSString *name) {
    NSLog(@"%@ %@", pass ? @"PASS" : @"FAIL", name);
    if (!pass) exit(1);
    [checks addObject:name];
}
static void Spin(double seconds) {
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:seconds]];
}

int main(int argc, const char **argv) {
    @autoreleasepool {
        if (argc != 2) return 2;
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [NSApp finishLaunching];
        checks = [NSMutableArray new];
        NSRect rect = NSMakeRect(40, 200, 380, 150);
        NSWindowStyleMask style = NSWindowStyleMaskTitled | NSWindowStyleMaskMiniaturizable;
        NSWindow *main = [[NSWindow alloc] initWithContentRect:rect styleMask:style backing:NSBackingStoreBuffered defer:NO];
        main.title = @"GLM  5.2.0 [ Studio.sam ]";
        [main makeKeyAndOrderFront:nil];
        NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSOffsetRect(rect, 420, 0)
            styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
        panel.title = @"Level Panel";
        panel.hidesOnDeactivate = NO;
        panel.floatingPanel = YES;
        [panel orderFrontRegardless];
        LocalWindowAccess *access = [[LocalWindowAccess alloc] initWithPID:NSProcessInfo.processInfo.processIdentifier onChange:nil];
        access.available = @[panel, main];
        Check([access minimize] == GLMWindowMinimized && access.ownsMinimize, @"Only the recognized GLM main window is selected");
        Spin(2.15);
        Check(main.miniaturized && panel.visible && !panel.miniaturized, @"The independent native panel remains on screen for over two seconds");
        [main deminiaturize:nil]; Spin(0.4);
        [access maintainMinimize:YES]; Spin(0.4);
        Check(main.miniaturized && panel.visible, @"An external main-window restore is re-minimized without closing the panel");
        Check([access restoreForUser:YES], @"Explicit Show restores the main window");
        Spin(0.4); [access maintainMinimize:YES];
        Check(!main.miniaturized && !access.ownsMinimize && panel.visible, @"The released window stays available");
        [main miniaturize:nil]; Spin(0.4);
        Check([access minimize] == GLMWindowMinimized && !access.ownsMinimize && [access restoreForUser:NO] && main.miniaturized,
              @"Quitting preserves an existing user minimize");
        [access restoreForUser:YES]; Spin(0.4);
        NSWindow *second = [[NSWindow alloc] initWithContentRect:rect styleMask:style backing:NSBackingStoreBuffered defer:NO];
        second.title = @"GLM 5.2.0 [ Second.sam ]";
        access.available = @[main, panel, second];
        Check([access minimize] == GLMWindowUnavailable && !main.miniaturized, @"Ambiguous main windows are left alone");
        access.available = @[panel];
        Check([access minimize] == GLMWindowUnavailable && panel.visible, @"A floating panel alone is never minimized");
        access.available = @[panel, main];
        [main beginSheet:second completionHandler:nil]; Spin(0.35);
        Check([access minimize] == GLMWindowHasDialog && !main.miniaturized, @"A sheet takes precedence over automatic minimizing");
        [main endSheet:second];
        NSData *data = [NSJSONSerialization dataWithJSONObject:checks options:0 error:NULL];
        return [data writeToFile:@(argv[1]) atomically:YES] ? 0 : 2;
    }
}
