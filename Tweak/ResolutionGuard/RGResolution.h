#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 分辨率写入 / 生效 / 还原核心。
/// 底层：写 com.apple.iokit.IOMobileGraphicsFamily.plist 的 canvas_height / canvas_width，
/// 重载 cfprefsd 后重启 backboardd 使分辨率生效。
@interface RGResolution : NSObject

/// 偏好 plist 绝对路径。
+ (NSString *)preferencesPath;

/// 读取当前 plist 中的分辨率；文件缺失或键不全返回 NO。
/// 自愈漂移判定以本文件口径为准（自洽、可复现，避免运行时屏幕口径误判）。
+ (BOOL)readCurrentHeight:(NSInteger *)outHeight width:(NSInteger *)outWidth;

/// 主线程读取当前真实屏幕物理像素（nativeBounds）；高=较长边，宽=较短边。
/// 必须在主线程调用；读取失败返回 NO。
/// 注意：本口径仅用于面板展示与诊断日志，**不参与自愈漂移触发**。
+ (BOOL)readRuntimeHeight:(NSInteger *)outHeight width:(NSInteger *)outWidth;

/// 主线程采集当前屏幕各口径快照（bounds/scale/nativeScale/nativeBounds）写入诊断日志。
/// 只读、不参与判定；必须在主线程调用，异常被 @try 兜底。
+ (void)logRuntimeSnapshot;

/// 当前 plist 是否已等于指定值（plist 缺失或键不全视为不等）。
+ (BOOL)currentEqualsHeight:(NSInteger)height width:(NSInteger)width;

/// 数值合法性校验（100 < value < 10000）。
+ (BOOL)isValidDimension:(NSInteger)value;

/// 静写目标分辨率到 plist，不重启显示栈。
+ (BOOL)writePlistHeight:(NSInteger)height width:(NSInteger)width error:(NSError **)error;

/// 写入指定分辨率并重启显示栈立即生效。必须在后台队列调用。
+ (BOOL)applyHeight:(NSInteger)height width:(NSInteger)width error:(NSError **)error;

/// 删除自定义分辨率配置并重启显示栈，恢复原生分辨率。后台队列调用。
+ (BOOL)restoreOriginalWithError:(NSError **)error;

@end

NS_ASSUME_NONNULL_END
