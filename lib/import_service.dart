import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

import 'repository.dart';

class ImportService {
  static Future<int> importFile(
    NoteRepository repo,
    String filename,
    Uint8List bytes,
  ) async {
    final lower = filename.toLowerCase();
    String text;
    String title;

    if (lower.endsWith('.txt') ||
        lower.endsWith('.md') ||
        lower.endsWith('.markdown') ||
        lower.endsWith('.text')) {
      text = utf8.decode(bytes, allowMalformed: true);
      title = _baseName(filename);
    } else if (lower.endsWith('.epub')) {
      text = extractEpub(bytes);
      title = _baseName(filename);
    } else if (lower.endsWith('.pdf')) {
      text = extractPdf(bytes);
      title = _baseName(filename);
    } else {
      throw const FormatException('不支持的文件格式（支持 txt / md / epub / pdf）');
    }

    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('未能从文件中提取到文本内容');
    }

    repo.createNote(title: title, content: trimmed);
    return 1;
  }

  static String _baseName(String filename) {
    var name = filename.replaceAll(RegExp(r'\.[^.]+$'), '');
    return name.trim().isEmpty ? '导入文档' : name.trim();
  }

  static String extractPdf(Uint8List bytes) {
    final document = PdfDocument(inputBytes: bytes);
    try {
      return PdfTextExtractor(document).extractText();
    } finally {
      document.dispose();
    }
  }

  static String extractEpub(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);

    String? readFile(String name) {
      for (final f in archive.files) {
        if (f.name == name) {
          return utf8.decode(f.content as List<int>, allowMalformed: true);
        }
      }
      for (final f in archive.files) {
        if (f.name.endsWith(name)) {
          return utf8.decode(f.content as List<int>, allowMalformed: true);
        }
      }
      return null;
    }

    final container = readFile('META-INF/container.xml');
    if (container == null) {
      throw const FormatException('无效的 EPUB：缺少 container.xml');
    }
    final containerDoc = XmlDocument.parse(container);
    String? opfPath;
    for (final rootfile in containerDoc.findAllElements('rootfile')) {
      opfPath = rootfile.getAttribute('full-path');
      if (opfPath != null) break;
    }
    if (opfPath == null) {
      throw const FormatException('无效的 EPUB：缺少 rootfile');
    }

    final opfXml = readFile(opfPath);
    if (opfXml == null) {
      throw const FormatException('无效的 EPUB：缺少 OPF 文件');
    }
    final opfDoc = XmlDocument.parse(opfXml);

    final manifest = <String, String>{};
    for (final item in opfDoc.findAllElements('item')) {
      final id = item.getAttribute('id');
      final href = item.getAttribute('href');
      if (id != null && href != null) manifest[id] = href;
    }

    final spine = <String>[];
    for (final itemref in opfDoc.findAllElements('itemref')) {
      final idref = itemref.getAttribute('idref');
      if (idref != null) spine.add(idref);
    }

    final baseDir = opfPath.contains('/')
        ? opfPath.substring(0, opfPath.lastIndexOf('/') + 1)
        : '';

    final buf = StringBuffer();
    for (final idref in spine) {
      final href = manifest[idref];
      if (href == null) continue;
      final html = readFile(baseDir + href);
      if (html == null) continue;
      final text = _htmlToText(html);
      if (text.isNotEmpty) {
        buf.writeln(text);
        buf.writeln();
      }
    }

    final result = buf.toString().trim();
    if (result.isEmpty) {
      throw const FormatException('未能从 EPUB 中提取到正文');
    }
    return result;
  }

  static String _htmlToText(String html) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(html);
    } catch (_) {
      return _stripTagsFallback(html);
    }

    final buf = StringBuffer();

    void walk(XmlNode node) {
      if (node is XmlText) {
        buf.write(node.value);
        return;
      }
      if (node is! XmlElement) return;
      final tag = node.name.local.toLowerCase();
      if (tag == 'script' || tag == 'style' || tag == 'head') return;
      if (tag == 'br') {
        buf.writeln();
        return;
      }
      final isBlock = tag == 'p' ||
          tag == 'div' ||
          tag == 'section' ||
          tag == 'h1' ||
          tag == 'h2' ||
          tag == 'h3' ||
          tag == 'h4' ||
          tag == 'h5' ||
          tag == 'h6' ||
          tag == 'li' ||
          tag == 'blockquote' ||
          tag == 'tr' ||
          tag == 'td' ||
          tag == 'th';
      if (isBlock) buf.writeln();
      if (tag.startsWith('h') && tag.length == 2) {
        final level = int.tryParse(tag.substring(1)) ?? 1;
        buf.write('${'#' * level} ');
      }
      if (tag == 'li') buf.write('- ');
      if (tag == 'img') {
        final alt = node.getAttribute('alt');
        if (alt != null && alt.isNotEmpty) buf.write('[图片：$alt]');
      }
      for (final child in node.children) {
        walk(child);
      }
      if (isBlock) buf.writeln();
    }

    walk(doc.rootElement);
    final text = buf.toString();
    return text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .join('\n');
  }

  static String _stripTagsFallback(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]+>'), '\n')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .join('\n');
  }
}
