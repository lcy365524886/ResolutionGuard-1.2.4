#import "RGRootListController.h"
#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>

static NSString *const kDomain = @"com.lcy.resolutionguard";
static NSString *const kApplyNowNotification    = @"com.lcy.resolutionguard.applyNow";
static NSString *const kRestoreNowNotification = @"com.lcy.resolutionguard.restoreNow";
static NSString *const kGraphicsPath =
    @"/private/var/mobile/Library/Preferences/com.apple.iokit.IOMobileGraphicsFamily.plist";

static NSString *const kSelectionOriginal   = @"original";
static NSString *const kSelectionProMax     = @"iphone14promax";

@implementation RGRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

#pragma mark - 偏好读写

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key) return nil;
    CFTypeRef ref = CFPreferencesCopyAppValue((__bridge CFStringRef)key, (__bridge CFStringRef)kDomain);
    id value = (__bridge_transfer id)ref;
    if ([key isEqualToString:@"selection"] && ![value isKindOfClass:NSString.class]) {
        return kSelectionProMax;
    }
    if ([key isEqualToString:@"guardEnabled"]) {
        return [value isKindOfClass:NSNumber.class] ? value : @(YES);
    }
    return value;
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key) return;

    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFTypeRef)value,
                            (__bridge CFStringRef)kDomain);
    CFPreferencesAppSynchronize((__bridge CFStringRef)kDomain);

    if ([key isEqualToString:@"selection"]) {
        NSString *selection = [value isKindOfClass:NSString.class] ? value : kSelectionOriginal;
        NSString *note = [selection isEqualToString:kSelectionProMax]
            ? kApplyNowNotification : kRestoreNowNotification;
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            (__bridge CFStringRef)note, NULL, NULL, YES);
    }
}

#pragma mark - 状态显示

- (NSString *)bundleVersion:(PSSpecifier *)specifier {
    return @"1.2.4";
}

- (NSString *)currentResolution:(PSSpecifier *)specifier {
    // 面板展示口径：逻辑点 bounds × scale 折算像素（该口径跟随自定义画布）。
    // nativeBounds 描述硬件物理屏、不随画布变化，不能用于显示。回退读配置文件值。
    @try {
        UIScreen *screen = [UIScreen mainScreen];
        if (screen) {
            CGRect b = screen.bounds;
            CGFloat scale = screen.scale;
            CGFloat longPx  = MAX(b.size.width, b.size.height)  * scale;
            CGFloat shortPx = MIN(b.size.width, b.size.height)  * scale;
            NSInteger h = (NSInteger)lround(longPx);
            NSInteger w = (NSInteger)lround(shortPx);
            if (h > 99 && h < 10000 && w > 99 && w < 10000) {
                return [NSString stringWithFormat:@"%ld×%ld", (long)h, (long)w];
            }
        }
    } @catch (NSException *exception) {
        // 落到下方 plist 回退
    }

    // 回退：读配置文件值。
    NSDictionary *p = [NSDictionary dictionaryWithContentsOfFile:kGraphicsPath];
    NSNumber *h = p[@"canvas_height"];
    NSNumber *w = p[@"canvas_width"];
    if ([h isKindOfClass:NSNumber.class] && [w isKindOfClass:NSNumber.class]) {
        return [NSString stringWithFormat:@"%@×%@", h, w];
    }
    return @"原生（未配置）";
}

@end
