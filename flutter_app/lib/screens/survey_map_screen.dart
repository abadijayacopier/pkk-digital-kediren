import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../models/pokja_module.dart';
import '../models/village_profile.dart';
import '../services/gps_service.dart';
import '../state/app_controller.dart';
import '../theme/healthcare_theme.dart';
import '../widgets/healthcare_widgets.dart';
import 'record_form_screen.dart';

class SurveyMapScreen extends StatefulWidget {
  final AppController controller;
  final SurveyPin? focusPin;
  final void Function(PokjaModule module, {String? recordId}) onOpenModule;

  const SurveyMapScreen({
    super.key,
    required this.controller,
    required this.onOpenModule,
    this.focusPin,
  });

  @override
  State<SurveyMapScreen> createState() => _SurveyMapScreenState();
}

class _SurveyMapScreenState extends State<SurveyMapScreen> {
  final MapController _mapController = MapController();
  bool _satelliteMode = false;
  bool _locating = false;
  String _selectedBookKey = '';
  LatLng? _pickedPoint;

  @override
  void initState() {
    super.initState();
    if (widget.focusPin != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(
          LatLng(widget.focusPin!.latitude, widget.focusPin!.longitude),
          17,
        );
      });
    }
  }

  @override
  void didUpdateWidget(covariant SurveyMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusPin != null &&
        widget.focusPin?.id != oldWidget.focusPin?.id) {
      _mapController.move(
        LatLng(widget.focusPin!.latitude, widget.focusPin!.longitude),
        17,
      );
    }
  }

  Future<void> _locateMe() async {
    setState(() => _locating = true);
    try {
      final snap = await widget.controller.captureGps();
      if (!mounted) return;
      _mapController.move(LatLng(snap.latitude, snap.longitude), 17);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lokasi ditemukan: ${snap.formattedCoords} (${snap.formattedAccuracy})',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _addSurveyAtPoint(LatLng point, {double accuracy = 0}) async {
    final mods = widget.controller.modules;
    if (mods.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daftar buku Pokja IV belum dimuat.')),
      );
      return;
    }

    final chosen = await showModalBottomSheet<PokjaModule>(
      context: context,
      backgroundColor: HealthcareColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Buku untuk Data Survei',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: HealthcareColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Koordinat: ${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: HealthcareColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: mods.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final m = mods[i];
                    return ListTile(
                      leading: Icon(m.icon, color: HealthcareColors.primary),
                      title: Text(
                        m.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        m.groupName,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(ctx).pop(m),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (chosen == null || !mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RecordFormScreen(
          controller: widget.controller,
          module: chosen,
          initialGps: GpsSnapshot(
            latitude: point.latitude,
            longitude: point.longitude,
            accuracyMeters: accuracy,
            capturedAt: DateTime.now(),
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(() => _pickedPoint = null);
      await widget.controller.refreshDashboard();
    }
  }

  void _showPinDetail(SurveyPin pin) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: HealthcareColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HealthcarePillBadge(
                text: pin.bookTitle,
                icon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 10),
              Text(
                pin.label,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: HealthcareColors.textPrimary,
                ),
              ),
              if (pin.summary.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  pin.summary,
                  style: const TextStyle(
                    fontSize: 13,
                    color: HealthcareColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: HealthcareColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: HealthcareColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.gps_fixed_rounded,
                      size: 18,
                      color: HealthcareColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pin.coordText,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final uri = Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${pin.latitude},${pin.longitude}',
                        );
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      icon: const Icon(Icons.directions_outlined, size: 18),
                      label: const Text('Arahkan Peta'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        final match = widget.controller.modules
                            .where((m) => m.key == pin.bookKey);
                        if (match.isNotEmpty) {
                          widget.onOpenModule(
                            match.first,
                            recordId: pin.recordId,
                          );
                        }
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Buka Data'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allPins = widget.controller.surveyPins;
    final pins = _selectedBookKey.isEmpty
        ? allPins
        : allPins.where((p) => p.bookKey == _selectedBookKey).toList();
    final lastGps = widget.controller.lastGps;

    final initialCenter = widget.focusPin != null
        ? LatLng(widget.focusPin!.latitude, widget.focusPin!.longitude)
        : (lastGps != null
            ? LatLng(lastGps.latitude, lastGps.longitude)
            : const LatLng(
                AppConfig.defaultLatitude,
                AppConfig.defaultLongitude,
              ));

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: 15,
            onLongPress: (_, latLng) {
              setState(() => _pickedPoint = latLng);
              _addSurveyAtPoint(latLng);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: _satelliteMode
                  ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                  : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: AppConfig.packageId,
            ),
            MarkerLayer(
              markers: [
                if (lastGps != null)
                  Marker(
                    point: LatLng(lastGps.latitude, lastGps.longitude),
                    width: 44,
                    height: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: HealthcareColors.primary.withValues(alpha: 0.22),
                        border: Border.all(
                          color: Colors.white,
                          width: 2.5,
                        ),
                      ),
                      child: const Center(
                        child: CircleAvatar(
                          radius: 7,
                          backgroundColor: HealthcareColors.primary,
                        ),
                      ),
                    ),
                  ),
                if (_pickedPoint != null)
                  Marker(
                    point: _pickedPoint!,
                    width: 44,
                    height: 44,
                    child: const Icon(
                      Icons.add_location_alt_rounded,
                      color: HealthcareColors.alertFg,
                      size: 38,
                    ),
                  ),
                for (final pin in pins)
                  Marker(
                    point: LatLng(pin.latitude, pin.longitude),
                    width: 44,
                    height: 44,
                    child: GestureDetector(
                      onTap: () => _showPinDetail(pin),
                      child: Container(
                        decoration: BoxDecoration(
                          color: HealthcareColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),

        // Top floating header card
        Positioned(
          top: MediaQuery.of(context).padding.top + 12,
          left: 14,
          right: 14,
          child: HealthcareCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.map_rounded,
                      color: HealthcareColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Survei Maps · ${widget.controller.villageProfile.namaDesa}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: HealthcareColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${pins.length} titik survei · Tekan lama peta untuk tambah titik',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: HealthcareColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: _satelliteMode ? 'Peta Jalan' : 'Mode Satelit',
                      style: IconButton.styleFrom(
                        backgroundColor: HealthcareColors.primarySoft,
                        foregroundColor: HealthcareColors.primaryDark,
                      ),
                      onPressed: () =>
                          setState(() => _satelliteMode = !_satelliteMode),
                      icon: Icon(
                        _satelliteMode
                            ? Icons.map_outlined
                            : Icons.satellite_alt_outlined,
                        size: 19,
                      ),
                    ),
                  ],
                ),
                if (widget.controller.modules.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 32,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text('Semua (${allPins.length})'),
                            selected: _selectedBookKey.isEmpty,
                            onSelected: (_) =>
                                setState(() => _selectedBookKey = ''),
                          ),
                        ),
                        for (final m in widget.controller.modules)
                          if (allPins.any((p) => p.bookKey == m.key))
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(m.shortTitle),
                                selected: _selectedBookKey == m.key,
                                onSelected: (_) =>
                                    setState(() => _selectedBookKey = m.key),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Bottom controls (Locate Me + Tambah Survei di Lokasi GPS Saya)
        Positioned(
          right: 16,
          bottom: 18,
          left: 16,
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    try {
                      final snap = widget.controller.lastGps ??
                          await widget.controller.captureGps();
                      if (!mounted) return;
                      await _addSurveyAtPoint(
                        LatLng(snap.latitude, snap.longitude),
                        accuracy: snap.accuracyMeters,
                      );
                    } catch (e) {
                      if (!mounted) return;
                      await _addSurveyAtPoint(_mapController.camera.center);
                    }
                  },
                  icon: const Icon(Icons.add_location_alt_outlined, size: 19),
                  label: const Text('Tambah Survei di Lokasi Ini'),
                ),
              ),
              const SizedBox(width: 10),
              FloatingActionButton(
                heroTag: 'locate_me_fab',
                backgroundColor: HealthcareColors.surface,
                foregroundColor: HealthcareColors.primary,
                onPressed: _locating ? null : _locateMe,
                child: _locating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
