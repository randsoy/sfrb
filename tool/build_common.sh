#!/usr/bin/env bash
# Common build configuration for all platforms

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUST_DIR="$ROOT/rust"

# Read plugin name from pubspec.yaml
LIB_NAME=$(grep -E "^name:" "$ROOT/pubspec.yaml" | sed 's/name: //' | tr -d ' ')

# Read version from pubspec.yaml
SDK_VERSION=$(grep -E "^version:" "$ROOT/pubspec.yaml" | sed 's/version: //' | tr -d ' ')
