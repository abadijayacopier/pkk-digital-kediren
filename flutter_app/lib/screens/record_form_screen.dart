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
  GpsSnapshot? _activeGps;
  String? _gpsError;

  bool get _isEditing =>
      widget.existingRecord != null &&
      (widget.existingRecord!['record_id'] ?? '').toString().isNotEmpty;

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
      _controllers[field] = TextEditingController(text: val);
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
    return RegExp(r'^(tanggal|tgl)(\s|$)', caseSensitive: false).hasMatch(label) ||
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
    if (low.contains('status (hamil')) return const ['Hamil', 'Melahirkan', 'Nifas'];
    if (low.contains('bpjs (punya/tidak')) return const ['Punya', 'Tidak'];
    if (low.contains('akta ada/tidak')) return const ['Ada', 'Tidak'];
    if (low == 'bulan') return PokjaModule.programMonths;
    return null;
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

    // Opsional: sisipkan tag [GPS: lat, lng] ke kolom Keterangan bila diaktifkan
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

      // Simpan titik GPS ke Survei Maps lokal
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? 'Ubah ${widget.module.shortTitle}'
              : 'Tambah ${widget.module.shortTitle}',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          // Panduan konteks buku
          SafetyBanner(
            title: widget.module.title,
            subtitle: widget.module.formContextHint,
            tone: BannerTone.success,
            icon: widget.module.icon,
          ),
          const SizedBox(height: 12),

          // Kartu GPS Aktif
          _buildGpsCard(),
          const SizedBox(height: 14),

          // Kartu Form Dinamis
          HealthcareCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Formulir Data Administrasi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: HealthcareColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                for (final field in widget.module.fields) ...[
                  _buildFieldWidget(field),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 6),
                FilledButton.icon(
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
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isEditing ? 'Simpan Perubahan' : 'Simpan Data',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGpsCard() {
    final gps = _activeGps;
    return HealthcareCard(
      color: HealthcareColors.surface,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: gps != null
                      ? HealthcareColors.primarySoft
                      : HealthcareColors.warningBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  gps != null
                      ? Icons.gps_fixed_rounded
                      : Icons.gps_not_fixed_rounded,
                  size: 19,
                  color: gps != null
                      ? HealthcareColors.primaryDark
                      : HealthcareColors.warningFg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GPS Lapangan Aktif',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: HealthcareColors.textPrimary,
                      ),
                    ),
                    Text(
                      _capturingGps
                          ? 'Mengunci koordinat GPS perangkat...'
                          : (gps != null
                              ? '${gps.formattedCoords} (${gps.formattedAccuracy})'
                              : (_gpsError ?? 'Koordinat belum diambil')),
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
              OutlinedButton.icon(
                onPressed: _capturingGps ? null : _captureGpsNow,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: _capturingGps
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded, size: 16),
                label: Text(gps == null ? 'Ambil' : 'Perbarui'),
              ),
            ],
          ),
          if (widget.module.fields
              .any((f) => f.trim().toLowerCase() == 'keterangan')) ...[
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              value: _syncGpsToKeterangan,
              onChanged: (v) {
                setState(() => _syncGpsToKeterangan = v);
                widget.controller.setSyncGpsTag(v);
              },
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeTrackColor: HealthcareColors.primary,
              title: const Text(
                'Sertakan tag [GPS] di kolom Keterangan (sinkron Google Sheets)',
                style: TextStyle(
                  fontSize: 12,
                  color: HealthcareColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFieldWidget(String field) {
    final low = field.trim().toLowerCase();
    final ctrl = _controllers[field]!;

    if (low == 'no') {
      return TextFormField(
        readOnly: true,
        initialValue: ctrl.text.isNotEmpty ? ctrl.text : 'Otomatis saat disimpan',
        decoration: InputDecoration(
          labelText: field,
          fillColor: HealthcareColors.surfaceSubtle,
          helperText: 'Nomor urut dibuat otomatis oleh sistem.',
        ),
      );
    }

    if (widget.module.key == 'program' && low == 'waktu pelaksanaan') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: HealthcareColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: PokjaModule.programMonths.map((month) {
              final selected = _selectedProgramMonths.contains(month);
              return FilterChip(
                label: Text(month),
                selected: selected,
                selectedColor: HealthcareColors.primarySoft,
                checkmarkColor: HealthcareColors.primaryDark,
                onSelected: (v) {
                  setState(() {
                    if (v) {
                      _selectedProgramMonths.add(month);
                    } else {
                      _selectedProgramMonths.remove(month);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pilih satu atau beberapa bulan pelaksanaan.',
            style: TextStyle(fontSize: 11.5, color: HealthcareColors.textMuted),
          ),
        ],
      );
    }

    final options = _dropdownOptions(field);
    if (options != null) {
      final current = options.contains(ctrl.text) ? ctrl.text : null;
      return DropdownButtonFormField<String>(
        initialValue: current,
        decoration: InputDecoration(labelText: field),
        items: [
          for (final opt in options)
            DropdownMenuItem(value: opt, child: Text(opt)),
        ],
        onChanged: (val) => setState(() => ctrl.text = val ?? ''),
      );
    }

    if (_isDateField(field)) {
      return TextFormField(
        controller: ctrl,
        readOnly: true,
        onTap: () => _pickDate(ctrl),
        decoration: InputDecoration(
          labelText: field,
          hintText: 'Pilih tanggal (YYYY-MM-DD)',
          suffixIcon: IconButton(
            onPressed: () => _pickDate(ctrl),
            icon: const Icon(Icons.calendar_today_outlined, size: 19),
          ),
        ),
      );
    }

    if (_isMultilineField(field)) {
      return TextFormField(
        controller: ctrl,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(
          labelText: field,
          hintText: 'Isi ${field.toLowerCase()}...',
          alignLabelWithHint: true,
        ),
      );
    }

    final numeric = _isNumericField(field);
    return TextFormField(
      controller: ctrl,
      keyboardType: numeric ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: field,
        hintText: numeric ? 'Masukkan angka' : 'Isi ${field.toLowerCase()}...',
        helperText: numeric
            ? 'Masukkan angka saja. Jika tidak ada, isi 0 atau biarkan kosong.'
            : null,
      ),
    );
  }
}
