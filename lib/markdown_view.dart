import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

/// 解析 data URI 与网络图片并渲染，供 MarkdownBody.sizedImageBuilder 使用。
Widget markdownImageBuilder(MarkdownImageConfig config) {
  final uri = config.uri;
  final s = uri.toString();

  if (s.startsWith('data:image')) {
    final idx = s.indexOf(',');
    if (idx >= 0) {
      try {
        final bytes = base64Decode(s.substring(idx + 1));
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            Uint8List.fromList(bytes),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
          ),
        );
      } catch (_) {
        return const Icon(Icons.broken_image);
      }
    }
  }

  if (uri.scheme == 'http' || uri.scheme == 'https') {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        s,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
      ),
    );
  }

  return const Icon(Icons.broken_image);
}

/// 将 Markdown 内容按标题与长度切分为「页」，供电子书模式翻页使用。
List<String> paginateMarkdown(String content) {
  if (content.trim().isEmpty) return [''];

  final blocks = content.split(RegExp(r'\n\s*\n'));
  final pages = <String>[];
  final buf = StringBuffer();
  var bufLen = 0;
  const maxChars = 700;

  void flush() {
    if (bufLen > 0) {
      pages.add(buf.toString().trim());
      buf.clear();
      bufLen = 0;
    }
  }

  for (final block in blocks) {
    final trimmed = block.trim();
    if (trimmed.isEmpty) continue;
    final isHeader = RegExp(r'^#{1,6}\s').hasMatch(trimmed);
    if (isHeader && bufLen > 0) flush();
    if (bufLen + trimmed.length > maxChars && bufLen > 0) flush();
    if (buf.isNotEmpty) {
      buf.writeln();
      buf.writeln();
    }
    buf.write(trimmed);
    bufLen += trimmed.length;
  }
  flush();
  if (pages.isEmpty) pages.add('');
  return pages;
}
