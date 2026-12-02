import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../models/pokja_module.dart';
import '../models/village_profile.dart';

/// Layanan cetak & ekspor PDF dengan layout HTML+CSS F4 Folio (330mm x 215mm)
/// yang dibuat 100% setara dengan `buildSourceStyleTable` dan `buildPrintSection`
/// pada aplikasi web `index.html`.
class PrintExportService {
  static String _esc(dynamic value) {
    return (value ?? '')
        .toString()
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  static List<String> getProgramMonths(dynamic value) {
    final raw = (value ?? '').toString().trim();
    if (raw.isEmpty) return [];
    final result = <String>[];
    for (var i = 0; i < PokjaModule.programMonths.length; i++) {
      final m = PokjaModule.programMonths[i];
      final num1 = '${i + 1}';
      final num2 = '0${i + 1}';
      final re = RegExp('(^|[^a-z])($m|$num1|$num2)([^a-z]|\$)', caseSensitive: false);
      if (re.hasMatch(raw)) {
        result.add(m);
      }
    }
    return result;
  }

  static List<Map<String, dynamic>> orderRowsByNo(
    List<Map<String, dynamic>> rows,
    PokjaModule book,
  ) {
    final noField = book.fields.cast<String?>().firstWhere(
          (f) => f != null && f.trim().toLowerCase() == 'no',
          orElse: () => null,
        );
    final copy = List<Map<String, dynamic>>.from(rows);
    if (noField == null) return copy;

    copy.sort((a, b) {
      final av = (a[noField] ?? '').toString().trim();
      final bv = (b[noField] ?? '').toString().trim();
      final an = num.tryParse(av);
      final bn = num.tryParse(bv);
      if (av.isNotEmpty && bv.isNotEmpty && an != null && bn != null) {
        return an.compareTo(bn);
      }
      return av.toLowerCase().compareTo(bv.toLowerCase());
    });
    return copy;
  }

  static String buildSourceStyleTable(
    String key,
    List<String> fields,
    List<Map<String, dynamic>> rows,
  ) {
    String buildBody(List<Map<String, dynamic>> items) => items
        .map((r) => '<tr>${fields.map((f) => '<td>${_esc(r[f])}</td>').join()}</tr>')
        .join();

    String buildBlanks(int count) => List.generate(
          count > 0 ? count : 0,
          (_) => '<tr class="blank-row">${fields.map((_) => '<td>&nbsp;</td>').join()}</tr>',
        ).join();

    if (key == 'kesehatan_bayi') {
      const top = '<tr>'
          '<th rowspan="2">No</th><th rowspan="2">Nama Ibu</th><th rowspan="2">Nama Suami</th>'
          '<th rowspan="2">Alamat</th><th rowspan="2">Nama Bayi</th>'
          '<th colspan="2">Jenis Kelamin</th><th rowspan="2">Tanggal Lahir</th>'
          '<th colspan="2">Akta</th><th rowspan="2">Tanggal Meninggal</th><th rowspan="2">Sebab Meninggal</th>'
          '</tr>';
      const second = '<tr><th>L</th><th>P</th><th>Ada</th><th>Tidak</th></tr>';
      return '<table class="print-table bayi-table"><thead>$top$second</thead>'
          '<tbody>${buildBody(rows)}${buildBlanks(17 - rows.length)}</tbody></table>';
    }

    if (key == 'posyandu_ilp') {
      const top = '<tr><th rowspan="3">No</th><th rowspan="3">Nama Kegiatan / Jenis Layanan</th>'
          '<th rowspan="3">Waktu Pelaksanaan</th><th colspan="14">Jumlah Pengunjung</th>'
          '<th rowspan="3">Hasil Kegiatan</th></tr>';
      const second = '<tr><th rowspan="2">Bayi</th><th rowspan="2">Balita</th>'
          '<th colspan="2">Anak Pra Sekolah</th><th colspan="2">Remaja</th>'
          '<th rowspan="2">Bumil</th><th rowspan="2">Bulin</th><th rowspan="2">Bufas</th>'
          '<th rowspan="2">Buteki</th><th colspan="2">Dewasa</th><th colspan="2">Lansia</th></tr>';
      const third =
          '<tr><th>L</th><th>P</th><th>L</th><th>P</th><th>L</th><th>P</th><th>L</th><th>P</th></tr>';
      return '<table class="print-table posyandu-table"><thead>$top$second$third</thead>'
          '<tbody>${buildBody(rows)}${buildBlanks(17 - rows.length)}</tbody></table>';
    }

    if (key == 'pemeriksaan_gratis') {
      const top = '<tr><th rowspan="2">No</th><th rowspan="2">RT/RW/Dusun</th>'
          '<th rowspan="2">Tanggal Pelaksanaan</th><th colspan="6">Jumlah Yang Diperiksa</th>'
          '<th rowspan="2">Jumlah Penderita TBC</th><th rowspan="2">Keterangan</th></tr>';
      const second =
          '<tr><th>BBL</th><th>Balita</th><th>Apras</th><th>Anak Sekolah dan Remaja</th><th>Dewasa</th><th>Lansia</th></tr>';
      return '<table class="print-table pemeriksaan-table"><thead>$top$second</thead>'
          '<tbody>${buildBody(rows)}${buildBlanks(17 - rows.length)}</tbody></table>';
    }

    if (key == 'kader') {
      const colWidths = ['4%', '24%', '20%', '8%', '8%', '8%', '8%', '10%', '10%'];
      const top =
          '<tr><th rowspan="3">No</th><th rowspan="3">Nama Kader</th><th colspan="6">JENIS KADER</th><th rowspan="3">Keterangan</th></tr>';
      const second =
          '<tr><th rowspan="2">KADER KESEHATAN</th><th colspan="5">YANG ADA</th></tr>';
      const third =
          '<tr><th>GIZI</th><th>KESLING</th><th>PHBS</th><th>KB</th><th>LAIN-LAIN</th></tr>';
      final totalCells =
          fields.length > 2 ? List.filled(fields.length - 2, '<td></td>').join() : '';
      final total = '<tr class="total-row"><td></td><td><b>TOTAL</b></td>$totalCells</tr>';
      return '<table class="print-table kader-table">'
          '<colgroup>${colWidths.map((w) => '<col style="width:$w">').join()}</colgroup>'
          '<thead>$top$second$third</thead>'
          '<tbody>${buildBody(rows)}${buildBlanks(17 - rows.length)}$total</tbody></table>';
    }

    if (key == 'imunisasi') {
      const doseLabels = ['I', 'II', 'III', 'I', 'II', 'III', 'IV'];
      const top =
          '<tr><th rowspan="4">No</th><th rowspan="4">RT / RW</th><th colspan="22">IMUNISASI DASAR LENGKAP</th></tr>';
      const second =
          '<tr><th colspan="2" rowspan="3">Hepatitis B</th><th colspan="2" rowspan="3">BCG</th>'
          '<th colspan="6">DPT-HB-HIB</th><th colspan="8">POLIO</th>'
          '<th colspan="2" rowspan="3">POLIO<br>SUNTIK</th><th colspan="2" rowspan="3">CAMPAK<br>AKHIR</th></tr>';
      final third =
          '<tr>${doseLabels.map((d) => '<th colspan="2">$d</th>').join()}</tr>';
      final fourth =
          '<tr>${doseLabels.map((_) => '<th>L</th><th>P</th>').join()}</tr>';
      final sumCells = List.generate(fields.length, (i) {
        if (i == 0) return '<td>&nbsp;</td>';
        if (i == 1) return '<td><b>JUMLAH</b></td>';
        final name = fields[i];
        num total = 0;
        for (final r in rows) {
          final parsed =
              num.tryParse((r[name] ?? '').toString().replaceAll(',', '.')) ?? 0;
          total += parsed;
        }
        return '<td>${total == 0 ? '' : (total % 1 == 0 ? total.toInt() : total)}</td>';
      }).join();
      final colgroup = List.generate(
        fields.length,
        (i) => '<col style="width:${i == 0 ? '2.2%' : (i == 1 ? '8%' : '4%')}">',
      ).join();
      return '<table class="print-table imunisasi-table">'
          '<colgroup>$colgroup</colgroup>'
          '<thead>$top$second$third$fourth</thead>'
          '<tbody>${buildBody(rows)}${buildBlanks(17 - rows.length)}</tbody>'
          '<tfoot><tr>$sumCells</tr></tfoot></table>';
    }

    if (key == 'penyuluhan') {
      const widths = ['4%', '33%', '17%', '24%', '9%', '6.5%', '6.5%'];
      final colgroup =
          '<colgroup>${widths.map((w) => '<col style="width:$w">').join()}</colgroup>';
      const top = '<tr>'
          '<th rowspan="2">No</th>'
          '<th rowspan="2">Nama Kegiatan</th>'
          '<th rowspan="2">Waktu Pelaksanaan</th>'
          '<th rowspan="2">Sasaran</th>'
          '<th rowspan="2">Jumlah Peserta</th>'
          '<th colspan="2">JUMLAH KADER YANG HADIR</th>'
          '</tr>';
      const second = '<tr><th>L</th><th>P</th></tr>';
      return '<table class="print-table penyuluhan-table">$colgroup'
          '<thead>$top$second</thead>'
          '<tbody>${buildBody(rows)}${buildBlanks(17 - rows.length)}</tbody></table>';
    }

    final groups = <String, List<(String, List<String>)>>{
      'kegiatan': [
        ('Kegiatan', ['Tanggal', 'Tempat', 'Uraian']),
      ],
      'lingkungan': [
        (
          'Jumlah Rumah Memiliki',
          ['Rumah Memiliki Jamban', 'Rumah Memiliki SPAL', 'Rumah Memiliki TPS'],
        ),
        (
          'Jumlah Rumah Yang Menggunakan',
          [
            'Menggunakan PDAM',
            'Menggunakan Sumur',
            'Menggunakan Lain-lain (Sungai)',
            'Menggunakan MCK',
          ],
        ),
      ],
      'perencanaan_sehat': [
        (
          'Akseptor MKJP',
          ['Akseptor MOP', 'Akseptor MOW', 'Akseptor IUD', 'Akseptor Implant'],
        ),
        (
          'Akseptor Non MKJP',
          [
            'Akseptor Suntik',
            'Akseptor Pil',
            'Akseptor Kondom',
            'Akseptor Lain-lain',
          ],
        ),
      ],
      'tabungan': [
        ('Tabungan', ['Tabungan Bank', 'Tabungan Perhiasan', 'Tabungan Ternak']),
      ],
      'jaminan_kesehatan': [
        ('Jenis Asuransi', ['BPJS Non PBI', 'BPJS PBI', 'Swasta']),
      ],
    };

    final defs = groups[key] ?? const [];
    final grouped = <String, String>{};
    for (final (name, cols) in defs) {
      for (final f in cols) {
        if (fields.contains(f)) grouped[f] = name;
      }
    }

    String head;
    if (grouped.isEmpty) {
      head = '<tr>${fields.map((f) => '<th>${_esc(f)}</th>').join()}</tr>';
    } else {
      final seen = <String>{};
      final topCols = <String>[];
      for (final f in fields) {
        final g = grouped[f];
        if (g == null) {
          topCols.add('<th rowspan="2">${_esc(f)}</th>');
          continue;
        }
        if (seen.contains(g)) continue;
        seen.add(g);
        final count = fields.where((x) => grouped[x] == g).length;
        topCols.add('<th colspan="$count">${_esc(g)}</th>');
      }
      final secondCols =
          fields.where(grouped.containsKey).map((f) => '<th>${_esc(f)}</th>').join();
      head = '<tr>${topCols.join()}</tr><tr>$secondCols</tr>';
    }

    final body = '${buildBody(rows)}${buildBlanks(17 - rows.length)}';
    if (key == 'kegiatan') {
      const widths = {
        'No': '5%',
        'Nama': '17%',
        'Jabatan': '13%',
        'Tanggal': '12%',
        'Tempat': '13%',
        'Uraian': '28%',
        'Keterangan': '12%',
      };
      final colgroup =
          '<colgroup>${fields.map((f) => '<col style="width:${widths[f] ?? 'auto'}">').join()}</colgroup>';
      return '<table class="print-table kegiatan-table">$colgroup<thead>$head</thead><tbody>$body</tbody></table>';
    }
    return '<table class="print-table"><thead>$head</thead><tbody>$body</tbody></table>';
  }

  static String buildPrintSection({
    required PokjaModule book,
    required List<Map<String, dynamic>> rows,
    required VillageProfile village,
    required bool includeSignature,
    String mode = 'asli',
  }) {
    final isProgram = book.key == 'program';
    final noField = book.fields.cast<String?>().firstWhere(
          (f) => f != null && f.trim().toLowerCase() == 'no',
          orElse: () => null,
        );

    final ordered = orderRowsByNo(rows, book);
    final printRows = noField != null
        ? List.generate(ordered.length, (i) {
            final copy = Map<String, dynamic>.from(ordered[i]);
            copy[noField] = i + 1;
            return copy;
          })
        : ordered;

    final signature = '''
<div class="print-signatures">
  <div>Mengetahui<br>Ketua TP PKK ${_esc(village.namaDesa)}<br><br><b>${_esc(village.ketuaTpPkk)}</b></div>
  <div>${_esc(village.shortVillageName)}, ____________________<br>Ketua POKJA IV<br><br><b>${_esc(village.ketuaPokjaIv)}</b></div>
</div>''';

    final title = _esc(book.title.toUpperCase());
    final sub = _esc(village.printSubHeader);
    final tahunText = village.tahunAnggaran.trim().isNotEmpty
        ? _esc(village.tahunAnggaran.trim())
        : '____________________';

    String table;
    if (isProgram) {
      String findField(String target) => book.fields.firstWhere(
            (f) => f.trim().toLowerCase() == target.toLowerCase(),
            orElse: () => target,
          );
      final monthField = findField('Waktu Pelaksanaan');
      final kNo = findField('No');
      final kPokok = findField('Program Pokok PKK');
      final kPokja = findField('Program Pokja IV');
      final kKegiatan = findField('Kegiatan');
      final kSasaran = findField('Sasaran');
      final kLokasi = findField('Lokasi');
      final kMitra = findField('Mitra');
      final kIndikator = findField('Indikator Keberhasilan');
      final kKet = findField('Keterangan');

      final programRows = printRows.map((r) {
        final months = getProgramMonths(r[monthField]);
        final monthCells = PokjaModule.programMonths
            .map((m) => '<td class="month-cell">${months.contains(m) ? '✓' : ''}</td>')
            .join();
        return '<tr>'
            '<td>${_esc(r[kNo])}</td>'
            '<td>${_esc(r[kPokok])}</td>'
            '<td>${_esc(r[kPokja])}</td>'
            '<td>${_esc(r[kKegiatan])}</td>'
            '<td>${_esc(r[kSasaran])}</td>'
            '<td>${_esc(r[kLokasi])}</td>'
            '$monthCells'
            '<td>${_esc(r[kMitra])}</td>'
            '<td>${_esc(r[kIndikator])}</td>'
            '<td>${_esc(r[kKet])}</td>'
            '</tr>';
      }).join();

      final blankCount = 17 - printRows.length;
      final blanks = List.generate(
        blankCount > 0 ? blankCount : 0,
        (_) => '<tr class="blank-row">${List.filled(21, '<td>&nbsp;</td>').join()}</tr>',
      ).join();

      final monthHeaders = List.generate(
        PokjaModule.programMonths.length,
        (i) => '<th>${i + 1}</th>',
      ).join();

      table = '''
<table class="program-table">
  <colgroup>
    <col class="c-no"><col class="c-pokok"><col class="c-pokja"><col class="c-kegiatan">
    <col class="c-sasaran"><col class="c-lokasi">
    ${List.filled(12, '<col class="c-month">').join()}
    <col class="c-mitra"><col class="c-indikator"><col class="c-ket">
  </colgroup>
  <thead>
    <tr>
      <th rowspan="2">No</th>
      <th rowspan="2">Program<br>Pokok PKK</th>
      <th rowspan="2">Program<br>Pokja IV</th>
      <th rowspan="2">Kegiatan</th>
      <th rowspan="2">Sasaran</th>
      <th rowspan="2">Lokasi</th>
      <th colspan="12">Waktu Pelaksanaan</th>
      <th rowspan="2">Mitra</th>
      <th rowspan="2">Indikator<br>Keberhasilan</th>
      <th rowspan="2">Keterangan</th>
    </tr>
    <tr>$monthHeaders</tr>
  </thead>
  <tbody>$programRows$blanks</tbody>
</table>''';
    } else {
      table = buildSourceStyleTable(book.key, book.fields, printRows);
    }

    final modernClass = mode == 'modern' ? ' modern-mode' : '';
    return '<section class="print-wrap$modernClass">'
        '<h2 class="print-title">${isProgram ? 'BUKU PROGRAM KERJA' : title}</h2>'
        '<p class="print-sub">$sub</p>'
        '<p class="print-date">Tahun: $tahunText</p>'
        '$table'
        '${includeSignature ? signature : ''}'
        '</section>';
  }

  static String wrapDocumentHtml({
    required List<String> sections,
    required String title,
    required PrinterConfig printerConfig,
  }) {
    final isA4 = printerConfig.paperSize.toUpperCase() == 'A4';
    final pageSizeCss = isA4 ? '297mm 210mm' : '330mm 215mm';

    return '''
<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<title>${_esc(title)}</title>
<style>
@page { size: $pageSizeCss; margin: 8mm 9mm; }
* { box-sizing: border-box; }
body { font: 10px Arial, sans-serif; color: #111; margin: 0; }
.print-wrap { width: 100%; }
.print-wrap + .print-wrap { break-before: page; page-break-before: always; }
.print-title { text-align: left; font-size: 16px; font-weight: 700; line-height: 1.2; margin: 0 0 5px; }
.print-sub { text-align: left; font-size: 12px; font-weight: 600; margin: 0 0 9px; }
.print-date { text-align: right; font-size: 11px; margin: 0 0 6px; }
.modern-mode .print-title { color: #1A4B3A; }
.modern-mode .print-table th, .modern-mode .program-table th { background: #DCEEE7; color: #162622; }
.print-table { border-collapse: collapse; width: 100%; table-layout: auto; word-break: normal; }
.print-table th:first-child, .print-table td:first-child { width: 7mm; min-width: 7mm; max-width: 7mm; padding-left: 1px; padding-right: 1px; }
.print-table thead th { min-height: 9mm; vertical-align: middle; white-space: normal; }
.print-table tbody tr { height: 7mm; min-height: 7mm; }
.print-table th, .print-table td { border: 1px solid #222; padding: 4px 3px; font-size: 11px; line-height: 1.2; vertical-align: middle; overflow-wrap: anywhere; }
.print-table th { text-align: center; background: #f1f5f9; font-weight: 700; }
.print-table tbody td { height: 7mm; min-height: 7mm; padding-top: 1px; padding-bottom: 1px; }
.print-table .blank-row td { height: 7mm; padding: 3px; }
.kegiatan-table th, .kegiatan-table td { padding: 5px 4px; font-size: 11px; }
.kegiatan-table thead th { height: 9mm; }
.kegiatan-table tbody td:nth-child(1), .kegiatan-table tbody td:nth-child(4) { text-align: center; }
.kegiatan-table tbody td:nth-child(6), .kegiatan-table tbody td:nth-child(7) { vertical-align: top; }
.program-table { border-collapse: collapse; width: 100%; table-layout: fixed; }
.program-table th, .program-table td { border: 1px solid #111; padding: 4px 3px; font-size: 11px; line-height: 1.15; vertical-align: middle; overflow-wrap: anywhere; }
.program-table th { text-align: center; font-weight: 700; background: #f1f5f9; }
.program-table td { text-align: left; height: 7mm; min-height: 7mm; padding-top: 1px; padding-bottom: 1px; }
.program-table .month-cell { text-align: center; padding: 2px 0; font-size: 9px; font-weight: bold; }
.program-table .c-no { width: 7mm; }
.program-table .c-pokok { width: 8%; }
.program-table .c-pokja { width: 8%; }
.program-table .c-kegiatan { width: 10%; }
.program-table .c-sasaran { width: 8%; }
.program-table .c-lokasi { width: 7%; }
.program-table .c-month { width: 2%; }
.program-table .c-mitra { width: 8%; }
.program-table .c-indikator { width: 12%; }
.program-table .c-ket { width: 12%; }
.print-signatures { display: flex; justify-content: space-between; gap: 12mm; margin: 5mm 2mm 0; text-align: center; font-size: 10px; line-height: 1.25; break-inside: avoid; page-break-inside: avoid; }
.print-signatures > div { width: 48%; min-width: 0; line-height: 1.25; }
.print-signatures b { display: inline-block; margin-top: 1mm; }
@media print { html, body { margin: 0 !important; padding: 0 !important; } thead { display: table-header-group; } tr { break-inside: avoid; } }
</style>
</head>
<body>${sections.join('')}</body>
</html>''';
  }

  static PdfPageFormat pageFormatFor(PrinterConfig config) {
    final isA4 = config.paperSize.toUpperCase() == 'A4';
    if (isA4) {
      return const PdfPageFormat(
        297 * PdfPageFormat.mm,
        210 * PdfPageFormat.mm,
        marginLeft: 9 * PdfPageFormat.mm,
        marginRight: 9 * PdfPageFormat.mm,
        marginTop: 8 * PdfPageFormat.mm,
        marginBottom: 8 * PdfPageFormat.mm,
      );
    }
    return const PdfPageFormat(
      330 * PdfPageFormat.mm,
      215 * PdfPageFormat.mm,
      marginLeft: 9 * PdfPageFormat.mm,
      marginRight: 9 * PdfPageFormat.mm,
      marginTop: 8 * PdfPageFormat.mm,
      marginBottom: 8 * PdfPageFormat.mm,
    );
  }

  Future<Uint8List> htmlToPdfBytes({
    required String html,
    required PrinterConfig printerConfig,
  }) {
    return Printing.convertHtml(
      format: pageFormatFor(printerConfig),
      html: html,
    );
  }

  Future<void> printBook({
    required PokjaModule book,
    required List<Map<String, dynamic>> rows,
    required VillageProfile village,
    required PrinterConfig printerConfig,
    required String mode,
    bool shareInsteadOfPrint = false,
  }) async {
    final section = buildPrintSection(
      book: book,
      rows: rows,
      village: village,
      includeSignature: printerConfig.includeSignature,
      mode: mode,
    );
    final docTitle = '${book.title} - PKK Digital';
    final html = wrapDocumentHtml(
      sections: [section],
      title: docTitle,
      printerConfig: printerConfig,
    );
    final bytes = await htmlToPdfBytes(html: html, printerConfig: printerConfig);
    if (shareInsteadOfPrint) {
      final safe = book.key.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'PKK_Digital_${safe}_$mode.pdf',
      );
    } else {
      await Printing.layoutPdf(
        name: docTitle,
        format: pageFormatFor(printerConfig),
        onLayout: (_) async => bytes,
      );
    }
  }

  Future<void> printCombinedArchive({
    required List<(PokjaModule, List<Map<String, dynamic>>)> entries,
    required VillageProfile village,
    required PrinterConfig printerConfig,
    bool shareInsteadOfPrint = false,
  }) async {
    final sections = entries
        .map(
          (pair) => buildPrintSection(
            book: pair.$1,
            rows: pair.$2,
            village: village,
            includeSignature: printerConfig.includeSignature,
            mode: printerConfig.defaultMode,
          ),
        )
        .toList();
    const docTitle = 'Arsip Gabungan 17 Buku Pokja IV - PKK Digital Desa Kediren';
    final html = wrapDocumentHtml(
      sections: sections,
      title: docTitle,
      printerConfig: printerConfig,
    );
    final bytes = await htmlToPdfBytes(html: html, printerConfig: printerConfig);
    if (shareInsteadOfPrint) {
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'Arsip_Gabungan_17_Buku_PKK_Digital_Kediren.pdf',
      );
    } else {
      await Printing.layoutPdf(
        name: docTitle,
        format: pageFormatFor(printerConfig),
        onLayout: (_) async => bytes,
      );
    }
  }

  Future<void> printTestPage({
    required VillageProfile village,
    required PrinterConfig printerConfig,
  }) async {
    final now = DateTime.now();
    final html = '''
<!doctype html>
<html lang="id"><head><meta charset="utf-8"><style>
body{font-family:Arial,sans-serif;padding:24px;color:#162622}
.box{border:2px solid #2B6E57;border-radius:12px;padding:20px}
h2{margin:0 0 8px;color:#1A4B3A}
p{margin:4px 0;font-size:13px}
</style></head><body>
<div class="box">
  <h2>Uji Cetak Printer — PKK Digital</h2>
  <p><b>Wilayah:</b> ${_esc(village.printSubHeader)}</p>
  <p><b>Ukuran Kertas:</b> ${_esc(printerConfig.paperSize)} Landscape</p>
  <p><b>Mode Cetak Default:</b> ${_esc(printerConfig.defaultMode.toUpperCase())}</p>
  <p><b>Waktu Uji:</b> ${now.toLocal()}</p>
  <p><b>Developer:</b> Supriyanto · Abadi Jaya · Desa Kediren</p>
</div>
</body></html>''';
    final bytes = await htmlToPdfBytes(html: html, printerConfig: printerConfig);
    await Printing.layoutPdf(
      name: 'Uji Cetak PKK Digital',
      format: pageFormatFor(printerConfig),
      onLayout: (_) async => bytes,
    );
  }
}
