#!/usr/bin/env bash
set -e

echo "🔨 Building Rust Library for All Platforms"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Build for each platform
echo ""
echo "=== Building Android ==="
bash "$SCRIPT_DIR/build_android.sh"

echo ""
echo "=== Building iOS ==="
bash "$SCRIPT_DIR/build_ios.sh"

echo ""
echo "=== Building macOS ==="
bash "$SCRIPT_DIR/build_macos.sh"

echo ""
echo "=== Building Linux ==="
bash "$SCRIPT_DIR/build_linux.sh"

echo ""
echo "=== Building Windows ==="
bash "$SCRIPT_DIR/build_windows.sh"

echo ""
echo "✅ All builds complete!"
echo ""
echo "Next step: Run ./tool/package_sdk.sh to create distributable SDK"
