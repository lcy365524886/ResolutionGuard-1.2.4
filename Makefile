THEOS ?= /opt/theos

ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME ?= roothide

include $(THEOS)/makefiles/common.mk

# 两个独立子产物：Tweak（SpringBoard 守护内核 dylib）与 Preferences（设置面板 bundle）。
# aggregate 仅递归构建/打包子项目，不把它们链成静态库。
SUBPROJECTS = Tweak Preferences

include $(THEOS_MAKE_PATH)/aggregate.mk
