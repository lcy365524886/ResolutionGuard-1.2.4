THEOS_PACKAGE_SCHEME ?= roothide
ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = ResolutionGuardPrefs

ResolutionGuardPrefs_FILES = RGRootListController.m
ResolutionGuardPrefs_INSTALL_PATH = /Library/PreferenceBundles

# 现代 Xcode SDK 已剥离 PrivateFrameworks，无法链接 Preferences.framework；
# 编译期类型来自 ../Include/Preferences/Preferences.h 桩头。父类 ObjC 强链接符号
# （OBJC_CLASS/METACLASS/IVAR）在链接期转为动态查找，运行时由 PreferenceLoader
# 注入到 Preferences 进程的真实 Preferences.framework 解析。
ResolutionGuardPrefs_CFLAGS = -fobjc-arc -I../Include
ResolutionGuardPrefs_FRAMEWORKS = UIKit
ResolutionGuardPrefs_LDFLAGS = -undefined dynamic_lookup
ResolutionGuardPrefs_RESOURCE_FILES = Root.plist Info.plist

include $(THEOS_MAKE_PATH)/bundle.mk
