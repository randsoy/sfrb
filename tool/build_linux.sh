#!/usr/bin/env bash
set -e

echo "🐧 Building Linux..."

# Load common configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/build_common.sh"

cd "$RUST_DIR"

rustup target add x86_64-unknown-linux-gnu 2>/dev/null || true
cargo build --release --target x86_64-unknown-linux-gnu 2>/dev/null || echo "⚠️ Linux build skipped"

if [ -f "target/x86_64-unknown-linux-gnu/release/lib${LIB_NAME}.so" ]; then
    LINUX_BUILD_DIR="$ROOT/build/linux"
    mkdir -p "$LINUX_BUILD_DIR"
    cp "target/x86_64-unknown-linux-gnu/release/lib${LIB_NAME}.so" "$LINUX_BUILD_DIR/"
    echo "✔ Linux build complete"
    echo "📦 Linux library built to: $LINUX_BUILD_DIR"
else
    echo "⚠️ Linux library not found"
    exit 1
fi
