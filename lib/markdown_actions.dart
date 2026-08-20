import 'package:flutter/widgets.dart';

enum MdAction {
  bold,
  italic,
  strike,
  h1,
  h2,
  h3,
  bullet,
  ordered,
  task,
  quote,
  code,
  codeBlock,
  link,
  divider,
  table,
}

int _lineStart(String t, int o) {
  if (o <= 0) return 0;
  final i = t.lastIndexOf('\n', o - 1);
  return i + 1;
}

int _lineEnd(String t, int o) {
  final i = t.indexOf('\n', o);
  return i < 0 ? t.length : i;
}

void _replace(TextEditingController c, String text, TextSelection sel) {
  c.value = TextEditingValue(text: text, selection: sel);
}

void _wrapSelection(
  TextEditingController c,
  String left,
  String right, {
  String placeholder = '',
}) {
  final text = c.text;
  final start = c.selection.start < 0 ? 0 : c.selection.start;
  final end = c.selection.end < 0 ? start : c.selection.end;
  final selected = text.substring(start, end);
  final inner = selected.isEmpty ? placeholder : selected;
  final newText = text.replaceRange(start, end, '$left$inner$right');
  final cursor = selected.isEmpty
      ? start + left.length + placeholder.length
      : start + left.length + inner.length;
  _replace(c, newText, TextSelection.collapsed(offset: cursor));
}

void _toggleLinePrefix(
  TextEditingController c,
  String prefix, {
  String? orderedPrefix,
}) {
  final text = c.text;
  final start = c.selection.start < 0 ? 0 : c.selection.start;
  final end = c.selection.end < 0 ? start : c.selection.end;
  final blockStart = _lineStart(text, start);
  final blockEnd = _lineEnd(text, end > start ? end - 1 : start);
  final block = text.substring(blockStart, blockEnd);
  final lines = block.split('\n');

  // 判断是否全部已带前缀
  final allPrefixed = lines.every((l) => l.startsWith(prefix));

  final newLines = <String>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    String prefixFor = prefix;
    if (orderedPrefix != null) prefixFor = '${i + 1}. ';
    if (allPrefixed) {
      if (orderedPrefix != null) {
        newLines.add(line.replaceFirst(RegExp(r'^\d+\.\s*'), ''));
      } else {
        newLines.add(line.replaceFirst(prefix, ''));
      }
    } else {
      newLines.add('$prefixFor$line');
    }
  }
  final newText = text.replaceRange(blockStart, blockEnd, newLines.join('\n'));
  _replace(c, newText, TextSelection.collapsed(offset: blockEnd + (newLines.join('\n').length - block.length)));
}

void _setHeading(TextEditingController c, int level) {
  final text = c.text;
  final start = c.selection.start < 0 ? 0 : c.selection.start;
  final end = c.selection.end < 0 ? start : c.selection.end;
  final blockStart = _lineStart(text, start);
  final blockEnd = _lineEnd(text, end > start ? end - 1 : start);
  final block = text.substring(blockStart, blockEnd);
  final lines = block.split('\n');
  final marker = '${'#' * level} ';

  final allMatch = lines.every((l) => l.startsWith(marker));
  final newLines = lines.map((l) {
    if (allMatch) return l.replaceFirst(marker, '');
    final stripped = l.replaceFirst(RegExp(r'^#{1,6}\s*'), '');
    return '$marker$stripped';
  }).toList();

  final joined = newLines.join('\n');
  final newText = text.replaceRange(blockStart, blockEnd, joined);
  _replace(c, newText, TextSelection.collapsed(offset: blockStart + joined.length));
}

void applyMarkdown(TextEditingController c, MdAction action) {
  switch (action) {
    case MdAction.bold:
      _wrapSelection(c, '**', '**', placeholder: '粗体');
    case MdAction.italic:
      _wrapSelection(c, '*', '*', placeholder: '斜体');
    case MdAction.strike:
      _wrapSelection(c, '~~', '~~', placeholder: '删除线');
    case MdAction.code:
      _wrapSelection(c, '`', '`', placeholder: '代码');
    case MdAction.codeBlock:
      _wrapSelection(c, '```\n', '\n```', placeholder: '代码');
    case MdAction.link:
      _wrapSelection(c, '[', '](https://)', placeholder: '链接文字');
    case MdAction.h1:
      _setHeading(c, 1);
    case MdAction.h2:
      _setHeading(c, 2);
    case MdAction.h3:
      _setHeading(c, 3);
    case MdAction.bullet:
      _toggleLinePrefix(c, '- ');
    case MdAction.ordered:
      _toggleLinePrefix(c, '', orderedPrefix: '');
    case MdAction.task:
      _toggleLinePrefix(c, '- [ ] ');
    case MdAction.quote:
      _toggleLinePrefix(c, '> ');
    case MdAction.divider:
      _wrapSelection(c, '', '', placeholder: '\n\n---\n\n');
    case MdAction.table:
      _wrapSelection(c, '', '', placeholder: '| 列1 | 列2 |\n| --- | --- |\n| 值1 | 值2 |');
  }
}
