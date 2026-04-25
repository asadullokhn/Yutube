.PHONY: generate open build clean install-tools sim run device

PROJECT = Yutube.xcodeproj
SCHEME = Yutube
SIM_NAME ?= iPhone 17 Pro
SIM_DESTINATION = "platform=iOS Simulator,name=$(SIM_NAME)"
BUNDLE_ID = com.asadullokhn.yutube

# xcode-select on this machine points at CommandLineTools, so we pin DEVELOPER_DIR.
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer

generate:
	xcodegen generate

open: generate
	open $(PROJECT)

build: generate
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -destination $(SIM_DESTINATION) -configuration Debug build CODE_SIGNING_ALLOWED=NO

run: build
	@APP=$$(find ~/Library/Developer/Xcode/DerivedData -name "Yutube.app" -path "*/Debug-iphonesimulator/*" | head -1); \
	xcrun simctl boot "$(SIM_NAME)" 2>/dev/null; \
	open -a Simulator; \
	xcrun simctl install booted "$$APP"; \
	xcrun simctl launch booted $(BUNDLE_ID)

device: generate
	@DEVICE_ID=$$(xcrun xctrace list devices 2>&1 | awk '/^iPhone \(Ali\) / { match($$0, /\(([0-9A-F]{8}-[0-9A-F]{16})\)/, a); print a[1] }' | head -1); \
	if [ -z "$$DEVICE_ID" ]; then echo "iPhone (Ali) not connected"; exit 1; fi; \
	echo "→ Building for iPhone (Ali) [$$DEVICE_ID]"; \
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -destination "platform=iOS,id=$$DEVICE_ID" -configuration Debug -allowProvisioningUpdates build | tail -5; \
	APP=$$(find ~/Library/Developer/Xcode/DerivedData -name "Yutube.app" -path "*/Debug-iphoneos/*" | head -1); \
	xcrun devicectl device install app --device "$$DEVICE_ID" "$$APP" 2>&1 | tail -3; \
	xcrun devicectl device process launch --device "$$DEVICE_ID" $(BUNDLE_ID) 2>&1 | tail -2

clean:
	rm -rf $(PROJECT) build DerivedData

install-tools:
	@command -v xcodegen >/dev/null 2>&1 || brew install xcodegen

sim:
	@xcrun simctl list devices available | grep -E "iPhone 17|iPad Pro"
