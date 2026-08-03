import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../di/injection.dart';
import '../repositories/repositories.dart';

class DeviceHeartbeatService {
  DeviceHeartbeatService(this._repository, this._prefs);

  final PlatformRepository _repository;
  final SharedPreferences _prefs;
  final _random = Random();

  static const _deviceIdKey = 'device_id';

  Future<void> pingIfNeeded({required String role}) async {
    final normalizedRole = role.toUpperCase();
    if (!{'ADMIN', 'STAFF', 'KITCHEN'}.contains(normalizedRole)) {
      return;
    }

    try {
      var deviceId = _prefs.getString(_deviceIdKey);
      deviceId ??= _createDeviceId();
      await _prefs.setString(_deviceIdKey, deviceId);

      await _repository.sendDeviceHeartbeat(
        deviceId: deviceId,
        deviceName: kIsWeb ? 'web' : Platform.localHostname,
        platform: _platformName(),
        appVersion: '1.0.0',
      );
    } catch (_) {
      // Heartbeat is best-effort and should not block the app.
    }
  }

  String _createDeviceId() {
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(16);
    final suffix = _random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return 'dev-$stamp-$suffix';
  }

  String _platformName() {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isLinux) return 'linux';
    return 'unknown';
  }
}

Future<void> sendDeviceHeartbeatForRole(String role) {
  return DeviceHeartbeatService(
    getIt<PlatformRepository>(),
    getIt<SharedPreferences>(),
  ).pingIfNeeded(role: role);
}
