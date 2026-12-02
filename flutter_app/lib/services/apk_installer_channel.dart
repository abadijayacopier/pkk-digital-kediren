import 'dart:io';
import 'package:flutter/services.dart';

class ApkInstallerChannel {
  static const MethodChannel _channel =
      MethodChannel('id.desakediren.pkkdigital/installer');

  Future<bool> canRequestPackageInstalls() async {
    if (!Platform.isAndroid) return false;
    final result = await _channel.invokeMethod<bool>('canRequestPackageInstalls');
    return result ?? false;
  }

  Future<void> openInstallPermissionSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<bool>('openInstallPermissionSettings');
  }

  Future<void> installApk(String filePath) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Instalasi APK hanya tersedia di Android.');
    }
    await _channel.invokeMethod<bool>('installApk', {'filePath': filePath});
  }
}
