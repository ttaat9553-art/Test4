TARGET := iphone:clang:latest:15.0
ARCHS := arm64
THEOS_PACKAGE_SCHEME := rootless
THEOS_PACKAGE_DIR := packages
INSTALL_TARGET_PROCESSES := SpringBoard
include $(THEOS)/makefiles/common.mk
TWEAK_NAME := TouchSimulator
TouchSimulator_FILES := TouchSimulator.xm RemoteControlServer.xm
TouchSimulator_CFLAGS := -fobjc-arc -Wno-error -Wno-module-import-in-extern-c
TouchSimulator_FRAMEWORKS := UIKit IOSurface
TouchSimulator_PRIVATE_FRAMEWORKS := IOKit
TouchSimulator_LIBRARIES := substrate
include $(THEOS_MAKE_PATH)/tweak.mk
