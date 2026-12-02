import 'package:flutter/material.dart';

class PokjaModule {
  final String key;
  final String title;
  final List<String> fields;

  const PokjaModule({
    required this.key,
    required this.title,
    required this.fields,
  });

  String get shortTitle => title.replaceFirst(RegExp(r'^Buku\s+', caseSensitive: false), '');

  String get groupName {
    const programKeys = {
      'program',
      'pelaksanaan',
      'kegiatan',
      'tamu',
      'pengurus',
      'penyuluhan',
      'kader',
    };
    const kesehatanKeys = {
      'kesehatan_ibu',
      'kesehatan_bayi',
      'posyandu_ilp',
      'imunisasi',
      'pemeriksaan_gratis',
    };
    const lingkunganKeys = {
      'lingkungan',
      'perencanaan_sehat',
      'tabungan',
      'jaminan_kesehatan',
    };

    if (programKeys.contains(key)) return 'Program & Kelembagaan';
    if (kesehatanKeys.contains(key)) return 'Kesehatan Keluarga';
    if (lingkunganKeys.contains(key)) return 'Lingkungan & Perencanaan';
    if (key == 'sakura') return 'Kehadiran';
    return 'Lainnya';
  }

  IconData get icon {
    switch (key) {
      case 'program':
        return Icons.calendar_month_outlined;
      case 'pelaksanaan':
        return Icons.fact_check_outlined;
      case 'kegiatan':
        return Icons.event_note_outlined;
      case 'tamu':
        return Icons.badge_outlined;
      case 'pengurus':
        return Icons.groups_outlined;
      case 'penyuluhan':
        return Icons.campaign_outlined;
      case 'kader':
        return Icons.medical_information_outlined;
      case 'kesehatan_ibu':
        return Icons.pregnant_woman_rounded;
      case 'kesehatan_bayi':
        return Icons.child_friendly_outlined;
      case 'posyandu_ilp':
        return Icons.local_hospital_outlined;
      case 'imunisasi':
        return Icons.vaccines_outlined;
      case 'pemeriksaan_gratis':
        return Icons.monitor_heart_outlined;
      case 'lingkungan':
        return Icons.eco_outlined;
      case 'perencanaan_sehat':
        return Icons.family_restroom_outlined;
      case 'tabungan':
        return Icons.savings_outlined;
      case 'jaminan_kesehatan':
        return Icons.health_and_safety_outlined;
      case 'sakura':
        return Icons.how_to_reg_outlined;
      default:
        return Icons.menu_book_outlined;
    }
  }

  String get formContextHint {
    const notes = {
      'program':
          'Isi program pokok, program Pokja IV, kegiatan, sasaran, lokasi, mitra, indikator keberhasilan, dan pilih bulan pelaksanaan.',
      'pelaksanaan':
          'Catat pelaksanaan program secara rinci, termasuk tujuan, sasaran, pelaksana, waktu, lokasi, output, outcome, serta monitoring dan evaluasi.',
      'kegiatan':
          'Catat identitas pelaksana kegiatan, tanggal dan tempat kegiatan, uraian kegiatan, serta keterangannya.',
      'tamu':
          'Catat identitas tamu, alamat atau instansi, tanggal kunjungan, keperluan, nomor telepon, dan tanda tangan/nama penanda tangan.',
      'pengurus':
          'Isi identitas pengurus, jabatan, keterangan, dan periode kepengurusan.',
      'penyuluhan':
          'Catat kegiatan penyuluhan, waktu, sasaran, jumlah peserta, serta jumlah kader laki-laki dan perempuan yang hadir.',
      'kader':
          'Isi nama kader dan bidang kader kesehatan yang dimiliki atau diikuti.',
      'kesehatan_ibu':
          'Isi catatan kesehatan ibu sesuai kolom yang tersedia. Batasi akses dan pastikan data dicatat dengan benar.',
      'kesehatan_bayi':
          'Isi identitas ibu dan bayi, jenis kelamin, tanggal lahir, status akta, serta data meninggal bila ada.',
      'posyandu_ilp':
          'Catat jenis layanan, waktu pelaksanaan, jumlah pengunjung menurut kelompok umur/jenis kelamin, dan hasil kegiatan.',
      'imunisasi':
          'Isi wilayah RT/RW dan jumlah sasaran imunisasi pada setiap jenis vaksin menurut jenis kelamin.',
      'pemeriksaan_gratis':
          'Catat wilayah, tanggal pemeriksaan, jumlah warga yang diperiksa menurut kelompok, jumlah penderita TBC, dan keterangan.',
      'lingkungan':
          'Catat wilayah dan jumlah rumah menurut fasilitas sanitasi serta sumber air yang digunakan.',
      'perencanaan_sehat':
          'Catat wilayah, jumlah PUS/WUS, serta jumlah akseptor menurut jenis kontrasepsi.',
      'tabungan':
          'Catat nama kepala keluarga, alamat, jenis tabungan, dan keterangan.',
      'jaminan_kesehatan':
          'Catat nama kepala keluarga, alamat, kepesertaan menurut jenis asuransi, dan keterangan.',
      'sakura':
          'Pilih bulan, lalu isi jumlah peserta menurut kelompok usia dan jenis kelamin serta data ibu menyusui/hamil.',
    };
    return notes[key] ?? 'Lengkapi data sesuai kolom buku administrasi yang dipilih.';
  }

  factory PokjaModule.fromJson(Map<String, dynamic> json) {
    final rawFields = json['fields'];
    final fieldsList = rawFields is List
        ? rawFields.map((e) => e.toString()).toList()
        : <String>[];
    return PokjaModule(
      key: (json['key'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      fields: fieldsList,
    );
  }

  static const List<String> groupOrder = [
    'Program & Kelembagaan',
    'Kesehatan Keluarga',
    'Lingkungan & Perencanaan',
    'Kehadiran',
    'Lainnya',
  ];

  static const List<String> programMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
}
