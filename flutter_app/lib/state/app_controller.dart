import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/dashboard_data.dart';
import '../models/pokja_module.dart';
import '../models/user_model.dart';
import '../models/village_profile.dart';
import '../services/api_service.dart';
import '../services/gps_service.dart';
import '../services/print_export_service.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';

class AppController extends ChangeNotifier {
  final ApiService api;
  final StorageService storage;
  final GpsService gps;
  final UpdateService updater;
  final PrintExportService printer;

  AppController({
    ApiService? api,
    StorageService? storage,
    GpsService? gps,
    UpdateService? updater,
    PrintExportService? printer,
  })  : api = api ?? ApiService(),
        storage = storage ?? StorageService(),
        gps = gps ?? GpsService(),
        updater = updater ?? UpdateService(),
        printer = printer ?? PrintExportService();

  bool initializing = true;
  bool loadingDashboard = false;
  String? token;
  AppUser? user;
  List<PokjaModule> modules = [];
  DashboardData? dashboard;
  String? dashboardError;

  VillageProfile villageProfile = const VillageProfile();
  PrinterConfig printerConfig = const PrinterConfig();
  List<SurveyPin> surveyPins = [];
  List<LocalActivityLog> localLogs = [];
  bool autoGpsEnabled = true;
  bool syncGpsTagEnabled = false;
  bool preferCardView = true;

  GpsSnapshot? lastGps;
  GpsStatusInfo? gpsStatus;
  UpdateCheckResult? updateCheck;
  bool checkingUpdate = false;

  bool get isAuthenticated =>
      token != null && token!.isNotEmpty && user != null;

  Future<void> initialize() async {
    initializing = true;
    notifyListeners();

    villageProfile = await storage.getVillageProfile();
    printerConfig = await storage.getPrinterConfig();
    surveyPins = await storage.getSurveyPins();
    localLogs = await storage.getLocalLogs();
    autoGpsEnabled = await storage.getAutoGpsEnabled();
    syncGpsTagEnabled = await storage.getSyncGpsTagEnabled();
    preferCardView = await storage.getPreferCardView();

    try {
      gpsStatus = await gps.checkStatus();
    } catch (_) {}

    final savedToken = await storage.getToken();
    if (savedToken != null && savedToken.isNotEmpty) {
      try {
        final currentUser = await api.getCurrentUser(savedToken);
        final mods = await api.getPokjaIVModules(savedToken);
        token = savedToken;
        user = currentUser;
        modules = mods;
        await refreshDashboard();
      } catch (_) {
        await storage.clearToken();
        token = null;
        user = null;
      }
    }

    initializing = false;
    notifyListeners();
  }

  Future<UpdateCheckResult> checkForUpdates({bool silent = true}) async {
    checkingUpdate = true;
    notifyListeners();
    final result = await updater.checkForUpdate(silent: silent);
    updateCheck = result;
    checkingUpdate = false;
    notifyListeners();
    if (!silent) {
      await addLog(
        title: 'Cek Pembaruan Aplikasi',
        detail: result.hasUpdate
            ? 'Ditemukan versi baru v${result.availableUpdate!.version}'
            : (result.errorMessage ??
                'Aplikasi sudah versi terbaru (${result.installed.displayVersion}).'),
        category: 'Update',
      );
    }
    return result;
  }

  Future<void> login({
    required String username,
    required String password,
    required bool rememberDevice,
  }) async {
    final res = await api.login(username, password);
    token = res.token;
    user = res.user;
    if (rememberDevice) {
      await storage.saveToken(res.token);
    } else {
      await storage.clearToken();
    }
    modules = await api.getPokjaIVModules(res.token);
    await addLog(
      title: 'Masuk Aplikasi',
      detail: '${res.user.namaLengkap} (${res.user.role})',
      category: 'Akses',
    );
    notifyListeners();
    await refreshDashboard();
  }

  Future<void> logout() async {
    final activeToken = token;
    final currentName = user?.namaLengkap ?? 'Pengguna';
    if (activeToken != null && activeToken.isNotEmpty) {
      await api.logout(activeToken);
    }
    await storage.clearToken();
    await addLog(
      title: 'Keluar Aplikasi',
      detail: 'Sesi $currentName diakhiri.',
      category: 'Akses',
    );
    token = null;
    user = null;
    modules = [];
    dashboard = null;
    notifyListeners();
  }

  Future<void> refreshDashboard() async {
    final activeToken = token;
    if (activeToken == null || activeToken.isEmpty) return;
    loadingDashboard = true;
    dashboardError = null;
    notifyListeners();
    try {
      dashboard = await api.getDashboardBundle(activeToken);
    } catch (e) {
      dashboardError = e.toString();
    } finally {
      loadingDashboard = false;
      notifyListeners();
    }
  }

  Future<void> refreshGpsStatus({bool capturePosition = false}) async {
    try {
      gpsStatus = await gps.checkStatus();
      if (capturePosition) {
        lastGps = await gps.captureCurrentPosition();
      }
    } catch (_) {
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Future<GpsSnapshot> captureGps() async {
    final snap = await gps.captureCurrentPosition();
    lastGps = snap;
    gpsStatus = await gps.checkStatus();
    notifyListeners();
    return snap;
  }

  Future<void> updateVillageProfile(VillageProfile profile) async {
    villageProfile = profile;
    await storage.saveVillageProfile(profile);
    await addLog(
      title: 'Profil Desa Diperbarui',
      detail: '${profile.namaDesa}, ${profile.kecamatan}',
      category: 'Pengaturan',
    );
    notifyListeners();
  }

  Future<void> updatePrinterConfig(PrinterConfig config) async {
    printerConfig = config;
    await storage.savePrinterConfig(config);
    await addLog(
      title: 'Pengaturan Printer Disimpan',
      detail: 'Kertas ${config.paperSize} · Mode ${config.defaultMode.toUpperCase()}',
      category: 'Printer',
    );
    notifyListeners();
  }

  Future<void> setAutoGps(bool enabled) async {
    autoGpsEnabled = enabled;
    await storage.setAutoGpsEnabled(enabled);
    notifyListeners();
  }

  Future<void> setSyncGpsTag(bool enabled) async {
    syncGpsTagEnabled = enabled;
    await storage.setSyncGpsTagEnabled(enabled);
    notifyListeners();
  }

  Future<void> setPreferCardView(bool cardMode) async {
    preferCardView = cardMode;
    await storage.setPreferCardView(cardMode);
    notifyListeners();
  }

  Future<void> saveSurveyPin(SurveyPin pin) async {
    await storage.upsertSurveyPin(pin);
    surveyPins = await storage.getSurveyPins();
    notifyListeners();
  }

  Future<void> removeSurveyPin({
    required String bookKey,
    required String recordId,
  }) async {
    await storage.deleteSurveyPin(bookKey: bookKey, recordId: recordId);
    surveyPins = await storage.getSurveyPins();
    notifyListeners();
  }

  Future<void> addLog({
    required String title,
    required String detail,
    String category = 'Aktivitas',
  }) async {
    await storage.addLocalLog(title: title, detail: detail, category: category);
    localLogs = await storage.getLocalLogs();
    notifyListeners();
  }

  Future<void> clearLocalLogs() async {
    await storage.clearLocalLogs();
    localLogs = [];
    notifyListeners();
  }

  Future<Map<String, dynamic>> triggerCloudBackup() async {
    final activeToken = token;
    if (activeToken == null) throw const ApiException('Sesi belum aktif.');
    final res = await api.createPokjaIVBackup(activeToken);
    await addLog(
      title: 'Backup Google Drive',
      detail: (res['message'] ?? 'Backup manual berhasil dibuat.').toString(),
      category: 'Backup',
    );
    return res;
  }

  Future<Map<String, dynamic>> triggerDailyBackupSchedule() async {
    final activeToken = token;
    if (activeToken == null) throw const ApiException('Sesi belum aktif.');
    final res = await api.setupPokjaIVDailyBackup(activeToken);
    await addLog(
      title: 'Jadwal Backup Harian',
      detail: (res['message'] ?? 'Backup harian pukul 02.00 diaktifkan.').toString(),
      category: 'Backup',
    );
    return res;
  }

  Future<void> exportLocalJsonBackup() async {
    final activeToken = token;
    if (activeToken == null) throw const ApiException('Sesi belum aktif.');
    final allData = <String, dynamic>{
      'exported_at': DateTime.now().toIso8601String(),
      'village': villageProfile.toJson(),
      'survey_pins': surveyPins.map((e) => e.toJson()).toList(),
      'books': <String, dynamic>{},
    };
    for (final mod in modules) {
      final rows = await api.getPokjaIVRecords(activeToken, mod.key);
      (allData['books'] as Map<String, dynamic>)[mod.key] = {
        'title': mod.title,
        'fields': mod.fields,
        'records': rows,
      };
    }
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File('${dir.path}/Backup_PKK_Digital_Kediren_$stamp.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(allData));
    await addLog(
      title: 'Ekspor Arsip JSON Lokal',
      detail: 'Seluruh ${modules.length} buku & titik GPS diekspor.',
      category: 'Backup',
    );
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Arsip Backup JSON PKK Digital Desa Kediren',
    );
  }
}
