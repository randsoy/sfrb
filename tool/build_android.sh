#!/usr/bin/env bash
set -e

echo "🤖 Building Android..."

# Load common configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/build_common.sh"

cd "$RUST_DIR"

# Requires Android NDK and cargo-ndk
# cargo install cargo-ndk

if command -v cargo-ndk &> /dev/null; then
    # Output to build/android_libs, matching package_sdk.sh
    ANDROID_BUILD_DIR="$ROOT/build/android_libs"
    mkdir -p "$ANDROID_BUILD_DIR"
    
    # Build for each architecture
    cargo ndk -t armeabi-v7a -t arm64-v8a -t x86_64 -o "$ANDROID_BUILD_DIR" build --release
    
    echo "✔ Android build complete"
    echo "📦 Android libraries built to: $ANDROID_BUILD_DIR"
    ls -la "$ANDROID_BUILD_DIR/"
else
    echo "⚠️ cargo-ndk not found. Install with: cargo install cargo-ndk"
    exit 1
fi
