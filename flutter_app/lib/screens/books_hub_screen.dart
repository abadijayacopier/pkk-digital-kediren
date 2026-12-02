import 'package:flutter/material.dart';
import '../models/pokja_module.dart';
import '../state/app_controller.dart';
import '../theme/healthcare_theme.dart';
import '../widgets/healthcare_widgets.dart';

class BooksHubScreen extends StatefulWidget {
  final AppController controller;
  final void Function(PokjaModule module) onOpenModule;
  final VoidCallback onOpenQrScanner;
  final VoidCallback onExportAllPdf;

  const BooksHubScreen({
    super.key,
    required this.controller,
    required this.onOpenModule,
    required this.onOpenQrScanner,
    required this.onExportAllPdf,
  });

  @override
  State<BooksHubScreen> createState() => _BooksHubScreenState();
}

class _BooksHubScreenState extends State<BooksHubScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedGroup = 'Semua';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  (Color accent, Color softBg, Color darkText) _groupPalette(String group) {
    switch (group) {
      case 'Kesehatan Keluarga':
        return (
          HealthcareColors.primary,
          HealthcareColors.pastelMint,
          HealthcareColors.primaryDark,
        );
      case 'Program & Kelembagaan':
        return (
          const Color(0xFF1E5E96),
          HealthcareColors.pastelSky,
          const Color(0xFF154169),
        );
      case 'Lingkungan & Perencanaan':
        return (
          const Color(0xFF6342A8),
          HealthcareColors.pastelLavender,
          const Color(0xFF432A78),
        );
      case 'Kehadiran':
        return (
          const Color(0xFFB36216),
          HealthcareColors.pastelPeach,
          const Color(0xFF7A410C),
        );
      default:
        return (
          HealthcareColors.primary,
          HealthcareColors.primarySoft,
          HealthcareColors.primaryDark,
        );
    }
  }

  String _shortGroupLabel(String group) {
    switch (group) {
      case 'Program & Kelembagaan':
        return 'Program';
      case 'Kesehatan Keluarga':
        return 'Kesehatan';
      case 'Lingkungan & Perencanaan':
        return 'Lingkungan';
      case 'Kehadiran':
        return 'Kehadiran';
      default:
        return group;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mods = widget.controller.modules;
    final counts = widget.controller.dashboard?.summaryCounts ?? const {};
    final totalRecords = widget.controller.dashboard?.totalRecords ?? 0;
    final filledBooks = widget.controller.dashboard?.filledBooksCount ?? 0;
    final maxCount = counts.values.fold<int>(1, (a, b) => b > a ? b : a);
    final topPad = MediaQuery.of(context).padding.top;

    final availableGroups = <String>[
      'Semua',
      for (final g in PokjaModule.groupOrder)
        if (mods.any((m) => m.groupName == g)) g,
    ];

    final q = _query.trim().toLowerCase();
    final filtered = mods.where((m) {
      final matchGroup =
          _selectedGroup == 'Semua' || m.groupName == _selectedGroup;
      final matchQuery = q.isEmpty ||
          m.title.toLowerCase().contains(q) ||
          m.groupName.toLowerCase().contains(q) ||
          m.key.toLowerCase().contains(q);
      return matchGroup && matchQuery;
    }).toList();

    return RefreshIndicator(
      color: HealthcareColors.primary,
      onRefresh: widget.controller.refreshDashboard,
      child: CustomScrollView(
        slivers: [
          // Soft Curved Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(18, topPad + 16, 18, 20),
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
                  bottom: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Buku Pokja IV',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$totalRecords data · $filledBooks/${mods.length} buku aktif',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: widget.onExportAllPdf,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: HealthcareColors.primaryDark,
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 16,
                        ),
                        label: const Text(
                          'PDF 17',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Pindai QR Data',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: widget.onOpenQrScanner,
                        icon: const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Pill Search Bar lembut
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Cari nama buku atau kategori...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Filter Chips Kategori
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            sliver: SliverToBoxAdapter(
              child: SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: availableGroups.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final group = availableGroups[i];
                    final selected = _selectedGroup == group;
                    return ChoiceChip(
                      label: Text(
                        group == 'Semua'
                            ? 'Semua (${mods.length})'
                            : _shortGroupLabel(group),
                      ),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: HealthcareColors.primary,
                      backgroundColor: HealthcareColors.surface,
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? Colors.white
                            : HealthcareColors.textSecondary,
                      ),
                      side: BorderSide(
                        color: selected
                            ? HealthcareColors.primary
                            : HealthcareColors.border,
                      ),
                      onSelected: (_) => setState(() => _selectedGroup = group),
                    );
                  },
                ),
              ),
            ),
          ),

          if (filtered.isEmpty)
            const SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: HealthcareCard(
                  padding: EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.menu_book_outlined,
                        size: 38,
                        color: HealthcareColors.textMuted,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Tidak ada buku yang cocok',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Coba pilih kategori Semua atau ubah kata kunci pencarian.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: HealthcareColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.95,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final mod = filtered[index];
                    final count = counts[mod.key] ?? 0;
                    final (accent, softBg, darkText) =
                        _groupPalette(mod.groupName);
                    final fillRatio = count == 0
                        ? 0.05
                        : (count / maxCount).clamp(0.14, 1.0);

                    return _ModernPokjaBookCard(
                      module: mod,
                      count: count,
                      fillRatio: fillRatio,
                      shortGroup: _shortGroupLabel(mod.groupName),
                      accentColor: accent,
                      softBgColor: softBg,
                      darkTextColor: darkText,
                      onTap: () => widget.onOpenModule(mod),
                    );
                  },
                  childCount: filtered.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModernPokjaBookCard extends StatelessWidget {
  final PokjaModule module;
  final int count;
  final double fillRatio;
  final String shortGroup;
  final Color accentColor;
  final Color softBgColor;
  final Color darkTextColor;
  final VoidCallback onTap;

  const _ModernPokjaBookCard({
    required this.module,
    required this.count,
    required this.fillRatio,
    required this.shortGroup,
    required this.accentColor,
    required this.softBgColor,
    required this.darkTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return HealthcareCard(
      radius: 24,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: softBgColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  module.icon,
                  color: accentColor,
                  size: 22,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: count > 0
                      ? softBgColor
                      : HealthcareColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: count > 0
                        ? darkTextColor
                        : HealthcareColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            shortGroup.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Text(
              module.shortTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: HealthcareColors.textPrimary,
                height: 1.25,
                letterSpacing: -0.2,
              ),
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: fillRatio,
              minHeight: 5,
              backgroundColor: HealthcareColors.surfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${module.fields.length} kolom',
                  style: const TextStyle(
                    fontSize: 11,
                    color: HealthcareColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: softBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 13.5,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
