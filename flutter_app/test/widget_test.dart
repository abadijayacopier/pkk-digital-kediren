import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pkk_digital_kediren/models/pokja_module.dart';
import 'package:pkk_digital_kediren/models/update_info.dart';
import 'package:pkk_digital_kediren/models/village_profile.dart';
import 'package:pkk_digital_kediren/screens/pkk_intro_screen.dart';
import 'package:pkk_digital_kediren/services/print_export_service.dart';
import 'package:pkk_digital_kediren/services/storage_service.dart';
import 'package:pkk_digital_kediren/widgets/healthcare_widgets.dart';
import 'package:pkk_digital_kediren/widgets/qr_scanner_screen.dart';

void main() {
  group('AppUpdateInfo version comparison', () {
    const dummyAsset = ApkAssetInfo(
      abi: 'arm64-v8a',
      downloadUrl: 'https://example.com/app.apk',
      fileName: 'app.apk',
    );

    test('detects newer semver release', () {
      const update = AppUpdateInfo(
        version: '1.1.0',
        buildNumber: 2,
        forceUpdate: false,
        releaseNotes: 'Fix bug',
        asset: dummyAsset,
      );
      expect(
        update.isNewerThan(currentVersion: '1.0.0', currentBuildNumber: 2001),
        isTrue,
      );
    });

    test('handles split-ABI versionCode offset when version is identical', () {
      const sameRelease = AppUpdateInfo(
        version: '1.0.0',
        buildNumber: 1,
        forceUpdate: false,
        releaseNotes: 'Same',
        asset: dummyAsset,
      );
      // arm64-v8a installed APK has versionCode = 2001 for base buildNumber 1
      expect(
        sameRelease.isNewerThan(currentVersion: '1.0.0', currentBuildNumber: 2001),
        isFalse,
      );

      const newerBuild = AppUpdateInfo(
        version: '1.0.0',
        buildNumber: 2,
        forceUpdate: false,
        releaseNotes: 'Hotfix',
        asset: dummyAsset,
      );
      expect(
        newerBuild.isNewerThan(currentVersion: '1.0.0', currentBuildNumber: 2001),
        isTrue,
      );
    });
  });

  group('GreetingHelper', () {
    test('returns accurate Indonesian greeting by hour', () {
      expect(GreetingHelper.greetingForHour(7), 'Selamat Pagi');
      expect(GreetingHelper.greetingForHour(13), 'Selamat Siang');
      expect(GreetingHelper.greetingForHour(16), 'Selamat Sore');
      expect(GreetingHelper.greetingForHour(21), 'Selamat Malam');
      expect(GreetingHelper.greetingForHour(2), 'Selamat Malam');
    });
  });

  group('StorageService GPS tag extraction', () {
    test('extracts coordinates from Keterangan field', () {
      final coords = StorageService.extractGpsFromRecord({
        'Nama': 'Posyandu Melati',
        'Keterangan': 'Kunjungan rutin [GPS: -7.716500, 111.404500]',
      });
      expect(coords, isNotNull);
      expect(coords!.$1, closeTo(-7.7165, 0.0001));
      expect(coords.$2, closeTo(111.4045, 0.0001));
    });
  });

  group('QrScanResult parser', () {
    test('parses structured PKK QR JSON payload', () {
      final parsed = QrScanResult.parse(
        '{"app":"pkk-digital-kediren","book":"posyandu_ilp","id":"REC-09","label":"Posyandu I"}',
      );
      expect(parsed.bookKey, 'posyandu_ilp');
      expect(parsed.recordId, 'REC-09');
      expect(parsed.label, 'Posyandu I');
    });
  });

  group('PrintExportService web-parity layout', () {
    test('renders Buku Program Kerja with 12 month checkmarks and signatures', () {
      const book = PokjaModule(
        key: 'program',
        title: 'Buku Program Kerja',
        fields: [
          'No',
          'Program Pokok PKK',
          'Program Pokja IV',
          'Kegiatan',
          'Sasaran',
          'Lokasi',
          'Waktu Pelaksanaan',
          'Mitra',
          'Indikator Keberhasilan',
          'Keterangan',
        ],
      );
      final html = PrintExportService.buildPrintSection(
        book: book,
        rows: [
          {
            'No': '99',
            'Program Pokok PKK': 'Kesehatan',
            'Program Pokja IV': 'Posyandu',
            'Kegiatan': 'Penimbangan Balita',
            'Sasaran': 'Balita',
            'Lokasi': 'Balai Desa',
            'Waktu Pelaksanaan': 'Januari, Maret',
            'Mitra': 'Bidan Desa',
            'Indikator Keberhasilan': '100% hadir',
            'Keterangan': 'Aktif',
          },
        ],
        village: const VillageProfile(),
        includeSignature: true,
      );

      expect(html, contains('BUKU PROGRAM KERJA'));
      expect(html, contains('TIM PENGGERAK PKK DESA KEDIREN KECAMATAN LEMBEYAN'));
      expect(html, contains('Ny. SUNARSIH WAKINO'));
      expect(html, contains('PRAMUNGATUN'));
      expect(html, contains('✓'));
      // Automatic sequential renumbering from 1 instead of 99
      expect(html, contains('<tr><td>1</td>'));
    });
  });

  testWidgets('PkkIntroScreen renders National PKK theme and skip button works',
      (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: PkkIntroScreen(onFinished: () => finished = true),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('PKK DIGITAL KEDIREN'), findsOneWidget);
    expect(find.text('10 PROGRAM POKOK PKK'), findsOneWidget);
    await tester.tap(find.text('Lewati'));
    await tester.pump();
    expect(finished, isTrue);
  });
}
