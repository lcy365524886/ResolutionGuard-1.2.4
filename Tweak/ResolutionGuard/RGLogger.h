#import <Foundation/Foundation.h>

// 出包时同步更新：control Version、Preferences/Info.plist、面板版本显示。
#define RG_VERSION @"1.2.4"

NS_ASSUME_NONNULL_BEGIN

/// 诊断日志：同时写入 NSLog 和 /var/mobile/Library/Logs/ResolutionGuard.log，
/// 便于在缺少 syslog 命令行工具的越狱设备上通过 SSH 直接读取。
void RGLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);

/// 清空旧日志文件（SpringBoard 启动时调用一次）。
void RGLogReset(void);

NS_ASSUME_NONNULL_END
