import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../models/pokja_module.dart';
import '../models/village_profile.dart';
import '../theme/healthcare_theme.dart';
import 'healthcare_widgets.dart';

String buildRecordQrPayload({
  required PokjaModule book,
  required Map<String, dynamic> record,
  required String primaryTitle,
  SurveyPin? pin,
}) {
  final payload = <String, dynamic>{
    'app': 'pkk-digital-kediren',
    'book': book.key,
    'title': book.shortTitle,
    'id': (record['record_id'] ?? '').toString(),
    'label': primaryTitle,
    if (pin != null) 'lat': double.parse(pin.latitude.toStringAsFixed(6)),
    if (pin != null) 'lng': double.parse(pin.longitude.toStringAsFixed(6)),
  };
  return jsonEncode(payload);
}

Future<void> showRecordQrDialog({
  required BuildContext context,
  required PokjaModule book,
  required Map<String, dynamic> record,
  required String primaryTitle,
  SurveyPin? pin,
  VoidCallback? onOpenMap,
}) {
  final qrPayload = buildRecordQrPayload(
    book: book,
    record: record,
    primaryTitle: primaryTitle,
    pin: pin,
  );
  final recordId = (record['record_id'] ?? '-').toString();

  final summaryLines = <String>[
    'PKK Digital Desa Kediren — ${book.title}',
    'Data: $primaryTitle',
    'ID Catatan: $recordId',
    if (pin != null) 'GPS: ${pin.coordText}',
    for (final f in book.fields.take(6))
      if ((record[f] ?? '').toString().trim().isNotEmpty)
        '$f: ${record[f]}',
  ].join('\n');

  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: HealthcareColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HealthcarePillBadge(
                          text: book.shortTitle,
                          icon: Icons.qr_code_2_rounded,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          primaryTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: HealthcareColors.textPrimary,
                          ),
                        ),
                        Text(
                          'ID: $recordId',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: HealthcareColors.textMuted,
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
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: HealthcareColors.border, width: 1.5),
                ),
                child: QrImageView(
                  data: qrPayload,
                  version: QrVersions.auto,
                  size: 210,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: HealthcareColors.primaryDark,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: HealthcareColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (pin != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SafetyBanner(
                    title: 'Lokasi GPS Tersemat',
                    subtitle: pin.coordText,
                    tone: BannerTone.success,
                    icon: Icons.location_on_outlined,
                    trailing: onOpenMap != null
                        ? TextButton(
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              onOpenMap();
                            },
                            child: const Text('Peta'),
                          )
                        : null,
                  ),
                ),
              const Text(
                'Pindai QR ini menggunakan fitur Scan QR di aplikasi PKK Digital untuk membuka langsung catatan administrasi terkait.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: HealthcareColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: summaryLines));
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Ringkasan data & QR disalin.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: const Text('Salin'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Share.share(summaryLines),
                      icon: const Icon(Icons.share_outlined, size: 17),
                      label: const Text('Bagikan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}


