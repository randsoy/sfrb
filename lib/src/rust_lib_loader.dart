import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'rust/frb_generated.dart';

/// SDK library name (matches Rust library name)
const String _kLibName = 'sfrb';

/// Sfrb SDK initialization class
class RustLibLoader {
  static bool _initialized = false;

  /// Initialize SDK, load precompiled Rust library
  static Future<void> init() async {
    if (_initialized) return;

    final lib = _loadLibrary();
    await RustLib.init(externalLibrary: lib);
    _initialized = true;
  }

  static ExternalLibrary? _loadLibrary() {
    try {
      if (Platform.isAndroid) {
        // Android: load .so from jniLibs
        return ExternalLibrary.open("lib$_kLibName.so");
      }

      if (Platform.isIOS) {
        // iOS: use process (statically linked to main binary)
        return ExternalLibrary.process(iKnowHowToUseIt: true);
      }

      if (Platform.isMacOS) {
        // macOS: load .dylib
        // In Flutter macOS app, dylib should be in Frameworks directory
        // Use DynamicLibrary.executable() to let system find @rpath
        return ExternalLibrary.open("lib$_kLibName.dylib");
      }

      if (Platform.isLinux) {
        // Linux: load .so
        return ExternalLibrary.open("lib$_kLibName.so");
      }

      if (Platform.isWindows) {
        // Windows: load .dll
        return ExternalLibrary.open("$_kLibName.dll");
      }

      throw UnsupportedError(
        "Unsupported platform: ${Platform.operatingSystem}",
      );
    } catch (e) {
      return null;
    }
  }
}
