import 'package:flutter/material.dart';
import '../models/pokja_module.dart';
import '../models/village_profile.dart';
import '../services/storage_service.dart';
import '../state/app_controller.dart';
import '../theme/healthcare_theme.dart';
import '../widgets/healthcare_widgets.dart';
import '../widgets/qr_record_dialog.dart';
import '../widgets/qr_scanner_screen.dart';
import 'record_form_screen.dart';

class BookDetailScreen extends StatefulWidget {
  final AppController controller;
  final PokjaModule module;
  final String? highlightRecordId;
  final void Function(SurveyPin pin)? onFocusPinOnMap;
  final VoidCallback onExportAllPdf;

  const BookDetailScreen({
    super.key,
    required this.controller,
    required this.module,
    required this.onExportAllPdf,
    this.highlightRecordId,
    this.onFocusPinOnMap,
  });

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _records = [];
  bool _loading = true;
  String? _error;

  String _query = '';
  String _selectedYear = '';
  String _selectedCategory = '';
  String _sortField = '';
  bool _sortAsc = true;
  int _page = 1;
  final int _pageSize = 10;
  bool _cardMode = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _cardMode = widget.controller.preferCardView;
    final hasNo =
        widget.module.fields.any((f) => f.trim().toLowerCase() == 'no');
    _sortField = hasNo
        ? widget.module.fields.firstWhere((f) => f.trim().toLowerCase() == 'no')
        : '';
    _loadRecords();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRecords() async {
    final token = widget.controller.token;
    if (token == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.controller.api.getPokjaIVRecords(
        token,
        widget.module.key,
      );
      if (!mounted) return;
      setState(() {
        _records = rows;
        _loading = false;
      });
      if (widget.highlightRecordId != null &&
          widget.highlightRecordId!.isNotEmpty) {
        final match = rows.where(
          (r) => (r['record_id'] ?? '').toString() == widget.highlightRecordId,
        );
        if (match.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _openForm(existing: match.first);
          });
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _getCategoryField() {
    for (final f in widget.module.fields) {
      if (RegExp(r'kategori|category|jenis|status', caseSensitive: false)
          .hasMatch(f)) {
        return f;
      }
    }
    return '';
  }

  List<String> _getYearOptions() {
    final years = <String>{};
    final yearRegex = RegExp(r'20\d{2}');
    for (final r in _records) {
      for (final f in widget.module.fields) {
        if (RegExp(r'tahun|tanggal|tgl|date', caseSensitive: false)
            .hasMatch(f)) {
          for (final m in yearRegex.allMatches((r[f] ?? '').toString())) {
            years.add(m.group(0)!);
          }
        }
      }
    }
    if (years.isEmpty) {
      for (final r in _records) {
        for (final f in widget.module.fields) {
          for (final m in yearRegex.allMatches((r[f] ?? '').toString())) {
            years.add(m.group(0)!);
          }
        }
      }
    }
    final list = years.toList()..sort((a, b) => b.compareTo(a));
    return list;
  }

  List<String> _getCategoryOptions() {
    final field = _getCategoryField();
    if (field.isEmpty) return [];
    final opts = <String>{};
    for (final r in _records) {
      final v = (r[field] ?? '').toString().trim();
      if (v.isNotEmpty) opts.add(v);
    }
    final list = opts.toList()..sort();
    return list;
  }

  List<Map<String, dynamic>> _filteredRows() {
    final q = _query.trim().toLowerCase();
    final catField = _getCategoryField();
    final filtered = _records.where((r) {
      final matchQuery = q.isEmpty ||
          widget.module.fields.any(
            (f) => (r[f] ?? '').toString().toLowerCase().contains(q),
          ) ||
          (r['record_id'] ?? '').toString().toLowerCase().contains(q);
      final matchYear = _selectedYear.isEmpty ||
          widget.module.fields
              .any((f) => (r[f] ?? '').toString().contains(_selectedYear));
      final matchCat = _selectedCategory.isEmpty ||
          catField.isEmpty ||
          (r[catField] ?? '').toString() == _selectedCategory;
      return matchQuery && matchYear && matchCat;
    }).toList();

    if (_sortField.isNotEmpty) {
      filtered.sort((x, y) {
        final a = (x[_sortField] ?? '').toString();
        final b = (y[_sortField] ?? '').toString();
        final na = num.tryParse(a);
        final nb = num.tryParse(b);
        final cmp = (a.isNotEmpty && b.isNotEmpty && na != null && nb != null)
            ? na.compareTo(nb)
            : a.toLowerCase().compareTo(b.toLowerCase());
        return _sortAsc ? cmp : -cmp;
      });
    }
    return filtered;
  }

  String _primaryTitle(Map<String, dynamic> row, int displayNo) {
    for (final f in widget.module.fields) {
      if (f.trim().toLowerCase() == 'no') continue;
      final val = (row[f] ?? '').toString().trim();
      if (val.isNotEmpty) return val;
    }
    return 'Catatan #$displayNo';
  }

  SurveyPin? _pinForRow(Map<String, dynamic> row) {
    final recordId = (row['record_id'] ?? '').toString();
    for (final pin in widget.controller.surveyPins) {
      if (pin.bookKey == widget.module.key &&
          recordId.isNotEmpty &&
          pin.recordId == recordId) {
        return pin;
      }
    }
    final parsed = StorageService.extractGpsFromRecord(row);
    if (parsed != null) {
      return SurveyPin(
        id: '${widget.module.key}::$recordId',
        bookKey: widget.module.key,
        bookTitle: widget.module.shortTitle,
        recordId: recordId,
        label: _primaryTitle(row, 1),
        summary: '',
        latitude: parsed.$1,
        longitude: parsed.$2,
        updatedAt: DateTime.now(),
      );
    }
    return null;
  }

  Future<void> _openForm({Map<String, dynamic>? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RecordFormScreen(
          controller: widget.controller,
          module: widget.module,
          existingRecord: existing,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _loadRecords();
      await widget.controller.refreshDashboard();
    }
  }

  void _openRecordDetailSheet(Map<String, dynamic> row, int displayNo) {
    final title = _primaryTitle(row, displayNo);
    final pin = _pinForRow(row);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HealthcareColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: HealthcareColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: HealthcareColors.pastelMint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '#$displayNo',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: HealthcareColors.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: HealthcareColors.textPrimary,
                          ),
                        ),
                        Text(
                          widget.module.shortTitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: HealthcareColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                children: [
                  if (pin != null) ...[
                    SafetyBanner(
                      title: 'Koordinat GPS Tercatat',
                      subtitle: pin.coordText,
                      tone: BannerTone.success,
                      icon: Icons.location_on_outlined,
                      trailing: widget.onFocusPinOnMap != null
                          ? TextButton(
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                widget.onFocusPinOnMap!(pin);
                              },
                              child: const Text('Lihat Peta'),
                            )
                          : null,
                    ),
                    const SizedBox(height: 14),
                  ],
                  for (final f in widget.module.fields)
                    if (f.trim().toLowerCase() != 'no')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: HealthcareColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                f,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: HealthcareColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                (row[f] ?? '').toString().trim().isEmpty
                                    ? '—'
                                    : (row[f] ?? '').toString(),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: HealthcareColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                MediaQuery.of(ctx).padding.bottom + 12,
              ),
              decoration: const BoxDecoration(
                color: HealthcareColors.surface,
                border: Border(top: BorderSide(color: HealthcareColors.border)),
              ),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      showRecordQrDialog(
                        context: context,
                        book: widget.module,
                        record: row,
                        primaryTitle: title,
                        pin: pin,
                        onOpenMap: pin != null && widget.onFocusPinOnMap != null
                            ? () => widget.onFocusPinOnMap!(pin)
                            : null,
                      );
                    },
                    icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                    label: const Text('QR'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openForm(existing: row);
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Ubah Data'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: HealthcareColors.alertBg,
                      foregroundColor: HealthcareColors.alertFg,
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _confirmDelete(row);
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> row) async {
    final recordId = (row['record_id'] ?? '').toString();
    if (recordId.isEmpty) return;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: HealthcareColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: HealthcareColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: HealthcareColors.alertBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.delete_forever_rounded,
                  color: HealthcareColors.alertFg,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Hapus Data Administrasi?',
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: HealthcareColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Data yang dihapus tidak dapat dikembalikan. Pastikan Anda memilih catatan yang benar.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: HealthcareColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: HealthcareColors.alertFg,
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Ya, Hapus'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    final token = widget.controller.token;
    if (token == null) return;
    try {
      await widget.controller.api.deletePokjaIVRecord(
        token,
        widget.module.key,
        recordId,
      );
      await widget.controller.removeSurveyPin(
        bookKey: widget.module.key,
        recordId: recordId,
      );
      await widget.controller.addLog(
        title: 'Hapus Data ${widget.module.shortTitle}',
        detail: 'ID: $recordId',
        category: 'CRUD',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data administrasi berhasil dihapus.')),
        );
      }
      await _loadRecords();
      await widget.controller.refreshDashboard();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus: $e')),
        );
      }
    }
  }

  Future<void> _handlePrintAction(String action) async {
    if (action == 'all_pdf') {
      widget.onExportAllPdf();
      return;
    }
    setState(() => _exporting = true);
    try {
      final share = action == 'pdf';
      final mode = action == 'modern' || action == 'pdf' ? 'modern' : 'asli';
      await widget.controller.printer.printBook(
        book: widget.module,
        rows: _records,
        village: widget.controller.villageProfile,
        printerConfig: widget.controller.printerConfig,
        mode: mode,
        shareInsteadOfPrint: share,
      );
      await widget.controller.addLog(
        title: share ? 'Ekspor PDF Buku' : 'Cetak Buku (${mode.toUpperCase()})',
        detail: '${widget.module.title} (${_records.length} baris)',
        category: 'Cetak',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyiapkan dokumen cetak: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _scanQrInBook() async {
    final result = await Navigator.of(context).push<QrScanResult>(
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (result == null || !mounted) return;
    final query = result.recordId ?? result.label ?? result.raw;
    _searchCtrl.text = query;
    setState(() {
      _query = query;
      _page = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredRows();
    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 9999);
    if (_page > totalPages) _page = totalPages;
    final start = (_page - 1) * _pageSize;
    final shown = filtered.skip(start).take(_pageSize).toList();
    final years = _getYearOptions();
    final categories = _getCategoryOptions();
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: HealthcareColors.background,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: HealthcareColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: const StadiumBorder(),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Data',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        color: HealthcareColors.primary,
        onRefresh: _loadRecords,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            // Soft Curved Emerald Header with Integrated Pill Search
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.fromLTRB(12, topPad + 10, 14, 18),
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
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.16),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.module.shortTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                '${filtered.length} dari ${_records.length} catatan · ${widget.module.groupName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Pindai QR',
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.16),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _scanQrInBook,
                          icon: const Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 6),
                        PopupMenuButton<String>(
                          tooltip: 'Cetak & Ekspor PDF',
                          enabled: !_exporting,
                          onSelected: _handlePrintAction,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: _exporting
                                ? const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.print_outlined,
                                    color: Colors.white,
                                    size: 19,
                                  ),
                          ),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'asli',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.print_outlined),
                                title: Text('Cetak Format Asli (F4)'),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'modern',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.auto_awesome_outlined),
                                title: Text('Cetak Format Modern'),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'pdf',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.picture_as_pdf_outlined),
                                title: Text('Simpan / Bagikan PDF Buku Ini'),
                              ),
                            ),
                            PopupMenuDivider(),
                            PopupMenuItem(
                              value: 'all_pdf',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.library_books_outlined),
                                title: Text('Simpan PDF Gabungan (17 Buku)'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() {
                          _query = v;
                          _page = 1;
                        }),
                        decoration: InputDecoration(
                          hintText: 'Cari cepat di semua kolom...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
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
                                    setState(() {
                                      _query = '';
                                      _page = 1;
                                    });
                                  },
                                  icon:
                                      const Icon(Icons.close_rounded, size: 18),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Mode Toggle & Filter Bar
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              sliver: SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _modeTogglePill(),
                      if (years.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _buildFilterDropdown(
                          label: 'Tahun',
                          value: _selectedYear,
                          items: years,
                          onChanged: (v) => setState(() {
                            _selectedYear = v;
                            _page = 1;
                          }),
                        ),
                      ],
                      if (categories.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _buildFilterDropdown(
                          label: 'Kategori',
                          value: _selectedCategory,
                          items: categories,
                          onChanged: (v) => setState(() {
                            _selectedCategory = v;
                            _page = 1;
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Body Content
            if (_loading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(
                    color: HealthcareColors.primary,
                  ),
                ),
              )
            else if (_error != null)
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverToBoxAdapter(
                  child: SafetyBanner(
                    title: 'Gagal Memuat Data Buku',
                    subtitle: _error!,
                    tone: BannerTone.alert,
                    onTap: _loadRecords,
                  ),
                ),
              )
            else if (shown.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverToBoxAdapter(
                  child: HealthcareCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 34,
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: HealthcareColors.pastelMint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.folder_open_rounded,
                            size: 30,
                            color: HealthcareColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _records.isEmpty
                              ? 'Belum ada data tersimpan'
                              : 'Data tidak ditemukan',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _records.isEmpty
                              ? 'Ketuk tombol "+ Tambah Data" di bawah untuk mencatat data pertama beserta GPS.'
                              : 'Coba ubah kata kunci atau filter pencarian.',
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
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 96),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        child: _cardMode
                            ? Column(
                                key: const ValueKey('card_mode'),
                                children: [
                                  for (var i = 0; i < shown.length; i++) ...[
                                    _buildModernRecordCard(
                                      shown[i],
                                      start + i + 1,
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                ],
                              )
                            : KeyedSubtree(
                                key: const ValueKey('table_mode'),
                                child: _buildHorizontalTable(shown, start),
                              ),
                      ),
                      const SizedBox(height: 8),
                      HealthcareCard(
                        radius: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Hal $_page / $totalPages · ${filtered.length} data',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: HealthcareColors.textSecondary,
                              ),
                            ),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: _page > 1
                                      ? () => setState(() => _page--)
                                      : null,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 34),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  child: const Text('‹ Prev'),
                                ),
                                const SizedBox(width: 6),
                                OutlinedButton(
                                  onPressed: _page < totalPages
                                      ? () => setState(() => _page++)
                                      : null,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 34),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  child: const Text('Next ›'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _modeTogglePill() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: HealthcareColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: HealthcareColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segmentButton(
            label: 'Kartu QR',
            icon: Icons.view_agenda_outlined,
            active: _cardMode,
            onTap: () {
              setState(() => _cardMode = true);
              widget.controller.setPreferCardView(true);
            },
          ),
          _segmentButton(
            label: 'Tabel',
            icon: Icons.table_chart_outlined,
            active: !_cardMode,
            onTap: () {
              setState(() => _cardMode = false);
              widget.controller.setPreferCardView(false);
            },
          ),
        ],
      ),
    );
  }

  Widget _segmentButton({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? HealthcareColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? Colors.white : HealthcareColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : HealthcareColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterDropdown({
    required String label,
    required String value,
    required List<String> items,
    required void Function(String) onChanged,
  }) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: HealthcareColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: HealthcareColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          borderRadius: BorderRadius.circular(18),
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: HealthcareColors.textPrimary,
          ),
          items: [
            DropdownMenuItem(value: '', child: Text('Semua $label')),
            for (final item in items)
              DropdownMenuItem(value: item, child: Text(item)),
          ],
          onChanged: (v) => onChanged(v ?? ''),
        ),
      ),
    );
  }

  Widget _buildModernRecordCard(Map<String, dynamic> row, int displayNo) {
    final title = _primaryTitle(row, displayNo);
    final pin = _pinForRow(row);
    final nonEmptyFields = widget.module.fields
        .where(
          (f) =>
              f.trim().toLowerCase() != 'no' &&
              (row[f] ?? '').toString().trim().isNotEmpty,
        )
        .toList();
    final previewFields = nonEmptyFields.skip(1).take(4).toList();

    return HealthcareCard(
      radius: 24,
      padding: const EdgeInsets.all(16),
      onTap: () => _openRecordDetailSheet(row, displayNo),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: HealthcareColors.pastelMint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  '$displayNo',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: HealthcareColors.primaryDark,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: HealthcareColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (pin != null)
                          GestureDetector(
                            onTap: () => widget.onFocusPinOnMap?.call(pin),
                            child: const HealthcarePillBadge(
                              text: 'GPS Aktif',
                              icon: Icons.location_on_outlined,
                              backgroundColor: HealthcareColors.pastelMint,
                              textColor: HealthcareColors.primaryDark,
                            ),
                          ),
                        HealthcarePillBadge(
                          text: '${nonEmptyFields.length} kolom terisi',
                          backgroundColor: HealthcareColors.surfaceSubtle,
                          textColor: HealthcareColors.textSecondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'QR Code',
                style: IconButton.styleFrom(
                  backgroundColor: HealthcareColors.pastelMint,
                  foregroundColor: HealthcareColors.primary,
                ),
                onPressed: () => showRecordQrDialog(
                  context: context,
                  book: widget.module,
                  record: row,
                  primaryTitle: title,
                  pin: pin,
                  onOpenMap: pin != null && widget.onFocusPinOnMap != null
                      ? () => widget.onFocusPinOnMap!(pin)
                      : null,
                ),
                icon: const Icon(Icons.qr_code_2_rounded, size: 20),
              ),
            ],
          ),
          if (previewFields.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: HealthcareColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < previewFields.length; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 108,
                          child: Text(
                            previewFields[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: HealthcareColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            (row[previewFields[i]] ?? '').toString(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: HealthcareColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _openRecordDetailSheet(row, displayNo),
                  style: FilledButton.styleFrom(
                    backgroundColor: HealthcareColors.surfaceSubtle,
                    foregroundColor: HealthcareColors.textPrimary,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('Detail', style: TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _openForm(existing: row),
                  style: FilledButton.styleFrom(
                    backgroundColor: HealthcareColors.pastelMint,
                    foregroundColor: HealthcareColors.primaryDark,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Ubah', style: TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Hapus',
                style: IconButton.styleFrom(
                  backgroundColor: HealthcareColors.alertBg,
                  foregroundColor: HealthcareColors.alertFg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => _confirmDelete(row),
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalTable(List<Map<String, dynamic>> shown, int start) {
    return HealthcareCard(
      radius: 22,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor:
                WidgetStateProperty.all(HealthcareColors.primaryTint),
            columnSpacing: 18,
            columns: [
              for (final f in widget.module.fields)
                DataColumn(
                  label: InkWell(
                    onTap: () {
                      setState(() {
                        if (_sortField == f) {
                          _sortAsc = !_sortAsc;
                        } else {
                          _sortField = f;
                          _sortAsc = true;
                        }
                      });
                    },
                    child: Row(
                      children: [
                        Text(
                          f,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                            color: HealthcareColors.primaryDark,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          _sortField == f
                              ? (_sortAsc
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded)
                              : Icons.unfold_more_rounded,
                          size: 14,
                          color: HealthcareColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              const DataColumn(
                label: Text(
                  'Aksi',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: HealthcareColors.primaryDark,
                  ),
                ),
              ),
            ],
            rows: List.generate(shown.length, (i) {
              final row = shown[i];
              final displayNo = start + i + 1;
              final title = _primaryTitle(row, displayNo);
              final pin = _pinForRow(row);
              return DataRow(
                cells: [
                  for (final f in widget.module.fields)
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 200),
                        child: Text(
                          f.trim().toLowerCase() == 'no'
                              ? '$displayNo'
                              : (row[f] ?? '').toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'QR Code',
                          onPressed: () => showRecordQrDialog(
                            context: context,
                            book: widget.module,
                            record: row,
                            primaryTitle: title,
                            pin: pin,
                          ),
                          icon: const Icon(
                            Icons.qr_code_2_rounded,
                            size: 19,
                            color: HealthcareColors.primary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          onPressed: () => _openForm(existing: row),
                          icon: const Icon(Icons.edit_outlined, size: 19),
                        ),
                        IconButton(
                          tooltip: 'Hapus',
                          onPressed: () => _confirmDelete(row),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: HealthcareColors.alertFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}
