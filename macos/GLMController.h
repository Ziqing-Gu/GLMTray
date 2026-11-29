#import <AppKit/AppKit.h>

@interface GLMController : NSObject
@property(nonatomic, readonly) NSURL *selectedURL;
@property(nonatomic, readonly) NSRunningApplication *target;
@property(nonatomic) BOOL automaticallyHide;
@property(nonatomic) BOOL keepHidden;
@property(nonatomic, readonly) BOOL inBackground;
- (void)routedControlDidChange;

- (instancetype)initWithDefaults:(NSUserDefaults *)defaults delay:(NSTimeInterval)delay;
- (BOOL)selectApplication:(NSURL *)url;
- (NSURL *)validatedLaunchURL;
- (BOOL)showTarget;
- (void)hideTargetWithCompletion:(void (^)(BOOL hidden))completion;
- (void)stop;
@end
