ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
INSTALL_TARGET_PROCESSES = wormate.io

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = WormateZoom
WormateZoom_FILES = Tweak.x
WormateZoom_CFLAGS = -fobjc-arc
WormateZoom_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk
