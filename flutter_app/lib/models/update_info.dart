class ApkAssetInfo {
  final String abi;
  final String downloadUrl;
  final String? sha256;
  final int? sizeBytes;
  final String fileName;

  const ApkAssetInfo({
    required this.abi,
    required this.downloadUrl,
    required this.fileName,
    this.sha256,
    this.sizeBytes,
  });

  String get formattedSize {
    final bytes = sizeBytes;
    if (bytes == null || bytes <= 0) return 'Ukuran menyesuaikan';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

class AppUpdateInfo {
  final String version;
  final int buildNumber;
  final bool forceUpdate;
  final String releaseNotes;
  final String? releaseDate;
  final ApkAssetInfo asset;

  const AppUpdateInfo({
    required this.version,
    required this.buildNumber,
    required this.forceUpdate,
    required this.releaseNotes,
    required this.asset,
    this.releaseDate,
  });

  /// Bandingkan versi semantik (misal 1.0.2 vs 1.0.1) dan buildNumber dasar
  /// agar aman dari offset versionCode split-ABI Flutter (+1000/+2000).
  bool isNewerThan({
    required String currentVersion,
    required int currentBuildNumber,
  }) {
    final semverCmp = compareSemver(version, currentVersion);
    if (semverCmp != 0) return semverCmp > 0;
    // Normalisasi offset split-ABI Flutter (misal 2001 -> 1, 1001 -> 1)
    final normalizedCurrentBuild =
        currentBuildNumber >= 1000 ? currentBuildNumber % 1000 : currentBuildNumber;
    final normalizedRemoteBuild =
        buildNumber >= 1000 ? buildNumber % 1000 : buildNumber;
    return normalizedRemoteBuild > normalizedCurrentBuild;
  }

  static int compareSemver(String a, String b) {
    final pa = _parseSemver(a);
    final pb = _parseSemver(b);
    for (var i = 0; i < 3; i++) {
      if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
    }
    return 0;
  }

  static List<int> _parseSemver(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first.split('-').first;
    final parts = cleaned.split('.');
    return List<int>.generate(3, (i) {
      if (i >= parts.length) return 0;
      return int.tryParse(parts[i]) ?? 0;
    });
  }
}
