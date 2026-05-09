#!/usr/bin/env bash
set -e

echo "🍎 Building iOS (XCFramework)..."

# Load common configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/build_common.sh"

cd "$RUST_DIR"

rustup target add aarch64-apple-ios aarch64-apple-ios-sim x86_64-apple-ios 2>/dev/null || true

# Apple platform: default release config is sufficient (no extra debug info needed)
# For dSYM debug symbols, set: export RUSTFLAGS="-C debuginfo=2"

# Build for device (arm64)
cargo build --release --target aarch64-apple-ios 2>/dev/null || echo "⚠️ iOS device build skipped"

# Build for simulator (arm64 and x86_64)
cargo build --release --target aarch64-apple-ios-sim 2>/dev/null || echo "⚠️ iOS sim arm64 build skipped"
cargo build --release --target x86_64-apple-ios 2>/dev/null || echo "⚠️ iOS sim x86_64 build skipped"

# Helper function: create .framework from static library (.a)
create_framework() {
    local INPUT_A="$1"
    local FRAMEWORK_DIR="$2"
    local BUNDLE_ID="$3"
    
    rm -rf "$FRAMEWORK_DIR"
    mkdir -p "$FRAMEWORK_DIR/Headers"
    mkdir -p "$FRAMEWORK_DIR/Modules"
    
    # Copy static library as framework binary
    cp "$INPUT_A" "$FRAMEWORK_DIR/$LIB_NAME"
    
    # Create module map file
    cat > "$FRAMEWORK_DIR/Modules/module.modulemap" << MODULEMAP
framework module $LIB_NAME {
    export *
}
MODULEMAP
    
    # Create Info.plist
    cat > "$FRAMEWORK_DIR/Info.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>${LIB_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${LIB_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>FMWK</string>
    <key>CFBundleShortVersionString</key>
    <string>${SDK_VERSION}</string>
    <key>CFBundleVersion</key>
    <string>\$(CURRENT_PROJECT_VERSION)</string>
</dict>
</plist>
PLIST
    
    echo "✔ Framework created: $FRAMEWORK_DIR"
}

# Create xcframework
if [ -f "target/aarch64-apple-ios/release/lib${LIB_NAME}.a" ]; then
    IOS_BUILD_DIR="$ROOT/build/ios"
    mkdir -p "$IOS_BUILD_DIR"
    
    # Clean old artifacts
    rm -rf "$IOS_BUILD_DIR/${LIB_NAME}.xcframework"
    rm -rf "$IOS_BUILD_DIR/ios-device-framework"
    rm -rf "$IOS_BUILD_DIR/ios-sim-framework"
    rm -rf "$IOS_BUILD_DIR/ios-sim-lipo"
    mkdir -p "$IOS_BUILD_DIR/ios-sim-lipo"
    
    # 1. Combine iOS Simulator two architectures (arm64 + x86_64)
    if [ -f "target/aarch64-apple-ios-sim/release/lib${LIB_NAME}.a" ] && [ -f "target/x86_64-apple-ios/release/lib${LIB_NAME}.a" ]; then
        lipo -create \
            "target/aarch64-apple-ios-sim/release/lib${LIB_NAME}.a" \
            "target/x86_64-apple-ios/release/lib${LIB_NAME}.a" \
            -output "$IOS_BUILD_DIR/ios-sim-lipo/lib${LIB_NAME}.a"
        echo "✔ iOS Simulator fat static library created (arm64 + x86_64)"
    fi
    
    # 2. Create .framework for iOS Device
    create_framework \
        "target/aarch64-apple-ios/release/lib${LIB_NAME}.a" \
        "$IOS_BUILD_DIR/ios-device-framework/${LIB_NAME}.framework" \
        "com.${LIB_NAME}.ios-device"
    
    # 3. Create .framework for iOS Simulator
    XCF_ARGS=()
    XCF_ARGS+=("-framework" "$IOS_BUILD_DIR/ios-device-framework/${LIB_NAME}.framework")
    
    if [ -f "$IOS_BUILD_DIR/ios-sim-lipo/lib${LIB_NAME}.a" ]; then
        create_framework \
            "$IOS_BUILD_DIR/ios-sim-lipo/lib${LIB_NAME}.a" \
            "$IOS_BUILD_DIR/ios-sim-framework/${LIB_NAME}.framework" \
            "com.${LIB_NAME}.ios-simulator"
        XCF_ARGS+=("-framework" "$IOS_BUILD_DIR/ios-sim-framework/${LIB_NAME}.framework")
    fi
    
    # 4. Create XCFramework using -framework argument
    if [ ${#XCF_ARGS[@]} -gt 0 ]; then
        xcodebuild -create-xcframework "${XCF_ARGS[@]}" -output "$IOS_BUILD_DIR/${LIB_NAME}.xcframework"
        echo "✔ iOS xcframework created (static framework)"
        echo "📦 iOS xcframework built to: $IOS_BUILD_DIR"
        ls -la "$IOS_BUILD_DIR/${LIB_NAME}.xcframework/"
    fi
    
    # Clean up intermediate framework directories
    rm -rf "$IOS_BUILD_DIR/ios-device-framework"
    rm -rf "$IOS_BUILD_DIR/ios-sim-framework"
    rm -rf "$IOS_BUILD_DIR/ios-sim-lipo"
else
    echo "⚠️ iOS device library not found, skipping xcframework creation"
    exit 1
fi
