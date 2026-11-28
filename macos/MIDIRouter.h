#import <AppKit/AppKit.h>
@interface GLMMIDIRouter : NSObject <NSMenuDelegate>
- (instancetype)initWithDefaults:(NSUserDefaults *)defaults;
@property(nonatomic) BOOL enabled;
@property(nonatomic, readonly) NSMenu *menu;
- (void)setMode:(NSInteger)mode forSource:(NSString *)name;
- (void)refresh;
- (void)stop;
@end
