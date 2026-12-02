APP_NAME := FinderActions
BUILD_DIR := build
INSTALL_DIR := $(HOME)/Applications
EXTENSION_ID := com.zhaoxiaolong.FinderActions.FinderActionsExtension
XCODEPROJ := FinderActions.xcodeproj
LSREGISTER := /System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister

.PHONY: all generate build install enable reload reset clean

all: install

generate:
	xcodegen generate

build: generate
	xcodebuild -project $(XCODEPROJ) -scheme FinderActions -configuration Release \
		-derivedDataPath $(BUILD_DIR) build

install: build
	mkdir -p "$(INSTALL_DIR)"
	-pkill -x $(APP_NAME)
	rm -rf "$(INSTALL_DIR)/$(APP_NAME).app"
	cp -R "$(BUILD_DIR)/Build/Products/Release/$(APP_NAME).app" "$(INSTALL_DIR)/$(APP_NAME).app"
	-"$(LSREGISTER)" -u "$(BUILD_DIR)/Build/Products/Release/$(APP_NAME).app" >/dev/null 2>&1
	"$(LSREGISTER)" -f "$(INSTALL_DIR)/$(APP_NAME).app"
	open "$(INSTALL_DIR)/$(APP_NAME).app"

enable:
	pluginkit -e use -i $(EXTENSION_ID)
	@echo "Extension enabled. If the menu does not appear, toggle it in:"
	@echo "  System Settings > General > Login Items & Extensions > Finder Extensions"

reload: install enable
	@killall Finder 2>/dev/null || true
	@echo "Finder reloaded."

reset:
	pluginkit -e ignore -i $(EXTENSION_ID) || true
	-killall Finder

clean:
	rm -rf $(BUILD_DIR) $(XCODEPROJ)
