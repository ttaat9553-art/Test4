TARGET := iphone:clang:latest:15.0
ARCHS := arm64
THEOS_PACKAGE_SCHEME := rootless
THEOS_PACKAGE_DIR := packages
INSTALL_TARGET_PROCESSES := SpringBoard
include $(THEOS)/makefiles/common.mk
TWEAK_NAME := iPhoneMirrorTouch
iPhoneMirrorTouch_FILES := TouchSimulator.xm RemoteControlServer.xm
iPhoneMirrorTouch_CFLAGS := -fobjc-arc -Wno-error -Wno-module-import-in-extern-c
iPhoneMirrorTouch_FRAMEWORKS := UIKit IOSurface
iPhoneMirrorTouch_PRIVATE_FRAMEWORKS := IOKit
iPhoneMirrorTouch_LIBRARIES := substrate
include $(THEOS_MAKE_PATH)/tweak.mk
