ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = WormateZoom
WormateZoom_FILES = Tweak.x
WormateZoom_CFLAGS = -fobjc-arc -fblocks
WormateZoom_FRAMEWORKS = Foundation

include $(THEOS_MAKE_PATH)/library.mk
