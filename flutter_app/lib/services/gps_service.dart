import 'package:geolocator/geolocator.dart';

class GpsSnapshot {
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime capturedAt;

  const GpsSnapshot({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.capturedAt,
  });

  String get formattedCoords =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  String get formattedAccuracy => '±${accuracyMeters.toStringAsFixed(1)} m';

  String get gpsTag =>
      '[GPS: ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}]';
}

class GpsStatusInfo {
  final bool serviceEnabled;
  final LocationPermission permission;

  const GpsStatusInfo({
    required this.serviceEnabled,
    required this.permission,
  });

  bool get isReady =>
      serviceEnabled &&
      (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse);

  String get statusLabel {
    if (!serviceEnabled) return 'Layanan GPS perangkat mati';
    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return 'GPS aktif & diizinkan';
      case LocationPermission.denied:
        return 'Izin lokasi belum diberikan';
      case LocationPermission.deniedForever:
        return 'Izin lokasi ditolak permanen';
      case LocationPermission.unableToDetermine:
        return 'Status lokasi tidak diketahui';
    }
  }
}

class GpsService {
  Future<GpsStatusInfo> checkStatus() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    final permission = await Geolocator.checkPermission();
    return GpsStatusInfo(
      serviceEnabled: serviceEnabled,
      permission: permission,
    );
  }

  Future<GpsSnapshot> captureCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(
        'Layanan GPS belum aktif. Aktifkan lokasi pada pengaturan HP Anda.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw Exception('Izin akses lokasi GPS ditolak oleh pengguna.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin lokasi ditolak permanen. Buka Pengaturan Aplikasi untuk mengaktifkan GPS.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );

    return GpsSnapshot(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      capturedAt: DateTime.now(),
    );
  }

  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  Future<void> openAppSettings() => Geolocator.openAppSettings();
}
