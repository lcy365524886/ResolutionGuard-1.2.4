THEOS ?= /opt/theos

# A16 (arm64e) 运行态拒绝纯 arm64 切片，必须同时提供 arm64 与 arm64e 切片（fat）。
ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0

# 隐根 RootHide 打包方案
THEOS_PACKAGE_SCHEME ?= roothide

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ResolutionGuard

ResolutionGuard_FILES = \
	main.m \
	ResolutionGuard/RGProvider.m \
	ResolutionGuard/RGResolution.m \
	ResolutionGuard/RGPreferences.m \
	ResolutionGuard/RGLogger.m

ResolutionGuard_CFLAGS = \
	-fobjc-arc \
	-I../Include \
	-IResolutionGuard \
	-DTHEOS_PACKAGE_SCHEME_ROOTHIDE

ResolutionGuard_FRAMEWORKS = Foundation CoreFoundation UIKit

# ldid 签名注入自定义 entitlements（-S 后紧跟授权文件）
ResolutionGuard_CODESIGN_FLAGS = -Sresolutionguard.entitlements

include $(THEOS_MAKE_PATH)/tweak.mk
