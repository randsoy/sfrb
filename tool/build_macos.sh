#!/usr/bin/env bash
set -e

echo "🖥️ Building macOS..."

# Load common configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/build_common.sh"

cd "$RUST_DIR"

rustup target add x86_64-apple-darwin aarch64-apple-darwin 2>/dev/null || true

# Apple platform: default release config is sufficient (no extra debug info needed)
# For dSYM debug symbols, set: export RUSTFLAGS="-C debuginfo=2"

cargo build --release --target x86_64-apple-darwin 2>/dev/null || echo "⚠️ x86_64 build skipped"
cargo build --release --target aarch64-apple-darwin 2>/dev/null || echo "⚠️ aarch64 build skipped"

# macOS uses static library, combine into universal binary for XCFramework
if [ -f "target/x86_64-apple-darwin/release/lib${LIB_NAME}.a" ] && [ -f "target/aarch64-apple-darwin/release/lib${LIB_NAME}.a" ]; then
    MACOS_BUILD_DIR="$ROOT/build/macos"
    mkdir -p "$MACOS_BUILD_DIR"
    
    # Combine into universal binary (static library)
    lipo -create \
        "target/x86_64-apple-darwin/release/lib${LIB_NAME}.a" \
        "target/aarch64-apple-darwin/release/lib${LIB_NAME}.a" \
        -output "$MACOS_BUILD_DIR/lib${LIB_NAME}_universal.a"
    
    echo "✔ macOS universal static library created"
    echo "📦 macOS library built to: $MACOS_BUILD_DIR"
    
    # Create .framework for XCFramework
    MACOS_XCFRAMEWORK_DIR="$ROOT/build/macos"
    mkdir -p "$MACOS_XCFRAMEWORK_DIR"
    
    rm -rf "$MACOS_XCFRAMEWORK_DIR/${LIB_NAME}.xcframework"
    rm -rf "$MACOS_XCFRAMEWORK_DIR/macos-framework"
    
    # Create .framework directory structure
    FRAMEWORK_DIR="$MACOS_XCFRAMEWORK_DIR/macos-framework/${LIB_NAME}.framework"
    mkdir -p "$FRAMEWORK_DIR/Headers"
    mkdir -p "$FRAMEWORK_DIR/Modules"
    
    # Copy static library as framework binary
    cp "$MACOS_BUILD_DIR/lib${LIB_NAME}_universal.a" "$FRAMEWORK_DIR/$LIB_NAME"
    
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
    <string>com.${LIB_NAME}.macos</string>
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
    
    # Create XCFramework using -framework argument
    xcodebuild -create-xcframework \
        -framework "$FRAMEWORK_DIR" \
        -output "$MACOS_XCFRAMEWORK_DIR/${LIB_NAME}.xcframework"
    
    # Clean up intermediate files
    rm -f "$MACOS_BUILD_DIR/lib${LIB_NAME}_universal.a"
    rm -rf "$MACOS_XCFRAMEWORK_DIR/macos-framework"
    
    echo "✔ macOS xcframework created"
    echo "📦 macOS xcframework built to: $MACOS_XCFRAMEWORK_DIR"
    ls -la "$MACOS_XCFRAMEWORK_DIR/${LIB_NAME}.xcframework/"
else
    echo "⚠️ macOS libraries not found"
    exit 1
fi
