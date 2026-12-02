class AppConfig {
  static const String appName = 'PKK Digital';
  static const String appSubtitle = 'Desa Kediren · Pokja IV';
  static const String packageId = 'id.desakediren.pkkdigital';

  /// Endpoint backend default (dapat diubah saat build lewat --dart-define=API_BASE_URL=...)
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://pkk-digital-kediren.vercel.app/api/gas',
  );

  /// Repository GitHub sumber rilis APK & metadata version.json
  static const String githubOwner = String.fromEnvironment(
    'GITHUB_OWNER',
    defaultValue: 'abadijayacopier',
  );
  static const String githubRepo = String.fromEnvironment(
    'GITHUB_REPO',
    defaultValue: 'pkk-digital-kediren',
  );

  static String get versionJsonUrl =>
      'https://github.com/$githubOwner/$githubRepo/releases/latest/download/version.json';

  static String get githubLatestReleaseApiUrl =>
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  static String get githubRepoUrl =>
      'https://github.com/$githubOwner/$githubRepo';

  /// Koordinat default Desa Kediren, Kecamatan Lembeyan, Kabupaten Magetan
  static const double defaultLatitude = -7.7165;
  static const double defaultLongitude = 111.4045;

  /// Developer info
  static const String developerName = 'Supriyanto';
  static const String developerOrg = 'Abadi Jaya · Desa Kediren';
}
