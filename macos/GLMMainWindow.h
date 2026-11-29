#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, GLMWindowResult) {
    GLMWindowUnavailable,
    GLMWindowMinimized,
    GLMWindowHasDialog
};

// Manages a single window of the user-selected GLM process through macOS Accessibility.
@interface GLMMainWindow : NSObject
- (instancetype)initWithPID:(pid_t)pid onChange:(void (^)(void))change;
@property(nonatomic, readonly) BOOL ownsMinimize;
@property(nonatomic, readonly) BOOL minimized;
- (GLMWindowResult)minimize;
- (void)maintainMinimize:(BOOL)hold;
- (BOOL)restoreForUser:(BOOL)explicitShow;
@end
