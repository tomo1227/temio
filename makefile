.DEFAULT_GOAL := build

CONFIGURATION ?= debug
SWIFT_PATHS ?= Package.swift Sources Tests Tools
APP := .build/Temio.app
SIGN_IDENTITY ?= -
.PHONY: build test run lint complex format fmt icons apm_ci apm_audit

build: icons
	swift build --configuration $(CONFIGURATION)
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources"
	cp temio/Info.plist "$(APP)/Contents/Info.plist"
	/usr/libexec/PlistBuddy -c 'Set :CFBundleExecutable Temio' "$(APP)/Contents/Info.plist"
	/usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier app.temio.Temio' "$(APP)/Contents/Info.plist"
	/usr/libexec/PlistBuddy -c 'Set :TemioCloudContainer ""' "$(APP)/Contents/Info.plist"
	cp -R Resources/en.lproj Resources/ja.lproj Resources/Example.md "$(APP)/Contents/Resources/"
	cp .build/Temio.icns "$(APP)/Contents/Resources/Temio.icns"
	/usr/libexec/PlistBuddy -c 'Add :CFBundleIconFile string Temio.icns' "$(APP)/Contents/Info.plist"
	cp "$$(swift build --configuration $(CONFIGURATION) --show-bin-path)/TemioDesktop" "$(APP)/Contents/MacOS/Temio"
	codesign --force --sign "$(SIGN_IDENTITY)" --entitlements temio/Local.entitlements "$(APP)"

icons:
	swift Tools/GenerateIcon.swift
	iconutil --convert icns .build/Temio.iconset --output .build/Temio.icns

test:
	swift test

run: build
	open "$(APP)"

lint:
	xcrun swift-format lint --strict --recursive $(SWIFT_PATHS)

complex:
	swiftlint lint --config .swiftlint.yml $(SWIFT_PATHS)

fmt format:
	xcrun swift-format format --in-place --recursive $(SWIFT_PATHS)

apm_ci:
	apm install --policy ./apm-policy.yml --frozen

apm_audit:
	apm audit --ci --policy ./apm-policy.yml
