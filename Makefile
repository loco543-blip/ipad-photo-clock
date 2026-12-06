TARGET := iphone:clang:latest:10.0
ARCHS := armv7
FINALPACKAGE := 1

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = PhotoClockFrame

PhotoClockFrame_FILES = \
	Sources/main.m \
	Sources/AppDelegate.m \
	Sources/SettingsManager.m \
	Sources/PhotoLibraryManager.m \
	Sources/ClockOverlayView.m \
	Sources/PhotoFrameViewController.m \
	Sources/SettingsViewController.m

PhotoClockFrame_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore Photos
PhotoClockFrame_USE_MODULES = 0
PhotoClockFrame_CFLAGS = -fobjc-arc -fno-modules -Wno-error=deprecated-module-dot-map -Wall -Wextra -Wno-unused-parameter
PhotoClockFrame_OBJCFLAGS = -fobjc-arc -fno-modules -Wno-error=deprecated-module-dot-map -Wall -Wextra -Wno-unused-parameter
PhotoClockFrame_CODESIGN_FLAGS = -Sentitlements.plist

include $(THEOS_MAKE_PATH)/application.mk

after-stage::
	@chmod 0755 $(THEOS_STAGING_DIR)/DEBIAN/postinst 2>/dev/null || true
	@chmod 0755 $(THEOS_STAGING_DIR)/DEBIAN/postrm 2>/dev/null || true

.PHONY: ipa
ipa: stage
	@rm -rf build_ipa packages/PhotoClockFrame.ipa
	@mkdir -p build_ipa/Payload packages
	@cp -R $(THEOS_STAGING_DIR)/Applications/$(APPLICATION_NAME).app build_ipa/Payload/
	@cd build_ipa && zip -qry ../packages/PhotoClockFrame.ipa Payload
	@rm -rf build_ipa
	@echo "==> Built packages/PhotoClockFrame.ipa"
