import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/village_profile.dart';

class StorageService {
  static const _tokenKey = 'pkk_digital_session_token';
  static const _villageKey = 'pkk_village_profile_v1';
  static const _pinsKey = 'pkk_survey_pins_v1';
  static const _logsKey = 'pkk_local_activity_logs_v1';
  static const _printerKey = 'pkk_printer_config_v1';
  static const _autoGpsKey = 'pkk_auto_gps_enabled';
  static const _syncGpsTagKey = 'pkk_sync_gps_tag_keterangan';
  static const _preferCardKey = 'pkk_prefer_card_view';

  final FlutterSecureStorage _secureStorage;

  StorageService({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  // ---- Auth Token ----

  Future<String?> getToken() async {
    try {
      return await _secureStorage.read(key: _tokenKey);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_tokenKey);
    }
  }

  Future<void> saveToken(String token) async {
    try {
      await _secureStorage.write(key: _tokenKey, value: token);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
    }
  }

  Future<void> clearToken() async {
    try {
      await _secureStorage.delete(key: _tokenKey);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  // ---- Village Profile ----

  Future<VillageProfile> getVillageProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_villageKey);
    if (raw == null || raw.isEmpty) return const VillageProfile();
    try {
      return VillageProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const VillageProfile();
    }
  }

  Future<void> saveVillageProfile(VillageProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_villageKey, jsonEncode(profile.toJson()));
  }

  // ---- Printer Config ----

  Future<PrinterConfig> getPrinterConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_printerKey);
    if (raw == null || raw.isEmpty) return const PrinterConfig();
    try {
      return PrinterConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const PrinterConfig();
    }
  }

  Future<void> savePrinterConfig(PrinterConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_printerKey, jsonEncode(config.toJson()));
  }

  // ---- Preferences ----

  Future<bool> getAutoGpsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_autoGpsKey) ?? true;
  }

  Future<void> setAutoGpsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoGpsKey, value);
  }

  Future<bool> getSyncGpsTagEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_syncGpsTagKey) ?? false;
  }

  Future<void> setSyncGpsTagEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_syncGpsTagKey, value);
  }

  Future<bool> getPreferCardView() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_preferCardKey) ?? true;
  }

  Future<void> setPreferCardView(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_preferCardKey, value);
  }

  // ---- Survey GPS Pins ----

  Future<List<SurveyPin>> getSurveyPins() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pinsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map>()
          .map((e) => SurveyPin.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> upsertSurveyPin(SurveyPin pin) async {
    final pins = await getSurveyPins();
    final idx = pins.indexWhere(
      (p) =>
          p.id == pin.id ||
          (p.bookKey == pin.bookKey &&
              p.recordId.isNotEmpty &&
              p.recordId == pin.recordId),
    );
    if (idx >= 0) {
      pins[idx] = pin;
    } else {
      pins.insert(0, pin);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _pinsKey,
      jsonEncode(pins.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> deleteSurveyPin({
    required String bookKey,
    required String recordId,
  }) async {
    final pins = await getSurveyPins();
    pins.removeWhere((p) => p.bookKey == bookKey && p.recordId == recordId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _pinsKey,
      jsonEncode(pins.map((e) => e.toJson()).toList()),
    );
  }

  Future<SurveyPin?> findPinForRecord({
    required String bookKey,
    required String recordId,
    Map<String, dynamic>? record,
  }) async {
    final pins = await getSurveyPins();
    for (final p in pins) {
      if (p.bookKey == bookKey && p.recordId == recordId) return p;
    }
    if (record != null) {
      final parsed = extractGpsFromRecord(record);
      if (parsed != null) {
        return SurveyPin(
          id: '$bookKey::$recordId',
          bookKey: bookKey,
          bookTitle: bookKey,
          recordId: recordId,
          label: 'Lokasi Tersinkron',
          summary: '',
          latitude: parsed.$1,
          longitude: parsed.$2,
          updatedAt: DateTime.now(),
        );
      }
    }
    return null;
  }

  /// Ekstrak koordinat [GPS: -7.716500, 111.404500] dari kolom teks catatan (jika ada)
  static (double, double)? extractGpsFromRecord(Map<String, dynamic> record) {
    final regex = RegExp(
      r'\[GPS:\s*(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)\s*\]',
      caseSensitive: false,
    );
    for (final value in record.values) {
      final match = regex.firstMatch(value?.toString() ?? '');
      if (match != null) {
        final lat = double.tryParse(match.group(1) ?? '');
        final lng = double.tryParse(match.group(2) ?? '');
        if (lat != null && lng != null) {
          return (lat, lng);
        }
      }
    }
    return null;
  }

  // ---- Local Activity Logs ----

  Future<List<LocalActivityLog>> getLocalLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_logsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map>()
          .map((e) => LocalActivityLog.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addLocalLog({
    required String title,
    required String detail,
    String category = 'Aktivitas',
  }) async {
    final logs = await getLocalLogs();
    logs.insert(
      0,
      LocalActivityLog(
        title: title,
        detail: detail,
        category: category,
        timestamp: DateTime.now(),
      ),
    );
    final trimmed = logs.length > 100 ? logs.sublist(0, 100) : logs;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _logsKey,
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearLocalLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_logsKey);
  }
}
