import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/pokja_module.dart';
import '../models/village_profile.dart';
import '../services/gps_service.dart';
import '../services/print_export_service.dart';
import '../state/app_controller.dart';
import '../theme/healthcare_theme.dart';
import '../widgets/healthcare_widgets.dart';

class RecordFormScreen extends StatefulWidget {
  final AppController controller;
  final PokjaModule module;
  final Map<String, dynamic>? existingRecord;
  final GpsSnapshot? initialGps;

  const RecordFormScreen({
    super.key,
    required this.controller,
    required this.module,
    this.existingRecord,
    this.initialGps,
  });

  @override
  State<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends State<RecordFormScreen> {
  final Map<String, TextEditingController> _controllers = {};
  final Set<String> _selectedProgramMonths = {};
  bool _saving = false;
  bool _capturingGps = false;
  bool _syncGpsToKeterangan = false;
  bool _showHint = false;
  GpsSnapshot? _activeGps;
  String? _gpsError;

  bool get _isEditing =>
      widget.existingRecord != null &&
      (widget.existingRecord!['record_id'] ?? '').toString().isNotEmpty;

  List<String> get _editableFields => widget.module.fields
      .where((f) => f.trim().toLowerCase() != 'no')
      .toList();

  int get _filledCount {
    var count = 0;
    for (final field in _editableFields) {
      final low = field.trim().toLowerCase();
      if (widget.module.key == 'program' && low == 'waktu pelaksanaan') {
        if (_selectedProgramMonths.isNotEmpty) count++;
      } else if ((_controllers[field]?.text.trim() ?? '').isNotEmpty) {
        count++;
      }
    }
    return count;
  }

  @override
  void initState() {
    super.initState();
    _syncGpsToKeterangan = widget.controller.syncGpsTagEnabled;
    final rec = widget.existingRecord ?? const <String, dynamic>{};

    for (final field in widget.module.fields) {
      final low = field.trim().toLowerCase();
      final val = (rec[field] ?? '').toString();
      if (widget.module.key == 'program' && low == 'waktu pelaksanaan') {
        _selectedProgramMonths
            .addAll(PrintExportService.getProgramMonths(val));
      }
      final ctrl = TextEditingController(text: val);
      ctrl.addListener(() {
        if (mounted) setState(() {});
      });
      _controllers[field] = ctrl;
    }

    _initGps();
  }

  Future<void> _initGps() async {
    if (widget.initialGps != null) {
      setState(() => _activeGps = widget.initialGps);
      _autoFillCoordField(widget.initialGps!);
      return;
    }

    if (_isEditing) {
      final recordId = (widget.existingRecord!['record_id'] ?? '').toString();
      final existingPin = await widget.controller.storage.findPinForRecord(
        bookKey: widget.module.key,
        recordId: recordId,
        record: widget.existingRecord,
      );
      if (existingPin != null && mounted) {
        setState(() {
          _activeGps = GpsSnapshot(
            latitude: existingPin.latitude,
            longitude: existingPin.longitude,
            accuracyMeters: existingPin.accuracyMeters ?? 0,
            capturedAt: existingPin.updatedAt,
          );
        });
        return;
      }
    }

    if (widget.controller.autoGpsEnabled) {
      await _captureGpsNow();
    }
  }

  Future<void> _captureGpsNow() async {
    setState(() {
      _capturingGps = true;
      _gpsError = null;
    });
    try {
      final snap = await widget.controller.captureGps();
      if (!mounted) return;
      setState(() {
        _activeGps = snap;
        _capturingGps = false;
      });
      _autoFillCoordField(snap);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _gpsError = e.toString().replaceFirst('Exception: ', '');
        _capturingGps = false;
      });
    }
  }

  void _autoFillCoordField(GpsSnapshot snap) {
    for (final field in widget.module.fields) {
      final low = field.trim().toLowerCase();
      if (low.contains('koordinat') || low.contains('gps')) {
        final ctrl = _controllers[field];
        if (ctrl != null && ctrl.text.trim().isEmpty) {
          ctrl.text = snap.formattedCoords;
        }
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _isDateField(String label) {
    final low = label.trim().toLowerCase();
    return RegExp(r'^(tanggal|tgl)(\s|$)', caseSensitive: false)
            .hasMatch(label) ||
        RegExp(r'periode (mulai|selesai)', caseSensitive: false).hasMatch(low) ||
        low.contains('tanggal lahir') ||
        low.contains('tanggal meninggal');
  }

  bool _isNumericField(String label) {
    final low = label.trim().toLowerCase();
    return RegExp(
          r'(jumlah|peserta|hadir|bayi|balita|remaja|lansia|dewasa|akseptor|penderita|rumah memiliki|menggunakan|tabungan bank|tabungan perhiasan|tabungan ternak|bpjs non pbi|bpjs pbi|swasta|hepatitis|\bbcg\b|\bdpt\b|polio|campak|usia [0-9]|\bbbl\b|\bapras\b|\bpus\b|\bwus\b)',
          caseSensitive: false,
        ).hasMatch(low) ||
        RegExp(r'\s[lp]$', caseSensitive: false).hasMatch(low);
  }

  bool _isMultilineField(String label) {
    final low = label.trim().toLowerCase();
    return RegExp(
      r'uraian|keterangan|keperluan|alamat|hasil kegiatan|indikator keberhasilan|monitoring dan evaluasi|tujuan kegiatan|sebab meninggal|ibu menyusui|ibu hamil',
      caseSensitive: false,
    ).hasMatch(low);
  }

  List<String>? _dropdownOptions(String label) {
    final low = label.trim().toLowerCase();
    if (low == 'jenis kelamin') return const ['L', 'P'];
    if (low.contains('status (hamil')) {
      return const ['Hamil', 'Melahirkan', 'Nifas'];
    }
    if (low.contains('bpjs (punya/tidak')) return const ['Punya', 'Tidak'];
    if (low.contains('akta ada/tidak')) return const ['Ada', 'Tidak'];
    if (low == 'bulan') return PokjaModule.programMonths;
    return null;
  }

  IconData _iconForField(String label) {
    final low = label.trim().toLowerCase();
    if (_isDateField(label) || low == 'bulan' || low.contains('waktu')) {
      return Icons.calendar_today_rounded;
    }
    if (low.contains('lokasi') ||
        low.contains('alamat') ||
        low.contains('tempat') ||
        low.contains('rt/rw') ||
        low.contains('dusun')) {
      return Icons.place_outlined;
    }
    if (low.contains('nama') ||
        low.contains('ibu') ||
        low.contains('suami') ||
        low.contains('bayi') ||
        low.contains('kader') ||
        low.contains('kepala')) {
      return Icons.person_outline_rounded;
    }
    if (low.contains('sasaran') ||
        low.contains('mitra') ||
        low.contains('peserta') ||
        low.contains('pelaksana')) {
      return Icons.groups_outlined;
    }
    if (low.contains('telp') || low.contains('hp') || low.contains('telepon')) {
      return Icons.phone_outlined;
    }
    if (_isNumericField(label)) {
      return Icons.tag_rounded;
    }
    if (low.contains('program') || low.contains('kegiatan')) {
      return Icons.assignment_outlined;
    }
    if (low.contains('keterangan') || low.contains('uraian')) {
      return Icons.notes_rounded;
    }
    return Icons.edit_note_rounded;
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    DateTime initial = DateTime.now();
    final existing = DateTime.tryParse(ctrl.text.trim());
    if (existing != null) initial = existing;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      ctrl.text = DateFormat('yyyy-MM-dd').format(picked);
      setState(() {});
    }
  }

  Future<void> _save() async {
    final payload = <String, dynamic>{
      'record_id': (widget.existingRecord?['record_id'] ?? '').toString(),
    };

    for (final field in widget.module.fields) {
      final low = field.trim().toLowerCase();
      if (low == 'no') continue;
      if (widget.module.key == 'program' && low == 'waktu pelaksanaan') {
        final ordered = PokjaModule.programMonths
            .where(_selectedProgramMonths.contains)
            .join(', ');
        payload[field] = ordered;
      } else {
        payload[field] = _controllers[field]?.text.trim() ?? '';
      }
    }

    if (_syncGpsToKeterangan && _activeGps != null) {
      final ketField = widget.module.fields.cast<String?>().firstWhere(
            (f) => f != null && f.trim().toLowerCase() == 'keterangan',
            orElse: () => null,
          );
      if (ketField != null) {
        final existing = (payload[ketField] ?? '').toString();
        final cleaned = existing
            .replaceAll(
              RegExp(r'\s*\[GPS:[^\]]+\]', caseSensitive: false),
              '',
            )
            .trim();
        payload[ketField] = cleaned.isEmpty
            ? _activeGps!.gpsTag
            : '$cleaned ${_activeGps!.gpsTag}';
      }
    }

    final hasValue = widget.module.fields.any(
      (f) =>
          f.trim().toLowerCase() != 'no' &&
          (payload[f] ?? '').toString().trim().isNotEmpty,
    );
    if (!hasValue) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi setidaknya satu kolom sebelum menyimpan.'),
        ),
      );
      return;
    }

    final token = widget.controller.token;
    if (token == null) return;

    setState(() => _saving = true);
    try {
      final res = await widget.controller.api.savePokjaIVRecord(
        token,
        widget.module.key,
        payload,
      );

      if (_activeGps != null) {
        final returnedId = (res['record_id'] ??
                payload['record_id'] ??
                'local_${DateTime.now().millisecondsSinceEpoch}')
            .toString();
        String label = widget.module.shortTitle;
        for (final f in widget.module.fields) {
          if (f.trim().toLowerCase() == 'no') continue;
          final v = (payload[f] ?? '').toString().trim();
          if (v.isNotEmpty) {
            label = v;
            break;
          }
        }
        final summary = widget.module.fields
            .where((f) => f.trim().toLowerCase() != 'no')
            .take(3)
            .map((f) => (payload[f] ?? '').toString().trim())
            .where((v) => v.isNotEmpty)
            .join(' · ');

        await widget.controller.saveSurveyPin(
          SurveyPin(
            id: '${widget.module.key}::$returnedId',
            bookKey: widget.module.key,
            bookTitle: widget.module.shortTitle,
            recordId: returnedId,
            label: label,
            summary: summary,
            latitude: _activeGps!.latitude,
            longitude: _activeGps!.longitude,
            accuracyMeters: _activeGps!.accuracyMeters,
            updatedAt: DateTime.now(),
          ),
        );
      }

      await widget.controller.addLog(
        title: _isEditing
            ? 'Ubah Data ${widget.module.shortTitle}'
            : 'Tambah Data ${widget.module.shortTitle}',
        detail: _activeGps != null
            ? 'GPS: ${_activeGps!.formattedCoords}'
            : 'Tersimpan ke server Pokja IV',
        category: 'CRUD',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (res['message'] ?? 'Data berhasil disimpan.').toString(),
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final totalEditable = _editableFields.length;
    final filled = _filledCount;
    final progress = totalEditable == 0 ? 0.0 : (filled / totalEditable);
    final noField = widget.module.fields.cast<String?>().firstWhere(
          (f) => f != null && f.trim().toLowerCase() == 'no',
          orElse: () => null,
        );
    final noValue = noField != null ? (_controllers[noField]?.text ?? '') : '';

    return Scaffold(
      backgroundColor: HealthcareColors.background,
      bottomNavigationBar: _buildStickyBottomBar(filled, totalEditable),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Curved Modern Emerald Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(12, topPad + 10, 16, 20),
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
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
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
                              _isEditing
                                  ? 'Ubah ${widget.module.shortTitle}'
                                  : 'Tambah ${widget.module.shortTitle}',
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
                              widget.module.groupName,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Panduan Pengisian',
                        onPressed: () => setState(() => _showHint = !_showHint),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          foregroundColor: Colors.white,
                        ),
                        icon: Icon(
                          _showHint
                              ? Icons.info_rounded
                              : Icons.info_outline_rounded,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Bar progres kelengkapan formulir yang halus
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Kelengkapan Formulir',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                            Text(
                              '$filled / $totalEditable kolom terisi',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: progress),
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            builder: (_, val, _) => LinearProgressIndicator(
                              value: val,
                              minHeight: 6,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.22),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFB7F0DB),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Konten Form
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Panduan lipat-halus (collapsible)
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 220),
                  crossFadeState: _showHint
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: SafetyBanner(
                      title: 'Panduan ${widget.module.shortTitle}',
                      subtitle: widget.module.formContextHint,
                      tone: BannerTone.success,
                      icon: widget.module.icon,
                    ),
                  ),
                ),

                // Kartu GPS Aktif yang rapi & modern
                _buildModernGpsCard(),
                const SizedBox(height: 14),

                // Kartu Formulir Data Utama
                HealthcareCard(
                  radius: 26,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: HealthcareColors.pastelMint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              widget.module.icon,
                              color: HealthcareColors.primary,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Detail Data Administrasi',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: HealthcareColors.textPrimary,
                                  ),
                                ),
                                if (noField != null)
                                  Text(
                                    noValue.isNotEmpty
                                        ? 'Nomor Urut #$noValue'
                                        : 'Nomor urut dibuat otomatis saat disimpan',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: HealthcareColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(height: 1),
                      const SizedBox(height: 16),

                      for (final field in _editableFields) ...[
                        _buildSmoothField(field),
                        const SizedBox(height: 16),
                      ],
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyBottomBar(int filled, int total) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: const BoxDecoration(
        color: HealthcareColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x140F2922),
            blurRadius: 18,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing ? 'Mode Edit' : 'Catatan Baru',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: HealthcareColors.textSecondary,
                  ),
                ),
                Text(
                  '$filled dari $total terisi',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: HealthcareColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded, size: 19),
              label: Text(
                _isEditing ? 'Simpan Perubahan' : 'Simpan Data',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernGpsCard() {
    final gps = _activeGps;
    final hasKet = widget.module.fields
        .any((f) => f.trim().toLowerCase() == 'keterangan');

    return HealthcareCard(
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: gps != null
                      ? HealthcareColors.pastelMint
                      : HealthcareColors.pastelPeach,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: _capturingGps
                    ? const Padding(
                        padding: EdgeInsets.all(11),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: HealthcareColors.primary,
                        ),
                      )
                    : Icon(
                        gps != null
                            ? Icons.gps_fixed_rounded
                            : Icons.location_searching_rounded,
                        size: 20,
                        color: gps != null
                            ? HealthcareColors.primary
                            : const Color(0xFFB36216),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'GPS Lapangan',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: HealthcareColors.textPrimary,
                          ),
                        ),
                        if (gps != null) ...[
                          const SizedBox(width: 6),
                          HealthcarePillBadge(
                            text: gps.formattedAccuracy,
                            backgroundColor: HealthcareColors.pastelMint,
                            textColor: HealthcareColors.primaryDark,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _capturingGps
                          ? 'Mengunci posisi satelit GPS...'
                          : (gps != null
                              ? gps.formattedCoords
                              : (_gpsError ?? 'Ketuk Ambil untuk tandai lokasi')),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: _gpsError != null
                            ? HealthcareColors.alertFg
                            : HealthcareColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: _capturingGps ? null : _captureGpsNow,
                style: FilledButton.styleFrom(
                  backgroundColor: HealthcareColors.primarySoft,
                  foregroundColor: HealthcareColors.primaryDark,
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(
                  gps == null ? 'Ambil' : 'Perbarui',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (hasKet) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: HealthcareColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Sertakan tag [GPS] di Keterangan (sinkron cloud)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: HealthcareColors.textSecondary,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: _syncGpsToKeterangan,
                    activeTrackColor: HealthcareColors.primary,
                    onChanged: (v) {
                      setState(() => _syncGpsToKeterangan = v);
                      widget.controller.setSyncGpsTag(v);
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _softInputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: HealthcareColors.surfaceSubtle,
      prefixIcon: Icon(icon, size: 19, color: HealthcareColors.textSecondary),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: HealthcareColors.border, width: 0.8),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: HealthcareColors.primary,
          width: 1.6,
        ),
      ),
    );
  }

  Widget _fieldHeader(String label, bool isFilled) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7, left: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: HealthcareColors.textPrimary,
              ),
            ),
          ),
          if (isFilled)
            const Icon(
              Icons.check_circle_rounded,
              size: 15,
              color: HealthcareColors.primary,
            ),
        ],
      ),
    );
  }

  Widget _buildSmoothField(String field) {
    final low = field.trim().toLowerCase();
    final ctrl = _controllers[field]!;
    final icon = _iconForField(field);

    // Pemilih bulan modern 3x4 untuk Buku Program Kerja
    if (widget.module.key == 'program' && low == 'waktu pelaksanaan') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _fieldHeader(field, _selectedProgramMonths.isNotEmpty),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () {
                  setState(() {
                    if (_selectedProgramMonths.length ==
                        PokjaModule.programMonths.length) {
                      _selectedProgramMonths.clear();
                    } else {
                      _selectedProgramMonths.addAll(PokjaModule.programMonths);
                    }
                  });
                },
                child: Text(
                  _selectedProgramMonths.length ==
                          PokjaModule.programMonths.length
                      ? 'Bersihkan'
                      : 'Pilih Semua',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: PokjaModule.programMonths.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.55,
            ),
            itemBuilder: (_, idx) {
              final month = PokjaModule.programMonths[idx];
              final selected = _selectedProgramMonths.contains(month);
              return AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: selected
                      ? HealthcareColors.primary
                      : HealthcareColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? HealthcareColors.primary
                        : HealthcareColors.border,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    setState(() {
                      if (selected) {
                        _selectedProgramMonths.remove(month);
                      } else {
                        _selectedProgramMonths.add(month);
                      }
                    });
                  },
                  child: Center(
                    child: Text(
                      month.substring(0, 3),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? Colors.white
                            : HealthcareColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      );
    }

    final options = _dropdownOptions(field);
    if (options != null) {
      final current = options.contains(ctrl.text) ? ctrl.text : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldHeader(field, current != null),
          DropdownButtonFormField<String>(
            initialValue: current,
            decoration: _softInputDecoration(
              hint: 'Pilih ${field.toLowerCase()}',
              icon: icon,
            ),
            borderRadius: BorderRadius.circular(18),
            items: [
              for (final opt in options)
                DropdownMenuItem(value: opt, child: Text(opt)),
            ],
            onChanged: (val) => setState(() => ctrl.text = val ?? ''),
          ),
        ],
      );
    }

    if (_isDateField(field)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldHeader(field, ctrl.text.trim().isNotEmpty),
          TextFormField(
            controller: ctrl,
            readOnly: true,
            onTap: () => _pickDate(ctrl),
            decoration: _softInputDecoration(
              hint: 'Ketuk untuk pilih tanggal',
              icon: icon,
              suffixIcon: ctrl.text.isNotEmpty
                  ? IconButton(
                      onPressed: () => setState(() => ctrl.clear()),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : const Icon(Icons.chevron_right_rounded, size: 20),
            ),
          ),
        ],
      );
    }

    if (_isMultilineField(field)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldHeader(field, ctrl.text.trim().isNotEmpty),
          TextFormField(
            controller: ctrl,
            minLines: 2,
            maxLines: 4,
            decoration: _softInputDecoration(
              hint: 'Tulis ${field.toLowerCase()}...',
              icon: icon,
            ),
          ),
        ],
      );
    }

    final numeric = _isNumericField(field);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldHeader(field, ctrl.text.trim().isNotEmpty),
        TextFormField(
          controller: ctrl,
          keyboardType: numeric ? TextInputType.number : TextInputType.text,
          decoration: _softInputDecoration(
            hint: numeric ? 'Masukkan angka (misal: 0)' : 'Isi ${field.toLowerCase()}...',
            icon: icon,
          ),
        ),
      ],
    );
  }
}
