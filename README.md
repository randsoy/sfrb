# sfrb

Flutter Rust FFI plugin with prebuilt binaries.

## Build SDK

```bash
# Build native libraries for all platforms
./tool/build_all.sh

# Package the SDK
./tool/package_sdk.sh
```

## Integration

### 1. Local path dependency

```yaml
dependencies:
  sfrb:
    path: ./build/sdk_release
```

### 2. Git dependency

```yaml
dependencies:
  sfrb:
    git:
      url: https://github.com/yourrepo/sfrb-sdk.git
      ref: main
```

### 3. Private Pub repository

```yaml
dependencies:
  sfrb: ^0.0.1
```

## Usage

```dart
import 'package:sfrb/sfrb.dart';

void main() async {
  await Sfrb.init();
  
  // Use SDK features
}
```

## Project Structure

- `tool/` - Build and packaging scripts
- `lib/` - Dart API
- `rust/` - Rust source code
- `build/` - Build output and SDK package

## Supported Platforms

- Android (armeabi-v7a, arm64-v8a, x86_64)
- iOS (xcframework)
- macOS (xcframework)
- Linux (so)
- Windows (dll)
