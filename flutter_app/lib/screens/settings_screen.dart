import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../models/village_profile.dart';
import '../state/app_controller.dart';
import '../theme/healthcare_theme.dart';
import '../widgets/healthcare_widgets.dart';
import '../widgets/update_dialog.dart';

class SettingsScreen extends StatefulWidget {
  final AppController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busyBackup = false;
  bool _busyPrintTest = false;

  Future<void> _checkUpdateManual() async {
    final res = await widget.controller.checkForUpdates(silent: false);
    if (!mounted) return;
    if (res.hasUpdate) {
      await showAppUpdateDialog(
        context: context,
        updateService: widget.controller.updater,
        installed: res.installed,
        updateInfo: res.availableUpdate!,
        onInstallStarted: () {
          widget.controller.addLog(
            title: 'Pemasangan APK Update',
            detail: 'Memasang versi v${res.availableUpdate!.version}',
            category: 'Update',
          );
        },
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.errorMessage ??
                'Aplikasi sudah versi terbaru (${res.installed.displayVersion}).',
          ),
        ),
      );
    }
  }

  Future<void> _openVillageProfileEditor() async {
    final current = widget.controller.villageProfile;
    final desaCtrl = TextEditingController(text: current.namaDesa);
    final kecCtrl = TextEditingController(text: current.kecamatan);
    final kabCtrl = TextEditingController(text: current.kabupaten);
    final provCtrl = TextEditingController(text: current.provinsi);
    final ketuaPkkCtrl = TextEditingController(text: current.ketuaTpPkk);
    final ketuaPokjaCtrl = TextEditingController(text: current.ketuaPokjaIv);
    final alamatCtrl = TextEditingController(text: current.alamatKantor);
    final tahunCtrl = TextEditingController(text: current.tahunAnggaran);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HealthcareColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Profil Desa & Penandatangan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: HealthcareColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Data ini otomatis tampil di kop surat & blok tanda tangan cetak/PDF.',
                style: TextStyle(
                  fontSize: 12,
                  color: HealthcareColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: desaCtrl,
                decoration: const InputDecoration(labelText: 'Nama Desa'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: kecCtrl,
                decoration: const InputDecoration(labelText: 'Kecamatan'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: kabCtrl,
                      decoration: const InputDecoration(labelText: 'Kabupaten'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: provCtrl,
                      decoration: const InputDecoration(labelText: 'Provinsi'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ketuaPkkCtrl,
                decoration:
                    const InputDecoration(labelText: 'Ketua TP PKK Desa'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ketuaPokjaCtrl,
                decoration: const InputDecoration(labelText: 'Ketua POKJA IV'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tahunCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tahun Anggaran (opsional)',
                  hintText: 'Kosongkan untuk garis cetak manual',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: alamatCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Alamat Kantor'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  await widget.controller.updateVillageProfile(
                    VillageProfile(
                      namaDesa: desaCtrl.text.trim().isEmpty
                          ? 'Desa Kediren'
                          : desaCtrl.text.trim(),
                      kecamatan: kecCtrl.text.trim().isEmpty
                          ? 'Kecamatan Lembeyan'
                          : kecCtrl.text.trim(),
                      kabupaten: kabCtrl.text.trim(),
                      provinsi: provCtrl.text.trim(),
                      ketuaTpPkk: ketuaPkkCtrl.text.trim(),
                      ketuaPokjaIv: ketuaPokjaCtrl.text.trim(),
                      alamatKantor: alamatCtrl.text.trim(),
                      tahunAnggaran: tahunCtrl.text.trim(),
                    ),
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Simpan Profil Desa'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openAccessManagementSheet() async {
    final user = widget.controller.user;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: HealthcareColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Manajemen Akses & Keamanan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              HealthcareCard(
                color: HealthcareColors.surfaceSubtle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.namaLengkap ?? 'Pengguna',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    HealthcarePillBadge(
                      text: 'Peran Aktif: ${user?.role ?? 'KADER'}',
                      icon: Icons.verified_user_outlined,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '• Akses 17 Buku Pokja IV (CRUD, QR, GPS, PDF): Aktif\n'
                      '• Penyimpanan token terenkripsi (Android Keystore): Aktif\n'
                      '• Backup Google Drive & Jadwal Harian: Khusus peran ADMIN\n'
                      '• Validasi otorisasi & peran dikelola langsung oleh Google Apps Script.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: HealthcareColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: HealthcareColors.alertFg,
                ),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await widget.controller.logout();
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Keluar dari Akun'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPrinterSheet() async {
    var cfg = widget.controller.printerConfig;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: HealthcareColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Integrasi Printer & Format Cetak',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Terhubung ke Android Print Service (Wi-Fi, Mopria, Bluetooth Print, & Simpan PDF).',
                  style: TextStyle(
                    fontSize: 12,
                    color: HealthcareColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Ukuran Kertas Landscape',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('F4 Folio (330×215mm)'),
                      selected: cfg.paperSize == 'F4',
                      onSelected: (_) =>
                          setModalState(() => cfg = cfg.copyWith(paperSize: 'F4')),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('A4 (297×210mm)'),
                      selected: cfg.paperSize == 'A4',
                      onSelected: (_) =>
                          setModalState(() => cfg = cfg.copyWith(paperSize: 'A4')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Gaya Format Default',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Format Asli PKK'),
                      selected: cfg.defaultMode == 'asli',
                      onSelected: (_) => setModalState(
                        () => cfg = cfg.copyWith(defaultMode: 'asli'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Format Modern'),
                      selected: cfg.defaultMode == 'modern',
                      onSelected: (_) => setModalState(
                        () => cfg = cfg.copyWith(defaultMode: 'modern'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  value: cfg.includeSignature,
                  onChanged: (v) => setModalState(
                    () => cfg = cfg.copyWith(includeSignature: v),
                  ),
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: HealthcareColors.primary,
                  title: const Text(
                    'Sertakan blok tanda tangan Ketua TP PKK & Pokja IV',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busyPrintTest
                            ? null
                            : () async {
                                setState(() => _busyPrintTest = true);
                                try {
                                  await widget.controller.printer.printTestPage(
                                    village: widget.controller.villageProfile,
                                    printerConfig: cfg,
                                  );
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Uji cetak gagal: $e')),
                                    );
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(() => _busyPrintTest = false);
                                  }
                                }
                              },
                        icon: const Icon(Icons.print_outlined, size: 18),
                        label: const Text('Uji Cetak'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          await widget.controller.updatePrinterConfig(cfg);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        child: const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openActivityLogsPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ActivityLogPage(controller: widget.controller),
      ),
    );
  }

  Future<void> _openAboutAppSheet() async {
    final installed = widget.controller.updateCheck?.installed;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HealthcareColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: HealthcareColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: HealthcareColors.border),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.asset('assets/images/app_icon.png'),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'PKK Digital – Desa Kediren',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: HealthcareColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                HealthcarePillBadge(
                  text: installed?.displayVersion ?? 'v1.0.0 (Build 1)',
                ),
                const SizedBox(height: 16),
                const Text(
                  'PKK Digital Desa Kediren adalah platform administrasi dan pendataan kesehatan keluarga terpadu untuk Tim Penggerak PKK Pokja IV Desa Kediren, Kecamatan Lembeyan, Kabupaten Magetan.\n\n'
                  'Dirancang dengan antarmuka modern bergaya healthcare, aplikasi ini membantu kader PKK mengelola 17 buku administrasi resmi secara cepat dan akurat—dilengkapi pencatatan koordinat GPS aktif di lapangan, pemetaan Survei Maps interaktif, integrasi QR Code pada setiap kartu data, cetak dan ekspor PDF format F4 Folio yang selaras dengan aplikasi web, backup cloud Google Drive, serta pembaruan aplikasi (APK) otomatis dengan indikator progres unduhan.',
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.55,
                    color: HealthcareColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                HealthcareCard(
                  color: HealthcareColors.primaryTint,
                  borderColor: HealthcareColors.primarySoft,
                  child: const Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: HealthcareColors.primary,
                        foregroundColor: Colors.white,
                        child: Icon(Icons.code_rounded, size: 20),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Developer: Supriyanto',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: HealthcareColors.primaryDark,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Abadi Jaya · Desa Kediren, Kec. Lembeyan\nPengembangan Sistem Digital Desa & PKK',
                              style: TextStyle(
                                fontSize: 12,
                                color: HealthcareColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await launchUrl(
                            Uri.parse(AppConfig.githubRepoUrl),
                            mode: LaunchMode.externalApplication,
                          );
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 17),
                        label: const Text('GitHub Rilis'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Tutup'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final user = c.user;
    final installed = c.updateCheck?.installed;
    final hasUpdate = c.updateCheck?.hasUpdate == true;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        const Text(
          'Pengaturan & Sistem',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: HealthcareColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Profil desa, manajemen akses, printer, GPS, backup, log, dan pembaruan APK',
          style: TextStyle(fontSize: 12.5, color: HealthcareColors.textSecondary),
        ),
        const SizedBox(height: 14),

        // Kartu Akun & Status Update
        HealthcareCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: HealthcareColors.primary,
                child: Text(
                  user?.initials ?? 'PK',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.namaLengkap ?? 'Pengguna PKK',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${user?.role ?? 'KADER'} · ${c.villageProfile.namaDesa}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: HealthcareColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              HealthcarePillBadge(
                text: installed?.version != null ? 'v${installed!.version}' : 'v1.0.0',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Bagian 1: Pembaruan Aplikasi Otomatis
        const HealthcareSectionHeader(title: 'Pembaruan Aplikasi (Auto-Update APK)'),
        const SizedBox(height: 8),
        HealthcareCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: hasUpdate
                    ? HealthcareColors.infoBg
                    : HealthcareColors.primaryTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.system_update_rounded,
                color: hasUpdate
                    ? HealthcareColors.infoFg
                    : HealthcareColors.primary,
              ),
            ),
            title: Text(
              hasUpdate
                  ? 'Update v${c.updateCheck!.availableUpdate!.version} Tersedia!'
                  : 'Cek Pembaruan Aplikasi',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            subtitle: Text(
              installed != null
                  ? '${installed.displayVersion} · ABI ${installed.primaryAbi}'
                  : 'Cek rilis terbaru dari GitHub Releases',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: c.checkingUpdate
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right_rounded),
            onTap: c.checkingUpdate ? null : _checkUpdateManual,
          ),
        ),
        const SizedBox(height: 16),

        // Bagian 2: Kelembagaan & Akses
        const HealthcareSectionHeader(title: 'Desa & Manajemen Akses'),
        const SizedBox(height: 8),
        HealthcareCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _settingsTile(
                icon: Icons.location_city_outlined,
                title: 'Profil Desa & Penandatangan',
                subtitle:
                    '${c.villageProfile.namaDesa}, ${c.villageProfile.kecamatan} · ${c.villageProfile.ketuaPokjaIv}',
                onTap: _openVillageProfileEditor,
              ),
              const Divider(height: 1, indent: 64),
              _settingsTile(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Manajemen Akses & Keamanan',
                subtitle: 'Peran aktif: ${user?.role ?? 'KADER'} · Token terenkripsi',
                onTap: _openAccessManagementSheet,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Bagian 3: Perangkat (Printer & GPS)
        const HealthcareSectionHeader(title: 'Integrasi Printer & Lokasi GPS'),
        const SizedBox(height: 8),
        HealthcareCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _settingsTile(
                icon: Icons.print_outlined,
                title: 'Integrasi Printer & Format Kertas',
                subtitle:
                    '${c.printerConfig.paperSize} Landscape · Mode ${c.printerConfig.defaultMode.toUpperCase()}',
                onTap: _openPrinterSheet,
              ),
              const Divider(height: 1, indent: 64),
              _settingsTile(
                icon: Icons.gps_fixed_rounded,
                title: 'Status Lokasi GPS',
                subtitle: c.lastGps != null
                    ? '${c.lastGps!.formattedCoords} (${c.lastGps!.formattedAccuracy})'
                    : (c.gpsStatus?.statusLabel ?? 'Ketuk untuk uji kunci GPS'),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    final snap = await c.captureGps();
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'GPS aktif: ${snap.formattedCoords} (${snap.formattedAccuracy})',
                        ),
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(e.toString().replaceFirst('Exception: ', '')),
                      ),
                    );
                  }
                },
              ),
              const Divider(height: 1, indent: 64),
              SwitchListTile.adaptive(
                value: c.autoGpsEnabled,
                onChanged: c.setAutoGps,
                activeTrackColor: HealthcareColors.primary,
                title: const Text(
                  'Ambil GPS otomatis saat tambah data',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Koordinat lapangan langsung tercatat di formulir CRUD',
                  style: TextStyle(fontSize: 11.5),
                ),
              ),
              const Divider(height: 1, indent: 16),
              SwitchListTile.adaptive(
                value: c.syncGpsTagEnabled,
                onChanged: c.setSyncGpsTag,
                activeTrackColor: HealthcareColors.primary,
                title: const Text(
                  'Sertakan tag [GPS] di kolom Keterangan',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Sinkronkan koordinat ke Google Sheets tanpa ubah kolom',
                  style: TextStyle(fontSize: 11.5),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Bagian 4: Backup & Log Aktivitas
        const HealthcareSectionHeader(title: 'Backup Data & Log Aktivitas'),
        const SizedBox(height: 8),
        HealthcareCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (user?.isAdmin == true) ...[
                _settingsTile(
                  icon: Icons.cloud_upload_outlined,
                  title: 'Backup Google Drive Sekarang',
                  subtitle: 'Buat salinan spreadsheet Pokja IV di Google Drive',
                  trailing: _busyBackup
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: _busyBackup
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          setState(() => _busyBackup = true);
                          try {
                            final r = await c.triggerCloudBackup();
                            if (!mounted) return;
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  (r['message'] ?? 'Backup berhasil dibuat.')
                                      .toString(),
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            messenger.showSnackBar(
                              SnackBar(content: Text('Backup gagal: $e')),
                            );
                          } finally {
                            if (mounted) setState(() => _busyBackup = false);
                          }
                        },
                ),
                const Divider(height: 1, indent: 64),
                _settingsTile(
                  icon: Icons.schedule_rounded,
                  title: 'Aktifkan Backup Harian (02.00 WIB)',
                  subtitle: 'Jadwal otomatis setiap hari ke Google Drive',
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      final r = await c.triggerDailyBackupSchedule();
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            (r['message'] ?? 'Backup harian diaktifkan.')
                                .toString(),
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text('Gagal mengatur jadwal: $e')),
                      );
                    }
                  },
                ),
                const Divider(height: 1, indent: 64),
              ],
              _settingsTile(
                icon: Icons.download_for_offline_outlined,
                title: 'Ekspor Arsip JSON Lokal',
                subtitle: 'Unduh & bagikan seluruh data buku + titik survei GPS',
                onTap: _busyBackup
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        setState(() => _busyBackup = true);
                        try {
                          await c.exportLocalJsonBackup();
                        } catch (e) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(content: Text('Ekspor gagal: $e')),
                          );
                        } finally {
                          if (mounted) setState(() => _busyBackup = false);
                        }
                      },
              ),
              const Divider(height: 1, indent: 64),
              _settingsTile(
                icon: Icons.history_rounded,
                title: 'Log Aktivitas',
                subtitle:
                    '${c.dashboard?.activities.length ?? 0} riwayat server · ${c.localLogs.length} log perangkat',
                onTap: _openActivityLogsPage,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Bagian 5: Tentang Aplikasi
        const HealthcareSectionHeader(title: 'Informasi Aplikasi'),
        const SizedBox(height: 8),
        HealthcareCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _settingsTile(
                icon: Icons.info_outline_rounded,
                title: 'Tentang PKK Digital Kediren',
                subtitle: 'Developer: Supriyanto · Abadi Jaya · Desa Kediren',
                onTap: _openAboutAppSheet,
              ),
              const Divider(height: 1, indent: 64),
              _settingsTile(
                icon: Icons.logout_rounded,
                title: 'Keluar Aplikasi',
                subtitle: 'Akhiri sesi akun pada perangkat ini',
                iconColor: HealthcareColors.alertFg,
                onTap: () => c.logout(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
    Color? iconColor,
  }) {
    final color = iconColor ?? HealthcareColors.primary;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 12,
          color: HealthcareColors.textSecondary,
        ),
      ),
      trailing: trailing ??
          const Icon(
            Icons.chevron_right_rounded,
            color: HealthcareColors.textMuted,
          ),
      onTap: onTap,
    );
  }
}

class _ActivityLogPage extends StatelessWidget {
  final AppController controller;

  const _ActivityLogPage({required this.controller});

  @override
  Widget build(BuildContext context) {
    final serverLogs = controller.dashboard?.activities ?? const [];
    final localLogs = controller.localLogs;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Log Aktivitas'),
          bottom: const TabBar(
            labelColor: HealthcareColors.primaryDark,
            indicatorColor: HealthcareColors.primary,
            tabs: [
              Tab(text: 'Riwayat Server'),
              Tab(text: 'Log Perangkat'),
            ],
          ),
          actions: [
            if (localLogs.isNotEmpty)
              IconButton(
                tooltip: 'Bersihkan Log Lokal',
                onPressed: () async {
                  await controller.clearLocalLogs();
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
          ],
        ),
        body: TabBarView(
          children: [
            serverLogs.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada log aktivitas dari server.',
                      style: TextStyle(color: HealthcareColors.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: serverLogs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final a = serverLogs[i];
                      return HealthcareCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a.actionLabel,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${a.details} · ${a.user}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: HealthcareColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            HealthcarePillBadge(text: a.time),
                          ],
                        ),
                      );
                    },
                  ),
            localLogs.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada log aktivitas perangkat.',
                      style: TextStyle(color: HealthcareColors.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: localLogs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final log = localLogs[i];
                      final timeStr =
                          DateFormat('dd MMM HH:mm', 'id_ID').format(log.timestamp);
                      return HealthcareCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      HealthcarePillBadge(text: log.category),
                                      const SizedBox(width: 8),
                                      Text(
                                        timeStr,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: HealthcareColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    log.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (log.detail.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      log.detail,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: HealthcareColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
