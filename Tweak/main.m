#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import "RGProvider.h"
#import "RGLogger.h"

__attribute__((constructor)) static void ResolutionGuardInit(void) {
    RGLogReset();
    RGLog(@"ResolutionGuard v%@ constructor entered", RG_VERSION);
    // 放到后台全局队列初始化：既避开 dyld 注入早期的时序竞争，
    // 又不依赖主 RunLoop 调度（主队列异步块在 SpringBoard 启动早期可能迟迟不被执行）。
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            RGLog(@"init block entered on background queue");
            NSString *bundleID = NSBundle.mainBundle.bundleIdentifier;
            RGLog(@"init block bundle=%@", bundleID ?: @"nil");

            // 仅注入 SpringBoard
            if (![bundleID isEqualToString:@"com.apple.springboard"]) {
                RGLog(@"skip: not SpringBoard");
                return;
            }

            [[RGProvider sharedInstance] startGuard];
        }
    });
}
