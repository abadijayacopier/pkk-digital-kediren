class VillageProfile {
  final String namaDesa;
  final String kecamatan;
  final String kabupaten;
  final String provinsi;
  final String ketuaTpPkk;
  final String ketuaPokjaIv;
  final String alamatKantor;
  final String tahunAnggaran;

  const VillageProfile({
    this.namaDesa = 'Desa Kediren',
    this.kecamatan = 'Kecamatan Lembeyan',
    this.kabupaten = 'Kabupaten Magetan',
    this.provinsi = 'Jawa Timur',
    this.ketuaTpPkk = 'Ny. SUNARSIH WAKINO',
    this.ketuaPokjaIv = 'PRAMUNGATUN',
    this.alamatKantor = 'Jl. Raya Desa Kediren, Kec. Lembeyan, Kab. Magetan',
    this.tahunAnggaran = '',
  });

  String get printSubHeader =>
      'TIM PENGGERAK PKK ${namaDesa.toUpperCase()} ${kecamatan.toUpperCase()}';

  String get shortVillageName =>
      namaDesa.replaceFirst(RegExp(r'^Desa\s+', caseSensitive: false), '').trim();

  VillageProfile copyWith({
    String? namaDesa,
    String? kecamatan,
    String? kabupaten,
    String? provinsi,
    String? ketuaTpPkk,
    String? ketuaPokjaIv,
    String? alamatKantor,
    String? tahunAnggaran,
  }) {
    return VillageProfile(
      namaDesa: namaDesa ?? this.namaDesa,
      kecamatan: kecamatan ?? this.kecamatan,
      kabupaten: kabupaten ?? this.kabupaten,
      provinsi: provinsi ?? this.provinsi,
      ketuaTpPkk: ketuaTpPkk ?? this.ketuaTpPkk,
      ketuaPokjaIv: ketuaPokjaIv ?? this.ketuaPokjaIv,
      alamatKantor: alamatKantor ?? this.alamatKantor,
      tahunAnggaran: tahunAnggaran ?? this.tahunAnggaran,
    );
  }

  factory VillageProfile.fromJson(Map<String, dynamic> json) {
    return VillageProfile(
      namaDesa: (json['namaDesa'] ?? 'Desa Kediren').toString(),
      kecamatan: (json['kecamatan'] ?? 'Kecamatan Lembeyan').toString(),
      kabupaten: (json['kabupaten'] ?? 'Kabupaten Magetan').toString(),
      provinsi: (json['provinsi'] ?? 'Jawa Timur').toString(),
      ketuaTpPkk: (json['ketuaTpPkk'] ?? 'Ny. SUNARSIH WAKINO').toString(),
      ketuaPokjaIv: (json['ketuaPokjaIv'] ?? 'PRAMUNGATUN').toString(),
      alamatKantor: (json['alamatKantor'] ??
              'Jl. Raya Desa Kediren, Kec. Lembeyan, Kab. Magetan')
          .toString(),
      tahunAnggaran: (json['tahunAnggaran'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'namaDesa': namaDesa,
        'kecamatan': kecamatan,
        'kabupaten': kabupaten,
        'provinsi': provinsi,
        'ketuaTpPkk': ketuaTpPkk,
        'ketuaPokjaIv': ketuaPokjaIv,
        'alamatKantor': alamatKantor,
        'tahunAnggaran': tahunAnggaran,
      };
}

class SurveyPin {
  final String id;
  final String bookKey;
  final String bookTitle;
  final String recordId;
  final String label;
  final String summary;
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime updatedAt;

  const SurveyPin({
    required this.id,
    required this.bookKey,
    required this.bookTitle,
    required this.recordId,
    required this.label,
    required this.summary,
    required this.latitude,
    required this.longitude,
    required this.updatedAt,
    this.accuracyMeters,
  });

  String get coordText =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  String get gpsTag =>
      '[GPS: ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}]';

  factory SurveyPin.fromJson(Map<String, dynamic> json) {
    return SurveyPin(
      id: (json['id'] ?? '').toString(),
      bookKey: (json['bookKey'] ?? '').toString(),
      bookTitle: (json['bookTitle'] ?? '').toString(),
      recordId: (json['recordId'] ?? '').toString(),
      label: (json['label'] ?? 'Titik Survei').toString(),
      summary: (json['summary'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      accuracyMeters: (json['accuracyMeters'] as num?)?.toDouble(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookKey': bookKey,
        'bookTitle': bookTitle,
        'recordId': recordId,
        'label': label,
        'summary': summary,
        'latitude': latitude,
        'longitude': longitude,
        'accuracyMeters': accuracyMeters,
        'updatedAt': updatedAt.toIso8601String(),
      };
}

class LocalActivityLog {
  final String title;
  final String detail;
  final String category;
  final DateTime timestamp;

  const LocalActivityLog({
    required this.title,
    required this.detail,
    required this.category,
    required this.timestamp,
  });

  factory LocalActivityLog.fromJson(Map<String, dynamic> json) {
    return LocalActivityLog(
      title: (json['title'] ?? '').toString(),
      detail: (json['detail'] ?? '').toString(),
      category: (json['category'] ?? 'Sistem').toString(),
      timestamp: DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'detail': detail,
        'category': category,
        'timestamp': timestamp.toIso8601String(),
      };
}

class PrinterConfig {
  final String paperSize; // 'F4' (330x215mm) or 'A4' (297x210mm)
  final String defaultMode; // 'asli' or 'modern'
  final bool includeSignature;
  final String preferredPrinterName;

  const PrinterConfig({
    this.paperSize = 'F4',
    this.defaultMode = 'asli',
    this.includeSignature = true,
    this.preferredPrinterName = 'Printer Sistem Android (Wi-Fi / Bluetooth / PDF)',
  });

  PrinterConfig copyWith({
    String? paperSize,
    String? defaultMode,
    bool? includeSignature,
    String? preferredPrinterName,
  }) {
    return PrinterConfig(
      paperSize: paperSize ?? this.paperSize,
      defaultMode: defaultMode ?? this.defaultMode,
      includeSignature: includeSignature ?? this.includeSignature,
      preferredPrinterName: preferredPrinterName ?? this.preferredPrinterName,
    );
  }

  factory PrinterConfig.fromJson(Map<String, dynamic> json) {
    return PrinterConfig(
      paperSize: (json['paperSize'] ?? 'F4').toString(),
      defaultMode: (json['defaultMode'] ?? 'asli').toString(),
      includeSignature: json['includeSignature'] != false,
      preferredPrinterName: (json['preferredPrinterName'] ??
              'Printer Sistem Android (Wi-Fi / Bluetooth / PDF)')
          .toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'paperSize': paperSize,
        'defaultMode': defaultMode,
        'includeSignature': includeSignature,
        'preferredPrinterName': preferredPrinterName,
      };
}
