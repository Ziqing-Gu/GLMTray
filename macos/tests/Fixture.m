#import <AppKit/AppKit.h>
#include <stdlib.h>

@interface Fixture : NSObject <NSApplicationDelegate>
@end
@implementation Fixture {
    NSWindow *_window;
    NSPanel *_panel;
}
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(200, 200, 320, 120)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable
        backing:NSBackingStoreBuffered defer:NO];
    _window.title = @"GLM Tray integration fixture";
    [_window orderFront:nil];
    _panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(580, 200, 200, 90)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
    _panel.title = @"Level Panel";
    _panel.floatingPanel = YES;
    _panel.hidesOnDeactivate = NO;
    NSTextField *reading = [NSTextField labelWithString:@"−23.0 dB"];
    reading.frame = NSMakeRect(18, 18, 150, 35);
    [_panel.contentView addSubview:reading];
    NSString *process = [@(NSProcessInfo.processInfo.processIdentifier) stringValue];
    [NSDistributedNotificationCenter.defaultCenter addObserver:self selector:@selector(probe:)
        name:@"org.qingaudio.GLMTray.TestPanel" object:process suspensionBehavior:NSNotificationSuspensionBehaviorDeliverImmediately];
    NSString *ready = [NSString stringWithFormat:@"glmtray-ready-%@.txt", process];
    if (![[NSData data] writeToFile:[NSTemporaryDirectory() stringByAppendingPathComponent:ready]
                           options:NSDataWritingAtomic error:NULL]) exit(2);
}
- (void)applicationWillTerminate:(NSNotification *)note {
    NSString *ready = [NSString stringWithFormat:@"glmtray-ready-%d.txt", NSProcessInfo.processInfo.processIdentifier];
    [NSFileManager.defaultManager removeItemAtPath:[NSTemporaryDirectory() stringByAppendingPathComponent:ready] error:NULL];
}
- (void)probe:(NSNotification *)note {
    NSString *action = note.userInfo[@"action"];
    if ([action isEqual:@"panel"]) {
        if (NSApp.hidden) [NSApp unhideWithoutActivation];
        [_panel orderFrontRegardless];
    } else if ([action isEqual:@"identify"]) {
        _window.title = @"GLM  5.2.0 [ studio.sam ]";
    } else if ([action isEqual:@"switchAway"]) {
        NSRunningApplication *finder = [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.finder"].firstObject;
        if (finder) {
            if (@available(macOS 14.0, *)) {
                [NSApp yieldActivationToApplication:finder];
                [finder activateWithOptions:NSApplicationActivateAllWindows];
            } else {
                [finder activateWithOptions:NSApplicationActivateAllWindows | NSApplicationActivateIgnoringOtherApps];
            }
        }
    }
    NSDictionary *state = @{@"id": note.userInfo[@"id"], @"panel": @(_panel.visible && !NSApp.hidden),
                            @"mainMinimized": @(_window.miniaturized), @"hidden": @(NSApp.hidden)};
    NSString *name = [NSString stringWithFormat:@"glmtray-panel-%d.json", NSProcessInfo.processInfo.processIdentifier];
    NSData *data = [NSJSONSerialization dataWithJSONObject:state options:0 error:NULL];
    [data writeToFile:[NSTemporaryDirectory() stringByAppendingPathComponent:name] atomically:YES];
}
@end
int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        __attribute__((objc_precise_lifetime)) Fixture *delegate = [Fixture new];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
