TARGET := iphone:clang:latest:14.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SimpleAutoClicker
ZSFakeTouch_ADDITION = ZSFakeTouch/ZSFakeTouchDome/ZSFakeTouch/addition

SimpleAutoClicker_FILES = \
	Tweak.x \
	src/ACIOHIDEvent.m \
	src/ACModels.m \
	src/ACTouchEngine.m \
	src/ACTouchRecorder.m \
	src/ACOverlayViews.m \
	src/ACSettingsPanelView.m \
	src/ACAutoClickerController.m \
	$(ZSFakeTouch_ADDITION)/UITouch-KIFAdditions.m

SimpleAutoClicker_FRAMEWORKS = Foundation UIKit CoreGraphics QuartzCore
SimpleAutoClicker_CFLAGS = -fobjc-arc -ObjC -Isrc -I$(ZSFakeTouch_ADDITION) -Wno-deprecated-declarations

include $(THEOS_MAKE_PATH)/tweak.mk
