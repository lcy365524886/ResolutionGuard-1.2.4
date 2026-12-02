#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 分辨率守护自愈内核：事件驱动（启动自检 + 解锁/注销/用户空间重启后检测），
/// 不做后台轮询、不设定时器。
///
/// 防循环设计：
/// 1. 漂移判定以 graphics plist 文件口径为准（自洽可复现），运行时屏幕值仅作日志/展示；
/// 2. 内存 + 持久化双冷却闸门，冷却窗口内不重设；
/// 3. 启动 / 解锁延迟自检，避开显示栈重建高峰；
/// 4. 单次注入周期内自愈次数上限，超限只记日志不再动作。
@interface RGProvider : NSObject

+ (instancetype)sharedInstance;

/// 启动守护：注册事件通知并做一次启动自检。
- (void)startGuard;

/// 立即应用 14 Pro Max 分辨率（写配置并重启显示栈生效）。
- (void)applyProMax;

/// 还原原生分辨率并关闭守护。
- (void)restoreOriginal;

@end

NS_ASSUME_NONNULL_END
