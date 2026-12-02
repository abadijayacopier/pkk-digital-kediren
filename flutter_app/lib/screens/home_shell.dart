import 'package:flutter/material.dart';
import '../models/pokja_module.dart';
import '../models/village_profile.dart';
import '../state/app_controller.dart';
import '../theme/healthcare_theme.dart';
import '../widgets/qr_scanner_screen.dart';
import 'book_detail_screen.dart';
import 'books_hub_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'survey_map_screen.dart';

class HomeShell extends StatefulWidget {
  final AppController controller;

  const HomeShell({super.key, required this.controller});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  SurveyPin? _focusedPin;

  void _openModule(PokjaModule module, {String? recordId}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookDetailScreen(
          controller: widget.controller,
          module: module,
          highlightRecordId: recordId,
          onExportAllPdf: _exportCombinedPdf,
          onFocusPinOnMap: (pin) {
            Navigator.of(context).pop();
            setState(() {
              _focusedPin = pin;
              _tabIndex = 2;
            });
          },
        ),
      ),
    );
  }

  Future<void> _openGlobalQrScanner() async {
    final result = await Navigator.of(context).push<QrScanResult>(
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (result == null || !mounted) return;

    await widget.controller.addLog(
      title: 'Pindai QR Code',
      detail: result.bookKey != null
          ? 'Buku: ${result.bookKey} · ID: ${result.recordId ?? '-'}'
          : result.raw,
      category: 'QR',
    );

    if (result.bookKey != null) {
      final matches = widget.controller.modules
          .where((m) => m.key == result.bookKey);
      if (matches.isNotEmpty) {
        _openModule(matches.first, recordId: result.recordId);
        return;
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('QR terdeteksi: ${result.raw}')),
      );
    }
  }

  Future<void> _exportCombinedPdf() async {
    final mods = widget.controller.modules;
    final token = widget.controller.token;
    if (mods.isEmpty || token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daftar buku belum tersedia.')),
      );
      return;
    }

    final progressNotifier = ValueNotifier<String>(
      'Menyiapkan arsip gabungan 17 buku Pokja IV...',
    );

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: HealthcareColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: ValueListenableBuilder<String>(
            valueListenable: progressNotifier,
            builder: (_, status, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: HealthcareColors.primary),
                const SizedBox(height: 16),
                const Text(
                  'Menyiapkan Arsip Gabungan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  status,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: HealthcareColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final entries = <(PokjaModule, List<Map<String, dynamic>>)>[];
      for (var i = 0; i < mods.length; i++) {
        final book = mods[i];
        progressNotifier.value =
            'Mengambil buku ${i + 1}/${mods.length}: ${book.shortTitle}...';
        final rows =
            await widget.controller.api.getPokjaIVRecords(token, book.key);
        entries.add((book, rows));
      }
      progressNotifier.value = 'Menyusun dokumen PDF F4 Folio...';

      if (mounted) Navigator.of(context).pop();

      await widget.controller.printer.printCombinedArchive(
        entries: entries,
        village: widget.controller.villageProfile,
        printerConfig: widget.controller.printerConfig,
        shareInsteadOfPrint: false,
      );

      await widget.controller.addLog(
        title: 'Cetak / PDF Gabungan 17 Buku',
        detail: 'Arsip gabungan ${mods.length} buku berhasil disusun.',
        category: 'Cetak',
      );
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyiapkan PDF gabungan: $e')),
        );
      }
    } finally {
      progressNotifier.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        controller: widget.controller,
        onOpenModule: (m) => _openModule(m),
        onOpenBooksTab: () => setState(() => _tabIndex = 1),
        onOpenSurveyMap: () => setState(() => _tabIndex = 2),
        onOpenQrScanner: _openGlobalQrScanner,
        onExportAllPdf: _exportCombinedPdf,
      ),
      BooksHubScreen(
        controller: widget.controller,
        onOpenModule: (m) => _openModule(m),
        onOpenQrScanner: _openGlobalQrScanner,
        onExportAllPdf: _exportCombinedPdf,
      ),
      SurveyMapScreen(
        controller: widget.controller,
        focusPin: _focusedPin,
        onOpenModule: (m, {recordId}) => _openModule(m, recordId: recordId),
      ),
      SettingsScreen(controller: widget.controller),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: HealthcareColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Color(0x120F2922),
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Buku Pokja',
              ),
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map_rounded),
                label: 'Survei',
              ),
              NavigationDestination(
                icon: Icon(Icons.tune_outlined),
                selectedIcon: Icon(Icons.tune_rounded),
                label: 'Pengaturan',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
