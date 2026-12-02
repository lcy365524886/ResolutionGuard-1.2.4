#import "RGProvider.h"
#import "RGPreferences.h"
#import "RGResolution.h"
#import "RGLogger.h"
#import <CoreFoundation/CoreFoundation.h>

/// 面板触发的 Darwin 通知（特权生效动作由 SpringBoard 内核执行）。
static NSString *const RGApplyNowNotification    = @"com.lcy.resolutionguard.applyNow";
static NSString *const RGRestoreNowNotification = @"com.lcy.resolutionguard.restoreNow";

/// 解锁成功通知：屏幕点亮、用户正在使用，作为检测触发点之一。
static NSString *const RGDeviceDidUnlockNotification = @"com.apple.springboard.deviceDidUnlock";

/// 启动自检延迟：避开 SpringBoard 启动高峰，不在初始化阶段打断显示栈。
static const NSTimeInterval RGStartupCheckDelay = 2.0;
/// 解锁后检测延迟：等解锁过渡动画与界面稳定后再判断/重设。
static const NSTimeInterval RGUnlockCheckDelay  = 1.2;
/// 单次注入周期内允许的自愈重设次数上限。即便判定出现异常，也不可能在本次运行内反复杀 backboardd。
static const NSUInteger RGMaxSelfHealPerSession = 1;

@interface RGProvider ()
@property (nonatomic, strong) NSDate *lastApplyTime;   // 内存冷却闸门
@property (nonatomic, assign) NSUInteger selfHealCount; // 本次注入周期已自愈次数
@property (nonatomic, assign) BOOL guardStarted;
@end

@implementation RGProvider

/// 静态全局串行队列：避免实例属性队列在注入早期被释放 / 调度丢失。
static dispatch_queue_t RGSharedQueue(void) {
    static dispatch_queue_t q;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        q = dispatch_queue_create("com.lcy.resolutionguard.guard", DISPATCH_QUEUE_SERIAL);
    });
    return q;
}

+ (instancetype)sharedInstance {
    static RGProvider *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [self new]; });
    return instance;
}

#pragma mark - 守护启动

- (void)startGuard {
    if (self.guardStarted) {
        RGLog(@"startGuard already started");
        return;
    }
    self.guardStarted = YES;

    RGLog(@"startGuard selection=%@ guardEnabled=%d",
          [RGPreferences selection], [RGPreferences guardEnabled]);

    // 解锁成功后检测一次。
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge const void *)self,
        RGGuardNotificationCallback,
        (__bridge CFStringRef)RGDeviceDidUnlockNotification,
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);

    // 面板触发通知。
    for (NSString *name in @[RGApplyNowNotification, RGRestoreNowNotification]) {
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            (__bridge const void *)self,
            RGGuardNotificationCallback,
            (__bridge CFStringRef)name,
            NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
    }

    // 事件驱动，不做后台轮询、不设重复定时器。
    // 启动自检覆盖：注销（Respring）、重启用户空间、SpringBoard / 显示栈重启后 dylib 重新注入的场景。
    [self scheduleCheckAfter:RGStartupCheckDelay reason:@"startup-selfcheck"];
}

/// 延迟到主队列触发（主 RunLoop 一定调度），再切串行队列执行漂移检测，避开启动高峰与过渡动画。
- (void)scheduleCheckAfter:(NSTimeInterval)delay reason:(NSString *)reason {
    RGLog(@"scheduleCheckAfter delay=%.1f reason=%@", delay, reason);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        RGLog(@"checkDrift scheduled reason=%@", reason);
        dispatch_async(RGSharedQueue(), ^{ [self checkDrift]; });
    });
}

#pragma mark - 自愈检测

- (void)checkDrift {
    dispatch_async(RGSharedQueue(), ^{
        RGLog(@"checkDrift entered");

        // 自愈开关关闭：不自动重设。
        if (![RGPreferences guardEnabled]) {
            RGLog(@"checkDrift skipped: guard disabled");
            return;
        }

        // 选择原生分辨率：不守护、不自动重设。
        if (![RGPreferences isProMaxSelected]) {
            RGLog(@"checkDrift skipped: selection=original");
            return;
        }

        NSInteger targetH = [RGPreferences proMaxHeight];
        NSInteger targetW = [RGPreferences proMaxWidth];
        NSDate *now = [NSDate date];

        // 采集运行时口径快照仅用于诊断对照：主线程异步，不参与判定、不阻塞自愈流程。
        dispatch_async(dispatch_get_main_queue(), ^{ [RGResolution logRuntimeSnapshot]; });

        // 闸门 1：内存冷却。
        if (self.lastApplyTime &&
            [now timeIntervalSinceDate:self.lastApplyTime] < [RGPreferences cooldown]) {
            RGLog(@"checkDrift cooled down (memory)");
            return;
        }
        // 闸门 2：持久化冷却（跨 SpringBoard / 显示栈重启仍生效）。
        NSTimeInterval lastTs = [RGPreferences lastApplyTimestamp];
        if (lastTs > 0) {
            NSTimeInterval elapsed = now.timeIntervalSince1970 - lastTs;
            if (elapsed >= 0 && elapsed < [RGPreferences cooldown]) {
                RGLog(@"checkDrift cooled down (persisted, elapsed=%.0fs)", elapsed);
                return;
            }
        }

        // 判定口径：graphics plist 文件。已是目标值则幂等跳过，不重复写盘、不重启显示栈。
        NSInteger curH = 0, curW = 0;
        BOOL hasCurrent = [RGResolution readCurrentHeight:&curH width:&curW];
        BOOL alreadyTarget = hasCurrent && curH == targetH && curW == targetW;
        RGLog(@"checkDrift plist hasCurrent=%d current=%ldx%ld target=%ldx%ld alreadyTarget=%d",
              hasCurrent, (long)curH, (long)curW, (long)targetH, (long)targetW, alreadyTarget);
        if (alreadyTarget) return;

        // 闸门 4：单次注入周期自愈次数上限。
        if (self.selfHealCount >= RGMaxSelfHealPerSession) {
            RGLog(@"checkDrift skipped: self-heal limit reached (%lu)",
                  (unsigned long)RGMaxSelfHealPerSession);
            return;
        }

        // 被还原成原生 / 发生漂移：写回目标值并重启显示栈，使其自动生效。
        NSError *error = nil;
        BOOL ok = [RGResolution applyHeight:targetH width:targetW error:&error];
        RGLog(@"self-heal apply result=%d %ldx%ld error=%@",
              ok, (long)targetH, (long)targetW, error.localizedDescription ?: @"nil");
        if (ok) {
            self.lastApplyTime = now;
            [RGPreferences setLastApplyTimestamp:now.timeIntervalSince1970];
            self.selfHealCount += 1;
        }
    });
}

#pragma mark - 立即动作（面板 / 通知触发）

- (void)applyProMax {
    dispatch_async(RGSharedQueue(), ^{
        [RGPreferences setSelection:RGSelectionProMax];
        NSInteger h = [RGPreferences proMaxHeight];
        NSInteger w = [RGPreferences proMaxWidth];

        // 幂等：当前 plist 已是目标值，不重复写、不重启显示栈。
        if ([RGResolution currentEqualsHeight:h width:w]) {
            RGLog(@"applyProMax already target %ldx%ld, skip", (long)h, (long)w);
            [RGPreferences setLastApplyTimestamp:[NSDate date].timeIntervalSince1970];
            return;
        }

        NSError *error = nil;
        BOOL ok = [RGResolution applyHeight:h width:w error:&error];
        RGLog(@"applyProMax result=%d %ldx%ld error=%@",
              ok, (long)h, (long)w, error.localizedDescription ?: @"nil");
        if (ok) {
            self.lastApplyTime = [NSDate date];
            [RGPreferences setLastApplyTimestamp:[NSDate date].timeIntervalSince1970];
        }
    });
}

- (void)restoreOriginal {
    dispatch_async(RGSharedQueue(), ^{
        [RGPreferences setSelection:RGSelectionOriginal];
        NSError *error = nil;
        BOOL ok = [RGResolution restoreOriginalWithError:&error];
        RGLog(@"restoreOriginal result=%d error=%@", ok, error.localizedDescription ?: @"nil");
        if (ok) {
            // 手动还原即关闭守护，避免检测到被还原后又自动重设。
            [RGPreferences setGuardEnabled:NO];
        }
    });
}

#pragma mark - 通知回调

static void RGGuardNotificationCallback(CFNotificationCenterRef center, void *observer,
                                        CFStringRef name, const void *object,
                                        CFDictionaryRef userInfo) {
    RGProvider *provider = (__bridge RGProvider *)observer;
    NSString *note = (__bridge NSString *)name;
    if ([note isEqualToString:RGApplyNowNotification]) {
        [provider applyProMax];
    } else if ([note isEqualToString:RGRestoreNowNotification]) {
        [provider restoreOriginal];
    } else {
        // deviceDidUnlock 等解锁类事件：事件到达后延迟检测一次。
        [provider scheduleCheckAfter:RGUnlockCheckDelay reason:@"unlock"];
    }
}

@end
