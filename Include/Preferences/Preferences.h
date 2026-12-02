// 最小桩头：现代 Xcode SDK 已剥离 PrivateFrameworks，无法链接 Preferences.framework。
// 这里只提供编译期所需的类型与方法声明；链接期不链接 Preferences，相关符号留作未定义，
// 运行时由 PreferenceLoader 注入到 Preferences 进程的真实 Preferences.framework 解析。
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface PSSpecifier : NSObject
- (nullable id)propertyForKey:(NSString *)key;
@end

@interface PSListController : NSObject
@property (nonatomic, retain) NSArray *specifiers;
- (NSArray *)loadSpecifiersFromPlistName:(NSString *)name target:(nullable id)target;
- (nullable id)readPreferenceValue:(PSSpecifier *)specifier;
- (void)setPreferenceValue:(nullable id)value specifier:(PSSpecifier *)specifier;
@end

NS_ASSUME_NONNULL_END
