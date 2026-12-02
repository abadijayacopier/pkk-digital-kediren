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
    final hasNo = widget.module.fields.any((f) => f.trim().toLowerCase() == 'no');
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
        if (RegExp(r'tahun|tanggal|tgl|date', caseSensitive: false).hasMatch(f)) {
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

  Future<void> _confirmDelete(Map<String, dynamic> row) async {
    final recordId = (row['record_id'] ?? '').toString();
    if (recordId.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Data Administrasi?'),
        content: const Text(
          'Data yang dihapus tidak dapat dikembalikan. Pastikan Anda memilih catatan yang benar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: HealthcareColors.alertFg,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ya, Hapus'),
          ),
        ],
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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.module.shortTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${filtered.length} dari ${_records.length} data · ${widget.module.groupName}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: HealthcareColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Pindai QR',
            onPressed: _scanQrInBook,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          IconButton(
            tooltip: _cardMode ? 'Tampilan Tabel' : 'Tampilan Kartu QR',
            onPressed: () {
              setState(() => _cardMode = !_cardMode);
              widget.controller.setPreferCardView(_cardMode);
            },
            icon: Icon(
              _cardMode ? Icons.table_chart_outlined : Icons.view_agenda_outlined,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Cetak & Ekspor PDF',
            enabled: !_exporting,
            onSelected: _handlePrintAction,
            icon: _exporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.print_outlined),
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: HealthcareColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Data'),
      ),
      body: RefreshIndicator(
        color: HealthcareColors.primary,
        onRefresh: _loadRecords,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      SafetyBanner(
                        title: 'Gagal Memuat Data Buku',
                        subtitle: _error!,
                        tone: BannerTone.alert,
                        onTap: _loadRecords,
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                    children: [
                      // Search + Filter Toolbar
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() {
                          _query = v;
                          _page = 1;
                        }),
                        decoration: InputDecoration(
                          hintText: 'Cari cepat di semua kolom...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() {
                                      _query = '';
                                      _page = 1;
                                    });
                                  },
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            // Mode toggle pill
                            ChoiceChip(
                              label: const Text('Kartu + QR'),
                              selected: _cardMode,
                              onSelected: (_) {
                                setState(() => _cardMode = true);
                                widget.controller.setPreferCardView(true);
                              },
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              label: const Text('Tabel Geser'),
                              selected: !_cardMode,
                              onSelected: (_) {
                                setState(() => _cardMode = false);
                                widget.controller.setPreferCardView(false);
                              },
                            ),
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
                      const SizedBox(height: 14),

                      if (shown.isEmpty)
                        HealthcareCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 30,
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.folder_open_outlined,
                                size: 42,
                                color: HealthcareColors.textMuted,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _records.isEmpty
                                    ? 'Belum ada data tersimpan'
                                    : 'Data tidak ditemukan',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _records.isEmpty
                                    ? 'Ketuk tombol "+ Tambah Data" untuk mencatat data pertama beserta GPS.'
                                    : 'Coba ubah kata kunci atau filter pencarian.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: HealthcareColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (_cardMode)
                        for (var i = 0; i < shown.length; i++) ...[
                          _buildRecordCard(shown[i], start + i + 1),
                          const SizedBox(height: 12),
                        ]
                      else
                        _buildHorizontalTable(shown, start),

                      if (filtered.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Hal $_page / $totalPages · ${filtered.length} data',
                              style: const TextStyle(
                                fontSize: 12,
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
                                    minimumSize: const Size(0, 36),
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
                                    minimumSize: const Size(0, 36),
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
                      ],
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
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: HealthcareColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HealthcareColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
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

  Widget _buildRecordCard(Map<String, dynamic> row, int displayNo) {
    final title = _primaryTitle(row, displayNo);
    final pin = _pinForRow(row);
    final nonEmptyFields = widget.module.fields
        .where(
          (f) =>
              f.trim().toLowerCase() != 'no' &&
              (row[f] ?? '').toString().trim().isNotEmpty,
        )
        .toList();

    return HealthcareCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: HealthcareColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$displayNo',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: HealthcareColors.primaryDark,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: HealthcareColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (pin != null)
                          GestureDetector(
                            onTap: () => widget.onFocusPinOnMap?.call(pin),
                            child: HealthcarePillBadge(
                              text: 'GPS Tercatat',
                              icon: Icons.location_on_outlined,
                              backgroundColor: HealthcareColors.primaryTint,
                              textColor: HealthcareColors.primaryDark,
                            ),
                          ),
                        HealthcarePillBadge(
                          text: 'QR Siap',
                          icon: Icons.qr_code_2_rounded,
                          backgroundColor: HealthcareColors.surfaceSubtle,
                          textColor: HealthcareColors.textSecondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Tampilkan QR Code',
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
                icon: const Icon(
                  Icons.qr_code_2_rounded,
                  color: HealthcareColors.primary,
                ),
              ),
            ],
          ),
          if (nonEmptyFields.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            for (final f in nonEmptyFields.take(6))
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 118,
                      child: Text(
                        f,
                        style: const TextStyle(
                          fontSize: 12,
                          color: HealthcareColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        (row[f] ?? '').toString(),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: HealthcareColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (nonEmptyFields.length > 6)
              Text(
                '+ ${nonEmptyFields.length - 6} kolom lainnya (ketuk Ubah untuk lihat semua)',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: HealthcareColors.textMuted,
                ),
              ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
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
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.qr_code_rounded, size: 16),
                  label: const Text('QR'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openForm(existing: row),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Ubah'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Hapus',
                style: IconButton.styleFrom(
                  backgroundColor: HealthcareColors.alertBg,
                  foregroundColor: HealthcareColors.alertFg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(HealthcareColors.primaryTint),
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
