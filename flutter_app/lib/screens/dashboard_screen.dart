import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/pokja_module.dart';
import '../state/app_controller.dart';
import '../theme/healthcare_theme.dart';
import '../widgets/healthcare_widgets.dart';
import '../widgets/update_dialog.dart';

class DashboardScreen extends StatelessWidget {
  final AppController controller;
  final void Function(PokjaModule module) onOpenModule;
  final VoidCallback onOpenBooksTab;
  final VoidCallback onOpenSurveyMap;
  final VoidCallback onOpenQrScanner;
  final VoidCallback onExportAllPdf;

  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenModule,
    required this.onOpenBooksTab,
    required this.onOpenSurveyMap,
    required this.onOpenQrScanner,
    required this.onExportAllPdf,
  });

  @override
  Widget build(BuildContext context) {
    final user = controller.user;
    final dash = controller.dashboard;
    final mods = controller.modules;
    final update = controller.updateCheck;
    final todayLabel = DateFormat('EEEE, d MMM yyyy', 'id_ID').format(DateTime.now());

    final bookStats = mods
        .map(
          (m) => (
            module: m,
            count: dash?.summaryCounts[m.key] ?? 0,
          ),
        )
        .toList();
    final maxBookCount = bookStats.fold<int>(
      1,
      (prev, e) => e.count > prev ? e.count : prev,
    );

    return RefreshIndicator(
      color: HealthcareColors.primary,
      onRefresh: () async {
        await controller.refreshDashboard();
        await controller.checkForUpdates(silent: true);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Header bergaya Healthcare Clinical Brief + ucapan otomatis pagi/siang/sore/malam
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: HealthcareColors.primary,
                child: Text(
                  user?.initials ?? 'PK',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          GreetingHelper.currentIcon(),
                          size: 14,
                          color: HealthcareColors.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${GreetingHelper.currentGreeting()},',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: HealthcareColors.primary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      user?.namaLengkap ?? 'Kader PKK',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: HealthcareColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '${user?.role ?? 'KADER'} · ${controller.villageProfile.namaDesa} · $todayLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: HealthcareColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Pindai QR Data',
                style: IconButton.styleFrom(
                  backgroundColor: HealthcareColors.primarySoft,
                  foregroundColor: HealthcareColors.primaryDark,
                ),
                onPressed: onOpenQrScanner,
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Quick CTA Pill bergaya Healthcare ("Prep me for my 10:30 visit")
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onOpenBooksTab,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.menu_book_rounded, size: 17),
                  label: Text('Buka ${mods.length} Buku Pokja IV'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onOpenSurveyMap,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: const Icon(Icons.map_outlined, size: 17),
                label: const Text('Peta'),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // SafetyBanner untuk Update Tersedia / Error / Status GPS
          if (update?.hasUpdate == true) ...[
            SafetyBanner(
              title: 'Pembaruan Aplikasi v${update!.availableUpdate!.version}',
              subtitle:
                  'Versi baru tersedia (${update.availableUpdate!.asset.formattedSize}). Ketuk untuk update sekarang.',
              tone: update.availableUpdate!.forceUpdate
                  ? BannerTone.alert
                  : BannerTone.info,
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: HealthcareColors.infoFg,
              ),
              onTap: () => showAppUpdateDialog(
                context: context,
                updateService: controller.updater,
                installed: update.installed,
                updateInfo: update.availableUpdate!,
              ),
            ),
            const SizedBox(height: 12),
          ] else if (controller.dashboardError != null) ...[
            SafetyBanner(
              title: 'Sinkronisasi Tertunda',
              subtitle: controller.dashboardError!,
              tone: BannerTone.alert,
              onTap: controller.refreshDashboard,
            ),
            const SizedBox(height: 12),
          ] else ...[
            SafetyBanner(
              title: controller.gpsStatus?.isReady == true
                  ? 'GPS & Administrasi Siap Operasional'
                  : 'Aktifkan GPS untuk Survei Lapangan',
              subtitle: controller.gpsStatus?.isReady == true
                  ? '${controller.surveyPins.length} titik survei tercatat di peta ${controller.villageProfile.namaDesa}.'
                  : 'Buka Survei Maps atau Pengaturan untuk mengaktifkan penandaan koordinat otomatis.',
              tone: controller.gpsStatus?.isReady == true
                  ? BannerTone.success
                  : BannerTone.warning,
              icon: controller.gpsStatus?.isReady == true
                  ? Icons.gps_fixed_rounded
                  : Icons.location_off_outlined,
              onTap: onOpenSurveyMap,
            ),
            const SizedBox(height: 12),
          ],

          const HealthcareSectionHeader(
            title: 'Ringkasan Pokja IV Hari Ini',
          ),
          const SizedBox(height: 10),

          // MeasurementRowCard (persis seperti Blood pressure / Heart rate / SpO2 pada gambar referensi!)
          MeasurementRowCard(
            metrics: [
              MetricCellData(
                label: 'Total Data',
                value: '${dash?.totalRecords ?? 0}',
                unit: 'catatan',
              ),
              MetricCellData(
                label: 'Buku Terisi',
                value: '${dash?.filledBooksCount ?? 0}/${mods.length}',
                unit: 'buku aktif',
              ),
              MetricCellData(
                label: '30 Hari',
                value: '${dash?.activity30Days ?? 0}',
                unit: 'aktivitas',
              ),
            ],
          ),
          const SizedBox(height: 14),

          // TrendChart bergaya Healthcare (smooth curved area line chart + pill badge "6 bulan")
          _buildTrendChartCard(context, dash?.monthly ?? const []),
          const SizedBox(height: 14),

          // Kartu ringkasan 17 buku dengan progress bar modern
          _buildBooksSummaryCard(context, bookStats, maxBookCount, dash?.totalRecords ?? 0),
          const SizedBox(height: 14),

          // Kartu Aktivitas Terbaru (persis gaya "Since last visit" pada gambar referensi)
          _buildRecentActivityCard(context),
          const SizedBox(height: 14),

          // Tombol aksi cepat PDF Gabungan & Admin Backup
          HealthcareCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Aksi Cepat Administrasi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: HealthcareColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Cetak arsip gabungan 17 buku F4 Folio persis format web atau buat backup cloud.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: HealthcareColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: onExportAllPdf,
                  style: FilledButton.styleFrom(
                    backgroundColor: HealthcareColors.primarySoft,
                    foregroundColor: HealthcareColors.primaryDark,
                  ),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 19),
                  label: const Text('Cetak / PDF Gabungan (17 Buku)'),
                ),
                if (user?.isAdmin == true) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _handleQuickBackup(context),
                    icon: const Icon(Icons.cloud_upload_outlined, size: 19),
                    label: const Text('Backup Google Drive Sekarang (Admin)'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendChartCard(
    BuildContext context,
    List<dynamic> monthly,
  ) {
    final points = controller.dashboard?.monthly ?? const [];
    final maxY = points.fold<double>(
      4,
      (prev, e) => e.count.toDouble() > prev ? e.count.toDouble() : prev,
    );
    final latestValue = points.isNotEmpty ? points.last.count : 0;

    return HealthcareCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tren Aktivitas Pokja IV',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: HealthcareColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Perubahan & penambahan data bulanan',
                      style: TextStyle(
                        fontSize: 12,
                        color: HealthcareColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              HealthcarePillBadge(
                text: '${points.isEmpty ? 6 : points.length} bulan',
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 165,
            child: points.isEmpty
                ? Center(
                    child: Text(
                      controller.loadingDashboard
                          ? 'Memuat grafik aktivitas...'
                          : 'Belum ada data tren bulanan.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: HealthcareColors.textMuted,
                      ),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: maxY * 1.25,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: (maxY / 3).clamp(1, double.infinity),
                        getDrawingHorizontalLine: (_) => const FlLine(
                          color: HealthcareColors.border,
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (val, _) => Text(
                              val.toInt().toString(),
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: HealthcareColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 26,
                            interval: 1,
                            getTitlesWidget: (val, _) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= points.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  points[idx].label,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: HealthcareColors.textSecondary,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => HealthcareColors.primaryDark,
                          getTooltipItems: (spots) => spots
                              .map(
                                (s) => LineTooltipItem(
                                  '${points[s.x.toInt()].label}: ${s.y.toInt()} data',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          isCurved: true,
                          curveSmoothness: 0.3,
                          color: HealthcareColors.primary,
                          barWidth: 2.8,
                          isStrokeCapRound: true,
                          spots: List.generate(
                            points.length,
                            (i) => FlSpot(i.toDouble(), points[i].count.toDouble()),
                          ),
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, _, _, idx) => FlDotCirclePainter(
                              radius: idx == points.length - 1 ? 5 : 3,
                              color: idx == points.length - 1
                                  ? HealthcareColors.primary
                                  : Colors.white,
                              strokeWidth: 2,
                              strokeColor: HealthcareColors.primary,
                            ),
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                HealthcareColors.primary.withValues(alpha: 0.24),
                                HealthcareColors.primary.withValues(alpha: 0.01),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Bulan terakhir tercatat',
                style: TextStyle(
                  fontSize: 12,
                  color: HealthcareColors.textSecondary,
                ),
              ),
              Text(
                '$latestValue aktivitas',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: HealthcareColors.primaryDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBooksSummaryCard(
    BuildContext context,
    List<({PokjaModule module, int count})> bookStats,
    int maxBookCount,
    int totalRecords,
  ) {
    final topBooks = List.of(bookStats)
      ..sort((a, b) => b.count.compareTo(a.count));
    final visible = topBooks.take(6).toList();

    return HealthcareCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Distribusi Buku Administrasi',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: HealthcareColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Ketuk buku untuk langsung mengelola data',
                      style: TextStyle(
                        fontSize: 12,
                        color: HealthcareColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              HealthcarePillBadge(text: '$totalRecords data'),
            ],
          ),
          const SizedBox(height: 14),
          if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Daftar buku sedang dimuat...',
                  style: TextStyle(color: HealthcareColors.textMuted),
                ),
              ),
            )
          else
            for (final item in visible) ...[
              InkWell(
                onTap: () => onOpenModule(item.module),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            item.module.icon,
                            size: 16,
                            color: HealthcareColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.module.shortTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: HealthcareColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${item.count}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: HealthcareColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: item.count == 0
                              ? 0.02
                              : (item.count / maxBookCount).clamp(0.05, 1.0),
                          minHeight: 7,
                          backgroundColor: HealthcareColors.surfaceSubtle,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            HealthcareColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonal(
              onPressed: onOpenBooksTab,
              style: FilledButton.styleFrom(
                backgroundColor: HealthcareColors.primaryTint,
                foregroundColor: HealthcareColors.primaryDark,
                minimumSize: const Size(0, 42),
              ),
              child: Text('Lihat Semua ${bookStats.length} Buku Pokja IV'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivityCard(BuildContext context) {
    final activities = controller.dashboard?.activities ?? const [];
    return HealthcareCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Aktivitas Terakhir',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: HealthcareColors.textPrimary,
                  ),
                ),
              ),
              HealthcarePillBadge(
                text: '${activities.length} catatan',
                backgroundColor: HealthcareColors.surfaceSubtle,
                textColor: HealthcareColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (activities.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'Belum ada riwayat aktivitas terbaru.',
                  style: TextStyle(
                    fontSize: 13,
                    color: HealthcareColors.textMuted,
                  ),
                ),
              ),
            )
          else
            for (var i = 0; i < activities.take(5).length; i++) ...[
              if (i > 0) const Divider(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activities[i].actionLabel,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: HealthcareColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${activities[i].details} · ${activities[i].user}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: HealthcareColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  HealthcarePillBadge(
                    text: activities[i].time,
                    backgroundColor: HealthcareColors.surfaceSubtle,
                    textColor: HealthcareColors.textSecondary,
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }

  Future<void> _handleQuickBackup(BuildContext context) async {
    try {
      final res = await controller.triggerCloudBackup();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (res['message'] ?? 'Backup Google Drive berhasil dibuat.').toString(),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup gagal: $e')),
        );
      }
    }
  }
}
