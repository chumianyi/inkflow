import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'models.dart';

class ExportService {
  static pw.Font? _cachedFont;

  static Future<pw.Font> _font() async {
    if (_cachedFont != null) return _cachedFont!;
    final data = await rootBundle.load('assets/fonts/LXGWWenKai-Regular.ttf');
    _cachedFont = pw.Font.ttf(data);
    return _cachedFont!;
  }

  static String safeFileName(String title) {
    var name = title.trim();
    name = name.replaceAll(RegExp(r'[\\/:*?"<>|\n\r]'), '_').trim();
    if (name.isEmpty) name = '无标题';
    if (name.length > 80) name = name.substring(0, 80);
    return name;
  }

  static String toTxt(Note note) {
    final title = note.title.isEmpty ? '无标题' : note.title;
    final buf = StringBuffer();
    buf.writeln(title);
    buf.writeln();
    buf.writeln(note.content);
    return buf.toString();
  }

  static Future<Uint8List> toPdf(Note note) async {
    final font = await _font();
    final title = note.title.isEmpty ? '无标题' : note.title;
    final doc = pw.Document();

    final lines = note.content.split('\n');
    final widgets = <pw.Widget>[];

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('#')) {
        final level = trimmed.indexOf(' ');
        final hashCount = level < 0 ? trimmed.length : level;
        final size = switch (hashCount) {
          <= 1 => 20.0,
          <= 2 => 17.0,
          <= 3 => 15.0,
          _ => 13.0,
        };
        final text = trimmed.substring(hashCount).trim();
        if (text.isNotEmpty) {
          widgets.add(pw.SizedBox(height: 6));
          widgets.add(pw.Text(
            text,
            style: pw.TextStyle(
              font: font,
              fontSize: size,
              fontWeight: pw.FontWeight.bold,
            ),
          ));
          widgets.add(pw.SizedBox(height: 2));
        }
        continue;
      }
      if (trimmed == '---' || trimmed == '***' || trimmed == '___') {
        widgets.add(pw.Divider());
        continue;
      }
      if (trimmed.isEmpty) {
        widgets.add(pw.SizedBox(height: 4));
        continue;
      }
      final clean = line
          .replaceAll(RegExp(r'\[([^\]]*)\]\([^)]*\)'), r'$1')
          .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '[图片]')
          .replaceAll(RegExp(r'`+'), '')
          .replaceAll(RegExp(r'[*_~]{1,3}'), '')
          .replaceAll(RegExp(r'^\s*[-+*]\s+\[[ xX]\]\s*'), '☐ ')
          .replaceAll(RegExp(r'^\s*[-+*]\s+'), '• ')
          .replaceAll(RegExp(r'^\s*\d+\.\s+'), '· ')
          .replaceAll(RegExp(r'^\s*>\s?'), '');
      widgets.add(pw.Text(
        clean,
        style: pw.TextStyle(font: font, fontSize: 12, lineSpacing: 4),
      ));
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          pw.Text(
            title,
            style: pw.TextStyle(
              font: font,
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 16),
          ...widgets,
        ],
      ),
    );

    return doc.save();
  }

  static Future<void> shareNote(Note note, {required String format}) async {
    final name = safeFileName(note.title);
    if (format == 'txt') {
      final bytes = Uint8List.fromList(utf8.encode(toTxt(note)));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'text/plain')],
          fileNameOverrides: ['$name.txt'],
          downloadFallbackEnabled: true,
        ),
      );
    } else if (format == 'pdf') {
      final bytes = await toPdf(note);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
          fileNameOverrides: ['$name.pdf'],
          downloadFallbackEnabled: true,
        ),
      );
    } else {
      throw ArgumentError('未知格式: $format');
    }
  }
}
