APP_NAME := FinderActions
BUILD_DIR := build
DIST_DIR := dist
INSTALL_DIR := $(HOME)/Applications
EXTENSION_ID := com.zhaoxiaolong.FinderActions.FinderActionsExtension
XCODEPROJ := FinderActions.xcodeproj
# Optional overrides for tag builds. Empty values fall back to project.yml.
APP_VERSION ?= $(shell git describe --tags --abbrev=0 2>/dev/null | sed 's/^v//')
BUILD_NUMBER ?=
LSREGISTER := /System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister
# Prefer a stable local signing identity so Accessibility grants survive rebuilds.
SIGN_IDENTITY := $(shell /usr/bin/security find-identity -v -p codesigning 2>/dev/null | /usr/bin/grep -F "Finder Actions Local Signing" | /usr/bin/head -1 | /usr/bin/sed 's/.*"\(.*\)".*/\1/')
ifeq ($(SIGN_IDENTITY),)
SIGN_IDENTITY := -
endif

.PHONY: all generate signing-cert app-icon build install enable reload dmg release reset clean

all: install

generate:
	xcodegen generate

signing-cert:
	./scripts/create-signing-cert.sh

app-icon:
	swift scripts/render-app-icon.swift

build: generate
	xcodebuild -project $(XCODEPROJ) -scheme FinderActions -configuration Release \
		-derivedDataPath $(BUILD_DIR) ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
		$(if $(APP_VERSION),MARKETING_VERSION="$(APP_VERSION)") \
		$(if $(BUILD_NUMBER),CURRENT_PROJECT_VERSION="$(BUILD_NUMBER)") \
		CODE_SIGN_IDENTITY="$(SIGN_IDENTITY)" build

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

dmg: build
	rm -rf "$(DIST_DIR)"
	mkdir -p "$(DIST_DIR)/staging"
	cp -R "$(BUILD_DIR)/Build/Products/Release/$(APP_NAME).app" "$(DIST_DIR)/staging/$(APP_NAME).app"
	ln -s /Applications "$(DIST_DIR)/staging/Applications"
	cp "$(BUILD_DIR)/Build/Products/Release/$(APP_NAME).app/Contents/Resources/AppIcon.icns" "$(DIST_DIR)/staging/.VolumeIcon.icns"
	VERSION=$$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$(DIST_DIR)/staging/$(APP_NAME).app/Contents/Info.plist") && \
	/usr/bin/hdiutil detach "/Volumes/$(APP_NAME)" >/dev/null 2>&1; \
	/usr/bin/hdiutil create -volname "$(APP_NAME)" -srcfolder "$(DIST_DIR)/staging" -fs HFS+ -format UDRW -ov "$(DIST_DIR)/rw.dmg" && \
	/usr/bin/hdiutil attach "$(DIST_DIR)/rw.dmg" -nobrowse -noautoopen && \
	/usr/bin/SetFile -a C "/Volumes/$(APP_NAME)" && \
	/usr/bin/hdiutil detach "/Volumes/$(APP_NAME)" && \
	/usr/bin/hdiutil convert "$(DIST_DIR)/rw.dmg" -format UDZO -imagekey zlib-level=9 \
		-o "$(DIST_DIR)/$(APP_NAME)-$${VERSION}"
	rm -rf "$(DIST_DIR)/staging" "$(DIST_DIR)/rw.dmg"
	@ls -lh "$(DIST_DIR)"/*.dmg

# Distribution build: universal, ad-hoc signed, no dependency on a local
# signing identity so the DMG behaves the same on any Mac.
release:
	$(MAKE) dmg SIGN_IDENTITY=- APP_VERSION="$(APP_VERSION)" BUILD_NUMBER="$(BUILD_NUMBER)"

reset:
	pluginkit -e ignore -i $(EXTENSION_ID) || true
	-killall Finder

clean:
	rm -rf $(BUILD_DIR) $(DIST_DIR) $(XCODEPROJ)
