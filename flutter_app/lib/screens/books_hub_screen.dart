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
          const Color(0xFF2B6E57),
          const Color(0xFFDCEEE7),
          const Color(0xFF1A4B3A),
        );
      case 'Program & Kelembagaan':
        return (
          const Color(0xFF1E5A8A),
          const Color(0xFFE6F1FA),
          const Color(0xFF153F63),
        );
      case 'Lingkungan & Perencanaan':
        return (
          const Color(0xFF2E7D6B),
          const Color(0xFFE1F3EE),
          const Color(0xFF1A5246),
        );
      case 'Kehadiran':
        return (
          const Color(0xFF9A6112),
          const Color(0xFFFEF3DF),
          const Color(0xFF6F430A),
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
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Modern
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Buku Pokja IV',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: HealthcareColors.textPrimary,
                                letterSpacing: -0.4,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Menu administrasi modern TP PKK Desa Kediren',
                              style: TextStyle(
                                fontSize: 12.5,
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
                        onPressed: widget.onOpenQrScanner,
                        icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Hero Summary Card bergaya Healthcare
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF2B6E57),
                          Color(0xFF1D4F3E),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x222B6E57),
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.auto_awesome,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'ADMINISTRASI TERPADU',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '$filledBooks/${mods.length} terisi',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '$totalRecords',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text(
                                'total data di ${mods.length} buku',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: widget.onExportAllPdf,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: HealthcareColors.primaryDark,
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.picture_as_pdf_outlined,
                                  size: 17,
                                ),
                                label: const Text(
                                  'PDF Gabungan (17)',
                                  style: TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: widget.onOpenQrScanner,
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.16),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              icon: const Icon(
                                Icons.qr_code_scanner_rounded,
                                size: 17,
                              ),
                              label: const Text(
                                'Scan QR',
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Search field
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Cari nama buku Pokja IV...',
                      prefixIcon: const Icon(Icons.search_rounded),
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
                  const SizedBox(height: 10),

                  // Filter Chips Kategori
                  SizedBox(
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
                          onSelected: (_) =>
                              setState(() => _selectedGroup = group),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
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
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.96,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final mod = filtered[index];
                    final count = counts[mod.key] ?? 0;
                    final (accent, softBg, darkText) =
                        _groupPalette(mod.groupName);
                    final fillRatio = count == 0
                        ? 0.04
                        : (count / maxCount).clamp(0.12, 1.0);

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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: HealthcareColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: HealthcareColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0B162622),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Icon container + count pill
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: softBgColor,
                      borderRadius: BorderRadius.circular(14),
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
                      '$count data',
                      style: TextStyle(
                        fontSize: 11,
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

              // Category label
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

              // Book title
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

              // Progress bar + footer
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
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: accentColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
