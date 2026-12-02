import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../models/update_info.dart';
import '../services/update_service.dart';
import '../theme/healthcare_theme.dart';
import 'healthcare_widgets.dart';

Future<void> showAppUpdateDialog({
  required BuildContext context,
  required UpdateService updateService,
  required InstalledAppMeta installed,
  required AppUpdateInfo updateInfo,
  VoidCallback? onInstallStarted,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !updateInfo.forceUpdate,
    builder: (ctx) => _AppUpdateDialog(
      updateService: updateService,
      installed: installed,
      updateInfo: updateInfo,
      onInstallStarted: onInstallStarted,
    ),
  );
}

enum _UpdatePhase { prompt, downloading, verifying, awaitingPermission, ready, error }

class _AppUpdateDialog extends StatefulWidget {
  final UpdateService updateService;
  final InstalledAppMeta installed;
  final AppUpdateInfo updateInfo;
  final VoidCallback? onInstallStarted;

  const _AppUpdateDialog({
    required this.updateService,
    required this.installed,
    required this.updateInfo,
    this.onInstallStarted,
  });

  @override
  State<_AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<_AppUpdateDialog> {
  _UpdatePhase _phase = _UpdatePhase.prompt;
  DownloadProgressEvent? _progress;
  String _statusMessage = '';
  String? _errorMessage;
  CancelToken? _cancelToken;
  File? _downloadedFile;

  @override
  void dispose() {
    _cancelToken?.cancel('Dialog ditutup');
    super.dispose();
  }

  Future<void> _startDownload() async {
    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    setState(() {
      _phase = _UpdatePhase.downloading;
      _errorMessage = null;
      _progress = null;
      _statusMessage = 'Menghubungkan ke server rilis...';
    });

    try {
      final file = await widget.updateService.downloadAndVerifyApk(
        update: widget.updateInfo,
        cancelToken: _cancelToken,
        onProgress: (event) {
          if (!mounted) return;
          setState(() {
            _progress = event;
          });
        },
        onStatusChange: (msg) {
          if (!mounted) return;
          setState(() {
            _statusMessage = msg;
            if (msg.contains('SHA-256')) {
              _phase = _UpdatePhase.verifying;
            }
          });
        },
      );

      _downloadedFile = file;
      if (!mounted) return;
      await _proceedInstall();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        if (!mounted) return;
        setState(() {
          _phase = _UpdatePhase.prompt;
          _progress = null;
          _statusMessage = '';
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _phase = _UpdatePhase.error;
        _errorMessage =
            'Unduhan gagal (${e.message ?? 'koneksi terputus'}). Silakan coba lagi.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _UpdatePhase.error;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _proceedInstall() async {
    final file = _downloadedFile;
    if (file == null || !await file.exists()) {
      setState(() {
        _phase = _UpdatePhase.error;
        _errorMessage = 'File APK tidak ditemukan. Silakan unduh ulang.';
      });
      return;
    }

    try {
      final canInstall =
          await widget.updateService.installer.canRequestPackageInstalls();
      if (!canInstall) {
        if (!mounted) return;
        setState(() {
          _phase = _UpdatePhase.awaitingPermission;
          _statusMessage =
              'Android memerlukan izin "Izinkan pemasangan dari sumber ini" agar pembaruan dapat dipasang.';
        });
        return;
      }

      setState(() {
        _phase = _UpdatePhase.ready;
        _statusMessage = 'Membuka pemasang aplikasi Android...';
      });
      widget.onInstallStarted?.call();
      await widget.updateService.installer.installApk(file.path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _UpdatePhase.error;
        _errorMessage =
            'Gagal membuka pemasang APK: ${e.toString().replaceFirst('Exception: ', '')}';
      });
    }
  }

  Future<void> _openInstallSettings() async {
    await widget.updateService.installer.openInstallPermissionSettings();
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.updateInfo;
    final canDismiss = !info.forceUpdate &&
        _phase != _UpdatePhase.downloading &&
        _phase != _UpdatePhase.verifying;

    return PopScope(
      canPop: canDismiss,
      child: Dialog(
        backgroundColor: HealthcareColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: HealthcareColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.system_update_rounded,
                        color: HealthcareColors.primaryDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pembaruan Tersedia',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: HealthcareColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'v${widget.installed.version}  →  v${info.version} · ${info.asset.abi}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: HealthcareColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    HealthcarePillBadge(text: info.asset.formattedSize),
                  ],
                ),
                const SizedBox(height: 14),
                if (info.forceUpdate) ...[
                  const SafetyBanner(
                    title: 'Pembaruan Wajib',
                    subtitle:
                        'Versi ini membawa perbaikan penting dan perlu dipasang sebelum melanjutkan.',
                    tone: BannerTone.alert,
                  ),
                  const SizedBox(height: 14),
                ],
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: HealthcareColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: HealthcareColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Catatan Pembaruan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: HealthcareColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        info.releaseNotes.isEmpty
                            ? 'Peningkatan stabilitas, performa, dan fitur PKK Digital.'
                            : info.releaseNotes,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: HealthcareColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_phase == _UpdatePhase.downloading ||
                    _phase == _UpdatePhase.verifying)
                  _buildProgressSection(),
                if (_phase == _UpdatePhase.awaitingPermission)
                  _buildPermissionGuideSection(),
                if (_phase == _UpdatePhase.ready)
                  SafetyBanner(
                    title: 'APK Terverifikasi & Siap Dipasang',
                    subtitle: _statusMessage,
                    tone: BannerTone.success,
                  ),
                if (_phase == _UpdatePhase.error)
                  SafetyBanner(
                    title: 'Gagal Memperbarui',
                    subtitle: _errorMessage ?? 'Terjadi kesalahan saat mengunduh.',
                    tone: BannerTone.alert,
                  ),
                const SizedBox(height: 18),
                _buildActions(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressSection() {
    final p = _progress;
    final fraction = _phase == _UpdatePhase.verifying ? null : p?.fraction;
    final percentText = _phase == _UpdatePhase.verifying
        ? 'Verifikasi...'
        : (fraction != null ? '${p!.percent}%' : 'Mengunduh...');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HealthcareColors.primaryTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HealthcareColors.primarySoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _statusMessage,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: HealthcareColors.primaryDark,
                  ),
                ),
              ),
              Text(
                percentText,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: HealthcareColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 10,
              backgroundColor: Colors.white,
              valueColor: const AlwaysStoppedAnimation<Color>(
                HealthcareColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                p?.sizeProgressText ?? 'Menyiapkan unduhan...',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: HealthcareColors.textSecondary,
                ),
              ),
              if (p != null && p.speedText.isNotEmpty)
                Text(
                  p.speedText,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: HealthcareColors.primaryDark,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionGuideSection() {
    return const SafetyBanner(
      title: 'Izin Pasang Aplikasi Diperlukan',
      subtitle:
          'Ketuk "Buka Pengaturan Izin", aktifkan "Izinkan dari sumber ini", lalu kembali dan ketuk "Pasang APK Sekarang".',
      tone: BannerTone.warning,
      icon: Icons.security_update_good_rounded,
    );
  }

  Widget _buildActions(BuildContext context) {
    final force = widget.updateInfo.forceUpdate;

    switch (_phase) {
      case _UpdatePhase.prompt:
        return Row(
          children: [
            if (!force) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Nanti'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _startDownload,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Perbarui Sekarang'),
              ),
            ),
          ],
        );

      case _UpdatePhase.downloading:
        return Row(
          children: [
            if (!force)
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _cancelToken?.cancel('Dibatalkan pengguna'),
                  child: const Text('Batal Unduh'),
                ),
              )
            else
              const Expanded(
                child: Center(
                  child: Text(
                    'Jangan tutup aplikasi selama proses unduhan berlangsung...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: HealthcareColors.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        );

      case _UpdatePhase.verifying:
        return const Center(
          child: Text(
            'Memeriksa keamanan file APK...',
            style: TextStyle(fontSize: 12.5, color: HealthcareColors.textSecondary),
          ),
        );

      case _UpdatePhase.awaitingPermission:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _openInstallSettings,
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: const Text('Buka Pengaturan Izin'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _proceedInstall,
              icon: const Icon(Icons.install_mobile_rounded, size: 18),
              label: const Text('Saya Sudah Izinkan · Pasang APK'),
            ),
          ],
        );

      case _UpdatePhase.ready:
        return Row(
          children: [
            if (!force) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: FilledButton.icon(
                onPressed: _proceedInstall,
                icon: const Icon(Icons.install_mobile_rounded, size: 18),
                label: const Text('Buka Installer'),
              ),
            ),
          ],
        );

      case _UpdatePhase.error:
        return Row(
          children: [
            if (!force) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _startDownload,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
              ),
            ),
          ],
        );
    }
  }
}
