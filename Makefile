# ColorGrab build helpers.
#
#   make release   Build the Release configuration and place ColorGrab.app in this directory.
#   make icon      Regenerate the app icon PNGs from Scripts/generate-icon.swift.
#   make clean     Remove the build directory and the generated .app.

PROJECT   := ColorGrab.xcodeproj
SCHEME    := ColorGrab
CONFIG    := Release
BUILD_DIR := build
APP       := ColorGrab.app
ICONSET   := ColorGrab/Assets.xcassets/AppIcon.appiconset
PRODUCT   := $(BUILD_DIR)/Build/Products/$(CONFIG)/$(APP)

.PHONY: release icon clean

release:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration $(CONFIG) \
	    -derivedDataPath $(BUILD_DIR) -quiet build
	rm -rf "$(APP)"
	ditto "$(PRODUCT)" "$(APP)"
	@echo "Built ./$(APP)"

icon:
	swift Scripts/generate-icon.swift "$(ICONSET)"

clean:
	rm -rf "$(BUILD_DIR)" "$(APP)"
