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

  (Color bg, Color fg) _pastelForIndex(int index) {
    const palettes = [
      (HealthcareColors.pastelMint, HealthcareColors.primary),
      (HealthcareColors.pastelSky, Color(0xFF1E5E96)),
      (HealthcareColors.pastelPeach, Color(0xFFB36216)),
      (HealthcareColors.pastelLavender, Color(0xFF6342A8)),
      (HealthcareColors.pastelRose, Color(0xFFB53B57)),
      (HealthcareColors.pastelMint, Color(0xFF207567)),
      (HealthcareColors.pastelSky, Color(0xFF24698F)),
    ];
    return palettes[index % palettes.length];
  }

  @override
  Widget build(BuildContext context) {
    final user = controller.user;
    final dash = controller.dashboard;
    final mods = controller.modules;
    final update = controller.updateCheck;
    final todayLabel =
        DateFormat('EEEE, d MMM yyyy', 'id_ID').format(DateTime.now());
    final topPad = MediaQuery.of(context).padding.top;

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

    // 7 pintasan buku Pokja IV unggulan + 1 tombol "Semua Buku" = grid 4×2 yang rapi
    const priorityKeys = [
      'program',
      'posyandu_ilp',
      'kesehatan_ibu',
      'kesehatan_bayi',
      'imunisasi',
      'pemeriksaan_gratis',
      'lingkungan',
    ];
    final shortcutMods = <PokjaModule>[];
    for (final key in priorityKeys) {
      final hit = mods.where((m) => m.key == key);
      if (hit.isNotEmpty) shortcutMods.add(hit.first);
    }
    for (final m in mods) {
      if (shortcutMods.length >= 7) break;
      if (!shortcutMods.any((x) => x.key == m.key)) {
        shortcutMods.add(m);
      }
    }

    return RefreshIndicator(
      color: HealthcareColors.primary,
      onRefresh: () async {
        await controller.refreshDashboard();
        await controller.checkForUpdates(silent: true);
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          // 1. Curved Soft Header + Floating Card (tanpa tumpang tindih di semua ukuran layar & font)
          Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: 76,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        HealthcareColors.primary,
                        HealthcareColors.primaryDark,
                      ],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(32),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16, topPad + 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Baris profil & ucapan otomatis
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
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
                                    size: 13.5,
                                    color: const Color(0xFFB7F0DB),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${GreetingHelper.currentGreeting()},',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFB7F0DB),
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
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                '${controller.villageProfile.namaDesa} · $todayLabel',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            user?.role ?? 'KADER',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Pill Search Bar utuh & tidak pernah terpotong
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      elevation: 0,
                      child: InkWell(
                        onTap: onOpenBooksTab,
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: HealthcareColors.textMuted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Cari ${mods.length} buku Pokja IV...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: HealthcareColors.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: onOpenQrScanner,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: HealthcareColors.primarySoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.qr_code_scanner_rounded,
                                        size: 14,
                                        color: HealthcareColors.primaryDark,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Scan',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: HealthcareColors.primaryDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Floating Ringkasan + Aksi Cepat Card (mengambang rapi di tepi bawah kurva header)
                    HealthcareCard(
                      radius: 24,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _miniMetric(
                                'Total Data',
                                '${dash?.totalRecords ?? 0}',
                                HealthcareColors.primary,
                              ),
                              _verticalDivider(),
                              _miniMetric(
                                'Buku Terisi',
                                '${dash?.filledBooksCount ?? 0}/${mods.length}',
                                const Color(0xFF1E5E96),
                              ),
                              _verticalDivider(),
                              _miniMetric(
                                '30 Hari',
                                '${dash?.activity30Days ?? 0} log',
                                const Color(0xFFB36216),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              SoftQuickActionButton(
                                icon: Icons.qr_code_scanner_rounded,
                                label: 'Scan QR',
                                bgColor: HealthcareColors.pastelMint,
                                iconColor: HealthcareColors.primary,
                                onTap: onOpenQrScanner,
                              ),
                              SoftQuickActionButton(
                                icon: Icons.map_outlined,
                                label: 'Survei',
                                bgColor: HealthcareColors.pastelSky,
                                iconColor: const Color(0xFF1E5E96),
                                onTap: onOpenSurveyMap,
                              ),
                              SoftQuickActionButton(
                                icon: Icons.picture_as_pdf_outlined,
                                label: 'PDF 17',
                                bgColor: HealthcareColors.pastelPeach,
                                iconColor: const Color(0xFFB36216),
                                onTap: onExportAllPdf,
                              ),
                              SoftQuickActionButton(
                                icon: user?.isAdmin == true
                                    ? Icons.cloud_upload_outlined
                                    : Icons.grid_view_rounded,
                                label: user?.isAdmin == true ? 'Backup' : 'Buku',
                                bgColor: HealthcareColors.pastelLavender,
                                iconColor: const Color(0xFF6342A8),
                                onTap: user?.isAdmin == true
                                    ? () => _handleQuickBackup(context)
                                    : onOpenBooksTab,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Body konten dengan padding lembut
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Banner Status (Update / Error / GPS)
                if (update?.hasUpdate == true) ...[
                  SafetyBanner(
                    title:
                        'Pembaruan Aplikasi v${update!.availableUpdate!.version}',
                    subtitle:
                        'Versi baru siap dipasang (${update.availableUpdate!.asset.formattedSize}). Ketuk untuk update.',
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
                  const SizedBox(height: 16),
                ] else if (controller.dashboardError != null) ...[
                  SafetyBanner(
                    title: 'Sinkronisasi Tertunda',
                    subtitle: controller.dashboardError!,
                    tone: BannerTone.alert,
                    onTap: controller.refreshDashboard,
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  SafetyBanner(
                    title: controller.gpsStatus?.isReady == true
                        ? 'GPS Lapangan Siap Aktif'
                        : 'Aktifkan GPS untuk Survei Peta',
                    subtitle: controller.gpsStatus?.isReady == true
                        ? '${controller.surveyPins.length} titik survei tercatat di ${controller.villageProfile.namaDesa}.'
                        : 'Ketuk untuk membuka Survei Maps dan aktifkan lokasi perangkat.',
                    tone: controller.gpsStatus?.isReady == true
                        ? BannerTone.success
                        : BannerTone.warning,
                    icon: controller.gpsStatus?.isReady == true
                        ? Icons.gps_fixed_rounded
                        : Icons.location_off_outlined,
                    onTap: onOpenSurveyMap,
                  ),
                  const SizedBox(height: 18),
                ],

                // 2. Grid Layanan Cepat 4×2 bergaya super-app lembut
                HealthcareSectionHeader(
                  title: 'Layanan Cepat Pokja IV',
                  subtitle: 'Akses instan buku administrasi yang paling sering dipakai',
                  trailing: TextButton(
                    onPressed: onOpenBooksTab,
                    child: const Text('Semua'),
                  ),
                ),
                const SizedBox(height: 10),
                HealthcareCard(
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                  child: GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 4,
                    childAspectRatio: 0.8,
                    children: [
                      for (var i = 0; i < shortcutMods.length; i++)
                        SoftServiceIconTile(
                          icon: shortcutMods[i].icon,
                          label: shortcutMods[i].shortTitle,
                          bgColor: _pastelForIndex(i).$1,
                          iconColor: _pastelForIndex(i).$2,
                          badgeCount: dash?.summaryCounts[shortcutMods[i].key],
                          onTap: () => onOpenModule(shortcutMods[i]),
                        ),
                      SoftServiceIconTile(
                        icon: Icons.apps_rounded,
                        label: 'Semua\n${mods.length} Buku',
                        bgColor: HealthcareColors.surfaceSubtle,
                        iconColor: HealthcareColors.textPrimary,
                        onTap: onOpenBooksTab,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 3. Grafik Tren Aktivitas Modern
                _buildTrendChartCard(context),
                const SizedBox(height: 20),

                // 4. Sorotan Buku Teraktif (Horizontal Soft Carousel)
                HealthcareSectionHeader(
                  title: 'Sorotan Buku Teraktif',
                  subtitle: 'Geser untuk melihat sebaran data tiap buku',
                  trailing: HealthcarePillBadge(
                    text: '${dash?.totalRecords ?? 0} total',
                  ),
                ),
                const SizedBox(height: 10),
                _buildHorizontalBookHighlights(bookStats, maxBookCount),
                const SizedBox(height: 20),

                // 5. Aktivitas Terbaru
                _buildRecentActivityCard(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniMetric(String label, String value, Color accent) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: accent,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: HealthcareColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 28,
      color: HealthcareColors.border,
    );
  }

  Widget _buildTrendChartCard(BuildContext context) {
    final points = controller.dashboard?.monthly ?? const [];
    final maxY = points.fold<double>(
      4,
      (prev, e) => e.count.toDouble() > prev ? e.count.toDouble() : prev,
    );
    final latestValue = points.isNotEmpty ? points.last.count : 0;

    return HealthcareCard(
      padding: const EdgeInsets.all(18),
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
                      'Tren Aktivitas Bulanan',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: HealthcareColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Pertumbuhan data administrasi Pokja IV',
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
            height: 160,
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
                          curveSmoothness: 0.35,
                          color: HealthcareColors.primary,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          spots: List.generate(
                            points.length,
                            (i) =>
                                FlSpot(i.toDouble(), points[i].count.toDouble()),
                          ),
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, _, _, idx) =>
                                FlDotCirclePainter(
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
                                HealthcareColors.primary.withValues(alpha: 0.22),
                                HealthcareColors.primary.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: HealthcareColors.primaryTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Aktivitas bulan terakhir',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: HealthcareColors.primaryDark,
                  ),
                ),
                Text(
                  '$latestValue perubahan data',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: HealthcareColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalBookHighlights(
    List<({PokjaModule module, int count})> bookStats,
    int maxBookCount,
  ) {
    final sorted = List.of(bookStats)
      ..sort((a, b) => b.count.compareTo(a.count));
    final items = sorted.take(8).toList();

    if (items.isEmpty) {
      return const HealthcareCard(
        child: Center(
          child: Text(
            'Memuat ringkasan buku...',
            style: TextStyle(color: HealthcareColors.textMuted),
          ),
        ),
      );
    }

    return SizedBox(
      height: 142,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final item = items[i];
          final (bg, fg) = _pastelForIndex(i);
          final ratio = item.count == 0
              ? 0.06
              : (item.count / maxBookCount).clamp(0.14, 1.0);
          return SizedBox(
            width: 172,
            child: HealthcareCard(
              radius: 22,
              padding: const EdgeInsets.all(14),
              onTap: () => onOpenModule(item.module),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(item.module.icon, color: fg, size: 19),
                      ),
                      const Spacer(),
                      HealthcarePillBadge(
                        text: '${item.count}',
                        backgroundColor: bg,
                        textColor: fg,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Text(
                      item.module.shortTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: HealthcareColors.textPrimary,
                        height: 1.2,
                      ),
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 5,
                      backgroundColor: HealthcareColors.surfaceSubtle,
                      valueColor: AlwaysStoppedAnimation<Color>(fg),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecentActivityCard(BuildContext context) {
    final activities = controller.dashboard?.activities ?? const [];
    return HealthcareCard(
      padding: const EdgeInsets.all(18),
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
                      'Aktivitas Terbaru',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: HealthcareColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Riwayat perubahan data oleh kader & admin',
                      style: TextStyle(
                        fontSize: 12,
                        color: HealthcareColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              HealthcarePillBadge(
                text: '${activities.length}',
                backgroundColor: HealthcareColors.surfaceSubtle,
                textColor: HealthcareColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 12),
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
              if (i > 0) const Divider(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: HealthcareColors.primaryTint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.history_rounded,
                      size: 17,
                      color: HealthcareColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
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
              (res['message'] ?? 'Backup Google Drive berhasil dibuat.')
                  .toString(),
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
