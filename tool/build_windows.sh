#!/usr/bin/env bash
set -e

echo "🪟 Building Windows..."

# Load common configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/build_common.sh"

cd "$RUST_DIR"

rustup target add x86_64-pc-windows-gnu 2>/dev/null || true
cargo build --release --target x86_64-pc-windows-gnu 2>/dev/null || echo "⚠️ Windows build skipped"

if [ -f "target/x86_64-pc-windows-gnu/release/${LIB_NAME}.dll" ]; then
    WINDOWS_BUILD_DIR="$ROOT/build/windows"
    mkdir -p "$WINDOWS_BUILD_DIR"
    cp "target/x86_64-pc-windows-gnu/release/${LIB_NAME}.dll" "$WINDOWS_BUILD_DIR/"
    echo "✔ Windows build complete"
    echo "📦 Windows library built to: $WINDOWS_BUILD_DIR"
else
    echo "⚠️ Windows library not found"
    exit 1
fi
