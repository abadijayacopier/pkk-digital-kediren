import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../config/app_config.dart';
import '../models/update_info.dart';
import 'apk_installer_channel.dart';

class InstalledAppMeta {
  final String version;
  final int buildNumber;
  final String primaryAbi;
  final List<String> supportedAbis;

  const InstalledAppMeta({
    required this.version,
    required this.buildNumber,
    required this.primaryAbi,
    required this.supportedAbis,
  });

  String get displayVersion => 'v$version (Build $buildNumber)';
}

class UpdateCheckResult {
  final InstalledAppMeta installed;
  final AppUpdateInfo? availableUpdate;
  final String? errorMessage;

  const UpdateCheckResult({
    required this.installed,
    this.availableUpdate,
    this.errorMessage,
  });

  bool get hasUpdate => availableUpdate != null;
}

class DownloadProgressEvent {
  final int receivedBytes;
  final int totalBytes;
  final double bytesPerSecond;

  const DownloadProgressEvent({
    required this.receivedBytes,
    required this.totalBytes,
    required this.bytesPerSecond,
  });

  double? get fraction =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;

  int get percent => fraction != null ? (fraction! * 100).round() : 0;

  String get sizeProgressText {
    final recMb = receivedBytes / (1024 * 1024);
    if (totalBytes > 0) {
      final totMb = totalBytes / (1024 * 1024);
      return '${recMb.toStringAsFixed(1)} MB / ${totMb.toStringAsFixed(1)} MB';
    }
    return '${recMb.toStringAsFixed(1)} MB';
  }

  String get speedText {
    if (bytesPerSecond <= 0) return '';
    if (bytesPerSecond >= 1024 * 1024) {
      return '${(bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} MB/s';
    }
    return '${(bytesPerSecond / 1024).toStringAsFixed(0)} KB/s';
  }
}

class UpdateService {
  final Dio _dio;
  final ApkInstallerChannel installer;

  UpdateService({
    Dio? dio,
    ApkInstallerChannel? installer,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 12),
                followRedirects: true,
                headers: const {
                  'User-Agent': 'PKK-Digital-Kediren-Android-Updater',
                },
              ),
            ),
        installer = installer ?? ApkInstallerChannel();

  Future<InstalledAppMeta> getInstalledMeta() async {
    final pkg = await PackageInfo.fromPlatform();
    final buildNum = int.tryParse(pkg.buildNumber) ?? 1;
    var supportedAbis = <String>['arm64-v8a', 'armeabi-v7a'];
    if (Platform.isAndroid) {
      try {
        final android = await DeviceInfoPlugin().androidInfo;
        if (android.supportedAbis.isNotEmpty) {
          supportedAbis = android.supportedAbis;
        }
      } catch (_) {}
    }
    return InstalledAppMeta(
      version: pkg.version,
      buildNumber: buildNum,
      primaryAbi: supportedAbis.first,
      supportedAbis: supportedAbis,
    );
  }

  /// Mengecek pembaruan dari GitHub Releases:
  /// 1) Prioritas `releases/latest/download/version.json` (bebas rate-limit API GitHub & berisi SHA-256 per ABI)
  /// 2) Fallback otomatis ke GitHub Releases REST API bila rilis diunggah manual tanpa `version.json`.
  Future<UpdateCheckResult> checkForUpdate({bool silent = false}) async {
    final installed = await getInstalledMeta();
    try {
      AppUpdateInfo? remote = await _fetchFromVersionJson(installed.supportedAbis);
      remote ??= await _fetchFromGitHubReleasesApi(installed.supportedAbis);

      if (remote == null) {
        return UpdateCheckResult(installed: installed);
      }

      if (remote.isNewerThan(
        currentVersion: installed.version,
        currentBuildNumber: installed.buildNumber,
      )) {
        return UpdateCheckResult(
          installed: installed,
          availableUpdate: remote,
        );
      }

      return UpdateCheckResult(installed: installed);
    } catch (e) {
      return UpdateCheckResult(
        installed: installed,
        errorMessage: silent
            ? null
            : 'Tidak dapat memeriksa pembaruan saat ini. Periksa koneksi internet Anda.',
      );
    }
  }

  Future<AppUpdateInfo?> _fetchFromVersionJson(List<String> supportedAbis) async {
    try {
      final resp = await _dio.get<dynamic>(
        AppConfig.versionJsonUrl,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      if (resp.statusCode != 200 || resp.data == null) return null;
      final parsed = jsonDecode(resp.data.toString());
      if (parsed is! Map) return null;
      final json = Map<String, dynamic>.from(parsed);

      final version = (json['version'] ?? '').toString().trim();
      if (version.isEmpty) return null;
      final buildNumber = int.tryParse((json['build_number'] ?? '1').toString()) ?? 1;
      final notes = (json['release_notes'] ?? 'Pembaruan aplikasi PKK Digital Kediren.')
          .toString();
      final force = json['force_update'] == true ||
          notes.toUpperCase().contains('[FORCE]');
      final releaseDate = json['release_date']?.toString();

      final apksMap = json['apks'] is Map
          ? Map<String, dynamic>.from(json['apks'] as Map)
          : <String, dynamic>{};

      final selected = _pickBestAssetFromMap(apksMap, supportedAbis, version);
      if (selected == null) return null;

      return AppUpdateInfo(
        version: version,
        buildNumber: buildNumber,
        forceUpdate: force,
        releaseNotes: notes.replaceAll('[FORCE]', '').trim(),
        releaseDate: releaseDate,
        asset: selected,
      );
    } catch (_) {
      return null;
    }
  }

  ApkAssetInfo? _pickBestAssetFromMap(
    Map<String, dynamic> apks,
    List<String> supportedAbis,
    String version,
  ) {
    final candidates = <String>[...supportedAbis, 'universal', 'default'];
    for (final key in candidates) {
      final raw = apks[key];
      if (raw is Map) {
        final m = Map<String, dynamic>.from(raw);
        final url = (m['url'] ?? '').toString().trim();
        if (url.isNotEmpty) {
          return ApkAssetInfo(
            abi: key,
            downloadUrl: url,
            sha256: m['sha256']?.toString(),
            sizeBytes: (m['size'] as num?)?.toInt(),
            fileName: (m['file_name'] ?? 'pkk-digital-$version-$key.apk').toString(),
          );
        }
      }
    }
    return null;
  }

  Future<AppUpdateInfo?> _fetchFromGitHubReleasesApi(
    List<String> supportedAbis,
  ) async {
    final resp = await _dio.get<dynamic>(
      AppConfig.githubLatestReleaseApiUrl,
      options: Options(
        headers: const {'Accept': 'application/vnd.github+json'},
        receiveTimeout: const Duration(seconds: 8),
      ),
    );
    if (resp.statusCode != 200 || resp.data is! Map) return null;
    final data = Map<String, dynamic>.from(resp.data as Map);

    final tagName = (data['tag_name'] ?? '').toString().trim();
    if (tagName.isEmpty) return null;
    final cleanVersion = tagName.replaceFirst(RegExp(r'^[vV]'), '');
    final body = (data['body'] ?? 'Pembaruan terbaru aplikasi PKK Digital tersedia.')
        .toString();
    final force = body.toUpperCase().contains('[FORCE]');
    final publishedAt = data['published_at']?.toString();

    final rawAssets = data['assets'];
    if (rawAssets is! List) return null;
    final apkAssets = rawAssets
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((a) => (a['name'] ?? '').toString().toLowerCase().endsWith('.apk'))
        .toList();
    if (apkAssets.isEmpty) return null;

    Map<String, dynamic>? chosen;
    String matchedAbi = 'universal';
    for (final abi in supportedAbis) {
      final match = apkAssets.where(
        (a) => (a['name'] ?? '').toString().toLowerCase().contains(abi.toLowerCase()),
      );
      if (match.isNotEmpty) {
        chosen = match.first;
        matchedAbi = abi;
        break;
      }
    }
    chosen ??= apkAssets.first;

    final downloadUrl = (chosen['browser_download_url'] ?? '').toString();
    if (downloadUrl.isEmpty) return null;

    return AppUpdateInfo(
      version: cleanVersion,
      buildNumber: 1,
      forceUpdate: force,
      releaseNotes: body.replaceAll('[FORCE]', '').trim(),
      releaseDate: publishedAt,
      asset: ApkAssetInfo(
        abi: matchedAbi,
        downloadUrl: downloadUrl,
        sizeBytes: (chosen['size'] as num?)?.toInt(),
        fileName: (chosen['name'] ?? 'pkk-digital-$cleanVersion.apk').toString(),
      ),
    );
  }

  /// Mengunduh APK dengan progress stream real-time & verifikasi SHA-256 (bila tersedia).
  Future<File> downloadAndVerifyApk({
    required AppUpdateInfo update,
    required void Function(DownloadProgressEvent event) onProgress,
    required void Function(String statusMessage) onStatusChange,
    CancelToken? cancelToken,
  }) async {
    final baseDir = await getExternalCacheDirectories();
    final targetDir = (baseDir != null && baseDir.isNotEmpty)
        ? baseDir.first
        : await getTemporaryDirectory();

    final updatesDir = Directory('${targetDir.path}/apk_updates');
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }

    // Bersihkan file APK lama agar tidak memenuhi penyimpanan
    try {
      await for (final entity in updatesDir.list()) {
        if (entity is File && entity.path.endsWith('.apk')) {
          await entity.delete();
        }
      }
    } catch (_) {}

    final safeName = update.asset.fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final filePath = '${updatesDir.path}/$safeName';
    final file = File(filePath);

    onStatusChange('Mengunduh pembaruan v${update.version} (${update.asset.abi})...');

    final stopwatch = Stopwatch()..start();
    var lastTimeMs = 0;
    var lastBytes = 0;
    var smoothedSpeed = 0.0;

    final downloadDio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(minutes: 10),
        followRedirects: true,
        headers: const {'User-Agent': 'PKK-Digital-Kediren-Android-Updater'},
      ),
    );

    await downloadDio.download(
      update.asset.downloadUrl,
      filePath,
      cancelToken: cancelToken,
      deleteOnError: true,
      onReceiveProgress: (received, total) {
        final effectiveTotal = total > 0 ? total : (update.asset.sizeBytes ?? -1);
        final nowMs = stopwatch.elapsedMilliseconds;
        final deltaMs = nowMs - lastTimeMs;
        if (deltaMs >= 350) {
          final deltaBytes = received - lastBytes;
          final instant = deltaBytes / (deltaMs / 1000.0);
          smoothedSpeed =
              smoothedSpeed == 0 ? instant : (smoothedSpeed * 0.65 + instant * 0.35);
          lastTimeMs = nowMs;
          lastBytes = received;
        }
        onProgress(
          DownloadProgressEvent(
            receivedBytes: received,
            totalBytes: effectiveTotal,
            bytesPerSecond: smoothedSpeed,
          ),
        );
      },
    );

    if (!await file.exists()) {
      throw Exception('File APK tidak ditemukan setelah proses unduhan.');
    }

    final expectedSha = update.asset.sha256?.trim().toLowerCase();
    if (expectedSha != null && expectedSha.isNotEmpty) {
      onStatusChange('Memverifikasi integritas file (SHA-256)...');
      final digest = await sha256.bind(file.openRead()).first;
      final actualSha = digest.toString().toLowerCase();
      if (actualSha != expectedSha) {
        await file.delete();
        throw Exception(
          'Verifikasi SHA-256 gagal! File unduhan rusak atau tidak cocok. Silakan coba unduh ulang.',
        );
      }
    }

    onStatusChange('APK siap dipasang.');
    return file;
  }
}
