#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 选择项：本机原生分辨率。
extern NSString *const RGSelectionOriginal;
/// 选择项：iPhone 14 Pro Max 2796×1290。
extern NSString *const RGSelectionProMax;

/// 插件自身偏好持久化（偏好域 com.lcy.resolutionguard）。
@interface RGPreferences : NSObject

/// 当前选择（RGSelectionOriginal / RGSelectionProMax），默认 14 Pro Max。
+ (NSString *)selection;
+ (void)setSelection:(NSString *)selection;

/// 是否选中 14 Pro Max（选中即开启守护自愈；原生不守护）。
+ (BOOL)isProMaxSelected;

/// 自愈开关：开启后检测到被还原为原生会自动重设；关闭则不自动重设。默认开启。
+ (BOOL)guardEnabled;
+ (void)setGuardEnabled:(BOOL)enabled;

/// 14 Pro Max 目标尺寸（竖屏 高×宽）。
+ (NSInteger)proMaxHeight;
+ (NSInteger)proMaxWidth;

/// 一次重设后的冷却时间（秒），避免反复重启显示栈 / respring。默认 120s。
+ (NSTimeInterval)cooldown;
+ (void)setCooldown:(NSTimeInterval)cooldown;

/// 上次成功应用目标分辨率的 Unix 时间戳（0 = 无记录）。
/// 持久化到偏好，跨 SpringBoard / 显示栈重启后仍可用于冷却判断。
+ (NSTimeInterval)lastApplyTimestamp;
+ (void)setLastApplyTimestamp:(NSTimeInterval)timestamp;

@end

NS_ASSUME_NONNULL_END
