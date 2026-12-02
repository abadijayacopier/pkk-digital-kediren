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

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mods = widget.controller.modules;
    final counts = widget.controller.dashboard?.summaryCounts ?? const {};
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? mods
        : mods
            .where(
              (m) =>
                  m.title.toLowerCase().contains(q) ||
                  m.groupName.toLowerCase().contains(q) ||
                  m.key.toLowerCase().contains(q),
            )
            .toList();

    return RefreshIndicator(
      color: HealthcareColors.primary,
      onRefresh: widget.controller.refreshDashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Buku Administrasi Pokja IV',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: HealthcareColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '17 format buku resmi TP PKK Desa Kediren',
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
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari nama buku atau kategori...',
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
          OutlinedButton.icon(
            onPressed: widget.onExportAllPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: const Text('Simpan / Cetak PDF Gabungan (17 Buku)'),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            const HealthcareCard(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'Tidak ada buku yang cocok dengan pencarian.',
                    style: TextStyle(color: HealthcareColors.textMuted),
                  ),
                ),
              ),
            )
          else
            for (final group in PokjaModule.groupOrder) ...[
              if (filtered.any((m) => m.groupName == group)) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10, top: 4),
                  child: HealthcareSectionHeader(title: group),
                ),
                for (final mod in filtered.where((m) => m.groupName == group))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: HealthcareCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      onTap: () => widget.onOpenModule(mod),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: HealthcareColors.primaryTint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              mod.icon,
                              color: HealthcareColors.primary,
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mod.title,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: HealthcareColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${mod.fields.length} kolom pencatatan',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: HealthcareColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          HealthcarePillBadge(
                            text: '${counts[mod.key] ?? 0}',
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: HealthcareColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ],
        ],
      ),
    );
  }
}
