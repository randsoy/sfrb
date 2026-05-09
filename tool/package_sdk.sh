#!/usr/bin/env bash
set -e

echo "📦 Flutter Rust SDK Packaging (Prebuilt Binaries)"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$ROOT/build/sdk_release"

# Read plugin name from pubspec.yaml
LIB_NAME=$(grep -E "^name:" "$ROOT/pubspec.yaml" | sed 's/name: //' | tr -d ' ')

# Read version from pubspec.yaml
SDK_VERSION=$(grep -E "^version:" "$ROOT/pubspec.yaml" | sed 's/version: //' | tr -d ' ')

echo "ROOT=$ROOT"
echo "OUT=$OUT"
echo "LIB_NAME=$LIB_NAME"
echo "SDK_VERSION=$SDK_VERSION"

# =========================
# 1. Clean output directory
# =========================
rm -rf "$OUT"
mkdir -p "$OUT"

# =========================
# 2. Dart API
# =========================
echo "📦 Copying Dart API..."

cp -R "$ROOT/lib" "$OUT/lib"
cp "$ROOT/pubspec.yaml" "$OUT/pubspec.yaml"

# =========================
# 2.1 Copy license files
# =========================
echo "📄 Copying license and documentation..."

# LICENSE file (required)
if [ -f "$ROOT/LICENSE" ]; then
  cp "$ROOT/LICENSE" "$OUT/LICENSE"
  echo "✔ LICENSE copied"
else
  echo "⚠️ LICENSE file not found"
fi

# README.md (optional)
if [ -f "$ROOT/README.md" ]; then
  cp "$ROOT/README.md" "$OUT/README.md"
  echo "✔ README.md copied"
fi

# CHANGELOG.md (optional, required for pub.dev)
if [ -f "$ROOT/CHANGELOG.md" ]; then
  cp "$ROOT/CHANGELOG.md" "$OUT/CHANGELOG.md"
  echo "✔ CHANGELOG.md copied"
fi

# INSTALL.md (installation guide)
if [ -f "$ROOT/INSTALL.md" ]; then
  cp "$ROOT/INSTALL.md" "$OUT/INSTALL.md"
  echo "✔ INSTALL.md copied"
fi

# =========================
# 3. Android (jniLibs) - included only during packaging
# =========================
echo "🤖 Setting up Android..."

# Android library path (can be from other locations like build/android_libs)
ANDROID_LIBS_SRC="$ROOT/build/android_libs"
ANDROID_DST="$OUT/android/src/main/jniLibs"

# Prefer build/android_libs, fallback to android/src/main/jniLibs
if [ -d "$ANDROID_LIBS_SRC" ]; then
  LIB_SRC="$ANDROID_LIBS_SRC"
elif [ -d "$ROOT/android/src/main/jniLibs" ]; then
  LIB_SRC="$ROOT/android/src/main/jniLibs"
else
  LIB_SRC=""
fi

if [ -n "$LIB_SRC" ] && [ -d "$LIB_SRC" ]; then
  mkdir -p "$ANDROID_DST"
  cp -R "$LIB_SRC/"* "$ANDROID_DST/"
  echo "✔ Android jniLibs copied from $LIB_SRC"
  
  cp "$ROOT/android/.gitignore" "$OUT/android/.gitignore"

  # Check for required architectures
  for arch in armeabi-v7a arm64-v8a x86_64; do
    if [ -f "$ANDROID_DST/$arch/lib${LIB_NAME}.so" ]; then
      echo "  ✔ Found lib${LIB_NAME}.so for $arch"
    else
      echo "  ⚠️ Missing lib${LIB_NAME}.so for $arch"
    fi
  done
else
  echo "⚠️ Android jniLibs not found"
  echo "   Place compiled .so files in build/android_libs/ or android/src/main/jniLibs/"
fi

# Create build.gradle without cargokit (regardless of whether libraries exist)
mkdir -p "$OUT/android"
cat > "$OUT/android/build.gradle" << EOF
// ${LIB_NAME} SDK - Prebuilt Binaries (No Rust/CargoKit)

group 'com.example.${LIB_NAME}'
version '1.0'

buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath 'com.android.tools.build:gradle:7.3.0'
    }
}

rootProject.allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

apply plugin: 'com.android.library'

android {
    if (project.android.hasProperty("namespace")) {
        namespace 'com.example.${LIB_NAME}'
    }
    compileSdkVersion 33
    
    compileOptions {
        sourceCompatibility JavaVersion.VERSION_1_8
        targetCompatibility JavaVersion.VERSION_1_8
    }

    defaultConfig {
        minSdkVersion 19
    }
    
    // Prebuilt library config (no NDK required)
    sourceSets {
        main {
            jniLibs.srcDirs = ['src/main/jniLibs']
        }
    }
}
EOF

# Create AndroidManifest.xml
mkdir -p "$OUT/android/src/main"
cat > "$OUT/android/src/main/AndroidManifest.xml" << 'EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
</manifest>
EOF

echo "✔ Android build.gradle created (no cargokit)"

# =========================
# 4. iOS (xcframework) - following official documentation
# =========================
echo "🍎 Copying iOS frameworks..."

# Prefer build/ios, fallback to ios/
IOS_BUILD_DIR="$ROOT/build/ios"
if [ -d "$IOS_BUILD_DIR" ]; then
  IOS_SRC="$IOS_BUILD_DIR"
else
  IOS_SRC="$ROOT/ios"
fi

IOS_DST="$OUT/ios"
mkdir -p "$IOS_DST"

if [ -d "$IOS_SRC" ]; then
  # Copy Classes directory
  if [ -d "$ROOT/ios/Classes" ]; then
    mkdir -p "$IOS_DST/Classes"
    cp "$ROOT/ios/Classes/"* "$IOS_DST/Classes/" 2>/dev/null || true
  fi
  
  # Create Frameworks directory and copy xcframework
  mkdir -p "$IOS_DST/Frameworks"
  if [ -d "$IOS_BUILD_DIR" ]; then
    find "$IOS_BUILD_DIR" -name "*.xcframework" -exec cp -R {} "$IOS_DST/Frameworks/" \;
  fi
  
  # Generate podspec from template
  if [ -f "$ROOT/tool/templates/ios.podspec.template" ]; then
    sed -e "s/@SDK_VERSION@/$SDK_VERSION/g" -e "s/@LIB_NAME@/$LIB_NAME/g" \
        "$ROOT/tool/templates/ios.podspec.template" > "$IOS_DST/${LIB_NAME}.podspec"
    echo "✔ iOS podspec created"
  else
    echo "⚠️ Template not found"
  fi
  
  echo "✔ iOS SDK copied"
else
  echo "⚠️ iOS folder not found"
fi

# =========================
# 5. macOS (xcframework)
# =========================
echo "🖥️ Copying macOS libraries..."

# Prefer build/macos
MACOS_BUILD_DIR="$ROOT/build/macos"
if [ -d "$MACOS_BUILD_DIR" ]; then
  MACOS_SRC="$MACOS_BUILD_DIR"
else
  MACOS_SRC="$ROOT/macos"
fi

MACOS_DST="$OUT/macos"
mkdir -p "$MACOS_DST"

if [ -d "$MACOS_SRC" ]; then
  # Copy Classes directory
  if [ -d "$ROOT/macos/Classes" ]; then
    mkdir -p "$MACOS_DST/Classes"
    cp "$ROOT/macos/Classes/"* "$MACOS_DST/Classes/" 2>/dev/null || true
  fi
  
  # Copy xcframework
  mkdir -p "$MACOS_DST/Frameworks"
  if [ -d "$ROOT/build/macos" ]; then
    cp -R "$ROOT/build/macos/${LIB_NAME}.xcframework" "$MACOS_DST/Frameworks/"
  fi
  
  # macOS uses the same podspec as iOS
  if [ -f "$ROOT/tool/templates/mac.podspec.template" ]; then
    sed -e "s/@SDK_VERSION@/$SDK_VERSION/g" -e "s/@LIB_NAME@/$LIB_NAME/g" \
        "$ROOT/tool/templates/mac.podspec.template" > "$MACOS_DST/${LIB_NAME}.podspec"
    echo "✔ macOS podspec created from template"
  fi
  
  echo "✔ macOS SDK copied"
else
  echo "⚠️ macOS folder not found"
fi

# =========================
# 6. Linux
# =========================
echo "🐧 Copying Linux libraries..."

# Prefer build/linux, fallback to linux/
LINUX_BUILD_DIR="$ROOT/build/linux"
if [ -d "$LINUX_BUILD_DIR" ] && [ "$(ls -A "$LINUX_BUILD_DIR"/*.so 2>/dev/null)" ]; then
  LINUX_SRC="$LINUX_BUILD_DIR"
else
  LINUX_SRC="$ROOT/linux"
fi

LINUX_DST="$OUT/linux"

if [ -d "$LINUX_SRC" ] && [ "$(ls -A "$LINUX_SRC"/*.so 2>/dev/null)" ]; then
  mkdir -p "$LINUX_DST"
  cp "$LINUX_SRC/"*.so "$LINUX_DST/"
  echo "✔ Linux libraries copied"
fi

# =========================
# 7. Windows
# =========================
echo "🪟 Copying Windows libraries..."

# Prefer build/windows, fallback to windows/
WINDOWS_BUILD_DIR="$ROOT/build/windows"
if [ -d "$WINDOWS_BUILD_DIR" ] && [ "$(ls -A "$WINDOWS_BUILD_DIR"/*.dll 2>/dev/null)" ]; then
  WINDOWS_SRC="$WINDOWS_BUILD_DIR"
else
  WINDOWS_SRC="$ROOT/windows"
fi

WINDOWS_DST="$OUT/windows"

if [ -d "$WINDOWS_SRC" ] && [ "$(ls -A "$WINDOWS_SRC"/*.dll 2>/dev/null)" ]; then
  mkdir -p "$WINDOWS_DST"
  cp "$WINDOWS_SRC/"*.dll "$WINDOWS_DST/"
  echo "✔ Windows libraries copied"
fi

# =========================
# 8. Security check (remove source code)
# =========================
echo "🔍 Removing source code..."

rm -rf "$OUT/rust" 2>/dev/null || true
rm -rf "$OUT/cargokit" 2>/dev/null || true
rm -rf "$OUT/build" 2>/dev/null || true
rm -rf "$OUT/.git" 2>/dev/null || true
rm -rf "$OUT/tool" 2>/dev/null || true

# =========================
# 9. Create usage documentation
# =========================
cat > "$OUT/README_SDK.md" <<EOF
# ${LIB_NAME} SDK

Prebuilt Flutter SDK, no Rust environment required.

## Integration

### 1. Local path dependency

In your project's \`pubspec.yaml\`:

```yaml
dependencies:
  ${LIB_NAME}:
    path: /path/to/sdk_release
```

### 2. Git dependency

```yaml
dependencies:
  ${LIB_NAME}:
    git:
      url: https://github.com/yourrepo/${LIB_NAME}-sdk.git
      ref: main
```

### 3. Private Pub repository

After publishing to private pub repository:

```yaml
dependencies:
  ${LIB_NAME}: ^0.0.1
```

## Usage Example

```dart
import 'package:${LIB_NAME}/${LIB_NAME}.dart';

void main() async {
  await ${LIB_NAME}.init();
  
  // Use SDK features
  // ...
}
```

## Supported Platforms

- Android (armeabi-v7a, arm64-v8a, x86_64)
- iOS (xcframework)
- macOS (dylib/framework)
- Linux (so)
- Windows (dll)

## Notes

- This SDK contains prebuilt binaries, no Rust source code included
- Ensure target platform architecture matches the provided libraries
EOF

echo "✔ README_SDK.md created"

# =========================
# 10. Output structure verification
# =========================
echo ""
echo "✅ SDK PACKAGE COMPLETE"
echo "📦 Output: $OUT"
echo ""

echo "📁 Final structure:"
find "$OUT" -type f | sort

echo ""
echo "🎉 Ready for distribution!"
echo ""
echo "Distribution methods:"
echo "  1. ZIP archive for distribution"
echo "  2. Upload to Git repository"
echo "  3. Publish to pub.dev (modify pubspec.yaml)"
