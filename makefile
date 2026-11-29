.DEFAULT_GOAL := build

CONFIGURATION ?= debug
SWIFT_PATHS ?= Package.swift Sources Tests Tools
.PHONY: build test lint complex format fmt apm_ci apm_audit

build:
	swift build --configuration $(CONFIGURATION)

test:
	swift test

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
