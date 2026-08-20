import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:image_picker/image_picker.dart';

import '../app_scope.dart';
import '../ebook_reader.dart';
import '../export_service.dart';
import '../markdown_actions.dart';
import '../markdown_view.dart';
import '../models.dart';
import '../repository.dart';
import '../utils.dart';
import 'version_sheet.dart';

enum EditorMode { edit, preview, split }

class Editor extends StatefulWidget {
  final String noteId;
  final EditorMode initialMode;
  const Editor({
    super.key,
    required this.noteId,
    this.initialMode = EditorMode.preview,
  });

  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  late NoteRepository _repo;
  Timer? _debounce;
  late EditorMode _mode;
  bool _saving = false;
  bool _initializing = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _titleCtrl = TextEditingController();
    _contentCtrl = TextEditingController();
    _titleCtrl.addListener(_onChanged);
    _contentCtrl.addListener(_onChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _repo = AppScope.of(context).repository;
    if (!_initialized) {
      _initialized = true;
      _load();
    }
  }

  @override
  void didUpdateWidget(covariant Editor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.noteId != widget.noteId) {
      _mode = widget.initialMode;
      _load();
    }
  }

  void _load() {
    final note = _repo.getNote(widget.noteId);
    _initializing = true;
    _titleCtrl.text = note?.title ?? '';
    _contentCtrl.text = note?.content ?? '';
    _initializing = false;
    _saving = false;
  }

  void _onChanged() {
    if (_initializing) return;
    _debounce?.cancel();
    if (!_saving && mounted) setState(() => _saving = true);
    _debounce = Timer(const Duration(milliseconds: 500), _save);
  }

  void _save() {
    if (!mounted) return;
    final note = _repo.getNote(widget.noteId);
    if (note == null) return;
    final titleChanged = _titleCtrl.text != note.title;
    final contentChanged = _contentCtrl.text != note.content;
    if (titleChanged || contentChanged) {
      _repo.updateNote(
        widget.noteId,
        title: _titleCtrl.text,
        content: _contentCtrl.text,
      );
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final note = _repo.getNote(widget.noteId);
    if (note == null) {
      return const Center(child: Text('笔记不存在或已删除'));
    }
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: TextField(
            controller: _titleCtrl,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
            decoration: const InputDecoration(
              hintText: '无标题',
              filled: false,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            textInputAction: TextInputAction.next,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _buildToolbarButtons(scheme),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SegmentedButton<EditorMode>(
                segments: const [
                  ButtonSegment(
                    value: EditorMode.edit,
                    icon: Icon(Icons.edit_outlined, size: 18),
                    label: Text('编辑'),
                  ),
                  ButtonSegment(
                    value: EditorMode.preview,
                    icon: Icon(Icons.visibility_outlined, size: 18),
                    label: Text('预览'),
                  ),
                  ButtonSegment(
                    value: EditorMode.split,
                    icon: Icon(Icons.vertical_split, size: 18),
                    label: Text('分屏'),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(child: _buildBody(context, scheme)),
        _buildFooter(context, note, scheme),
      ],
    );
  }

  List<Widget> _buildToolbarButtons(ColorScheme scheme) {
    const buttons = <(MdAction, IconData, String)>[
      (MdAction.bold, Icons.format_bold, '粗体'),
      (MdAction.italic, Icons.format_italic, '斜体'),
      (MdAction.strike, Icons.format_strikethrough, '删除线'),
      (MdAction.h1, Icons.title, '一级标题'),
      (MdAction.h2, Icons.format_size, '二级标题'),
      (MdAction.h3, Icons.text_fields, '三级标题'),
      (MdAction.bullet, Icons.format_list_bulleted, '无序列表'),
      (MdAction.ordered, Icons.format_list_numbered, '有序列表'),
      (MdAction.task, Icons.checklist, '任务清单'),
      (MdAction.quote, Icons.format_quote, '引用'),
      (MdAction.code, Icons.code, '行内代码'),
      (MdAction.codeBlock, Icons.data_object, '代码块'),
      (MdAction.link, Icons.link, '链接'),
      (MdAction.divider, Icons.horizontal_rule, '分隔线'),
      (MdAction.table, Icons.table_chart, '表格'),
    ];
    return [
      IconButton(
        icon: const Icon(Icons.image_outlined, size: 20),
        tooltip: '插入图片',
        onPressed: _insertImage,
      ),
      const SizedBox(width: 2),
      for (final b in buttons)
        IconButton(
          icon: Icon(b.$2, size: 20, color: scheme.onSurfaceVariant),
          tooltip: b.$3,
          onPressed: () => applyMarkdown(_contentCtrl, b.$1),
        ),
    ];
  }

  Future<void> _insertImage() async {
    final picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1440,
        maxHeight: 1440,
        imageQuality: 82,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      final mime = image.mimeType ?? 'image/jpeg';
      final base64 = base64Encode(bytes);
      final markdown = '![图片](data:$mime;base64,$base64)';
      final text = _contentCtrl.text;
      final sel = _contentCtrl.selection;
      final start = sel.isValid && sel.start >= 0 ? sel.start : text.length;
      final end = sel.isValid && sel.end >= 0 ? sel.end : start;
      final newText = text.replaceRange(start, end, '\n$markdown\n');
      _contentCtrl.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: start + markdown.length + 2),
      );
      setState(() => _mode = EditorMode.edit);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('无法选择图片')),
        );
      }
    }
  }

  Widget _buildBody(BuildContext context, ColorScheme scheme) {
    switch (_mode) {
      case EditorMode.edit:
        return _buildEditField(context);
      case EditorMode.preview:
        return _buildPreview(context);
      case EditorMode.split:
        return Row(
          children: [
            Expanded(child: _buildEditField(context)),
            const VerticalDivider(width: 1),
            Expanded(child: _buildPreview(context)),
          ],
        );
    }
  }

  Widget _buildEditField(BuildContext context) {
    return TextField(
      controller: _contentCtrl,
      maxLines: null,
      expands: true,
      keyboardType: TextInputType.multiline,
      textAlignVertical: TextAlignVertical.top,
      style: const TextStyle(fontSize: 16, height: 1.6),
      decoration: const InputDecoration(
        hintText: '开始书写…（支持 Markdown）',
        filled: false,
        border: InputBorder.none,
        contentPadding: EdgeInsets.fromLTRB(20, 16, 20, 16),
      ),
    );
  }

  Widget _buildPreview(BuildContext context) {
    var checkboxIndex = 0;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: MarkdownBody(
        data: _contentCtrl.text,
        selectable: true,
        sizedImageBuilder: markdownImageBuilder,
        checkboxBuilder: (checked) {
          final idx = checkboxIndex++;
          return Checkbox(
            value: checked,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (_) => _toggleCheckbox(idx),
          );
        },
        styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
          blockSpacing: 12,
          h1: Theme.of(context).textTheme.headlineMedium,
          h2: Theme.of(context).textTheme.headlineSmall,
          h3: Theme.of(context).textTheme.titleLarge,
          p: const TextStyle(fontSize: 16, height: 1.6),
          code: TextStyle(
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            fontFamily: 'monospace',
            fontSize: 14,
          ),
          codeblockDecoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  void _toggleCheckbox(int index) {
    final text = _contentCtrl.text;
    final pattern = RegExp(r'^\s*[-*]\s+\[([ xX])\]', multiLine: true);
    final matches = pattern.allMatches(text).toList();
    if (index < 0 || index >= matches.length) return;
    final m = matches[index];
    final full = m.group(0)!;
    final isChecked = m.group(1)!.trim().isNotEmpty;
    final bracketStart = full.indexOf('[');
    final bracketEnd = full.indexOf(']');
    if (bracketStart < 0 || bracketEnd < 0) return;
    final newFull = '${full.substring(0, bracketStart + 1)}'
        '${isChecked ? ' ' : 'x'}'
        '${full.substring(bracketEnd)}';
    final newText = text.replaceRange(m.start, m.end, newFull);
    _contentCtrl.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: m.start + newFull.length),
    );
  }

  Widget _buildFooter(BuildContext context, Note note, ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                _buildNotebookSelector(context, note),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final tag in note.tags)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: InputChip(
                              label: Text(tag),
                              labelStyle: const TextStyle(fontSize: 12),
                              visualDensity: VisualDensity.compact,
                              onDeleted: () => _removeTag(tag),
                            ),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: const Text('标签', style: TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _addTag(context, note),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
            child: Row(
              children: [
                Icon(
                  _saving ? Icons.sync : Icons.check_circle_outline,
                  size: 14,
                  color: _saving ? scheme.tertiary : scheme.outline,
                ),
                const SizedBox(width: 4),
                Text(
                  _saving ? '保存中…' : '已保存',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: scheme.outline),
                ),
                const SizedBox(width: 12),
                Text(
                  '${note.wordCount} 字 · ${note.charCount} 字符',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: scheme.outline),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '更新于 ${formatRelative(note.updatedAt)}',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: scheme.outline),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    note.favorite ? Icons.star : Icons.star_border,
                    color: note.favorite ? scheme.tertiary : scheme.onSurfaceVariant,
                  ),
                  tooltip: note.favorite ? '取消收藏' : '收藏',
                  onPressed: () =>
                      _repo.updateNote(widget.noteId, favorite: !note.favorite),
                ),
                IconButton(
                  icon: Icon(
                    note.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                    color: note.pinned ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  tooltip: note.pinned ? '取消固定' : '固定',
                  onPressed: () =>
                      _repo.updateNote(widget.noteId, pinned: !note.pinned),
                ),
                _buildMoreMenu(context, note),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotebookSelector(BuildContext context, Note note) {
    final scheme = Theme.of(context).colorScheme;
    final notebooks = _repo.notebooks;
    Notebook? current;
    for (final nb in notebooks) {
      if (nb.id == note.notebookId) current = nb;
    }
    final color = current != null ? Color(current.colorValue) : scheme.outline;
    return PopupMenuButton<String?>(
      tooltip: '移动到笔记本',
      onSelected: (id) => _repo.updateNote(widget.noteId, notebookId: id),
      itemBuilder: (ctx) => [
        const PopupMenuItem<String?>(value: null, child: Text('未分类')),
        for (final nb in notebooks)
          PopupMenuItem<String?>(
            value: nb.id,
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Color(nb.colorValue),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(nb.name, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              current?.name ?? '未分类',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 18, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreMenu(BuildContext context, Note note) {
    return PopupMenuButton<String>(
      tooltip: '更多操作',
      onSelected: (value) async {
        switch (value) {
          case 'history':
            showVersionSheet(context, widget.noteId);
          case 'share_txt':
            await ExportService.shareNote(note, format: 'txt');
          case 'share_pdf':
            await ExportService.shareNote(note, format: 'pdf');
          case 'ebook':
            _openEbook(context, note);
          case 'export':
            final md = _buildNoteMarkdown(note);
            await Clipboard.setData(ClipboardData(text: md));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('已复制为 Markdown 到剪贴板')),
              );
            }
          case 'copy':
            await Clipboard.setData(ClipboardData(text: _contentCtrl.text));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('已复制正文内容')),
              );
            }
          case 'trash':
            _repo.trashNote(widget.noteId);
          case 'restore':
            _repo.restoreNote(widget.noteId);
          case 'delete':
            final ok = await showDialog<bool>(
              context: context,
              builder: (dctx) => AlertDialog(
                title: const Text('永久删除？'),
                content: const Text('此操作不可撤销，笔记及其历史版本将被永久删除。'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dctx, false),
                    child: const Text('取消'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dctx, true),
                    child: const Text('删除'),
                  ),
                ],
              ),
            );
            if (ok == true) _repo.deleteNote(widget.noteId);
        }
      },
      itemBuilder: (ctx) => [
        const PopupMenuItem(
          value: 'history',
          child: ListTile(
            leading: Icon(Icons.history),
            title: Text('版本历史'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
        const PopupMenuItem(
          value: 'ebook',
          child: ListTile(
            leading: Icon(Icons.menu_book_outlined),
            title: Text('电子书阅读'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
        const PopupMenuItem(
          value: 'share_txt',
          child: ListTile(
            leading: Icon(Icons.article_outlined),
            title: Text('分享为 TXT'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
        const PopupMenuItem(
          value: 'share_pdf',
          child: ListTile(
            leading: Icon(Icons.picture_as_pdf_outlined),
            title: Text('分享为 PDF'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
        const PopupMenuItem(
          value: 'export',
          child: ListTile(
            leading: Icon(Icons.ios_share),
            title: Text('导出为 Markdown'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
        const PopupMenuItem(
          value: 'copy',
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text('复制正文'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
        if (note.trashed)
          const PopupMenuItem(
            value: 'restore',
            child: ListTile(
              leading: Icon(Icons.restore_from_trash),
              title: Text('从回收站恢复'),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          )
        else
          const PopupMenuItem(
            value: 'trash',
            child: ListTile(
              leading: Icon(Icons.delete_outline),
              title: Text('移到回收站'),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          ),
        PopupMenuItem(
          value: 'delete',
          child: ListTile(
            leading: Icon(Icons.delete_forever,
                color: Theme.of(ctx).colorScheme.error),
            title: Text('永久删除',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
      ],
      icon: const Icon(Icons.more_vert),
    );
  }

  void _openEbook(BuildContext context, Note note) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EbookScreen(
          noteId: note.id,
          title: note.title,
          content: note.content,
          onEdit: () {
            Navigator.of(context).pop();
            setState(() => _mode = EditorMode.edit);
          },
        ),
      ),
    );
  }

  String _buildNoteMarkdown(Note note) {
    final buf = StringBuffer();
    buf.writeln('# ${note.title.isEmpty ? '无标题' : note.title}');
    buf.writeln();
    if (note.tags.isNotEmpty) buf.writeln('标签：${note.tags.join(', ')}');
    buf.writeln();
    buf.writeln(note.content);
    return buf.toString();
  }

  void _removeTag(String tag) {
    final note = _repo.getNote(widget.noteId);
    if (note == null) return;
    final tags = List.of(note.tags)..remove(tag);
    _repo.updateNote(widget.noteId, tags: tags);
  }

  Future<void> _addTag(BuildContext context, Note note) async {
    final controller = TextEditingController();
    final allTags = _repo.allTags.where((t) => !note.tags.contains(t)).toList();

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            title: const Text('添加标签'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: '输入新标签名'),
                  onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
                ),
                if (allTags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('已有标签', style: Theme.of(ctx).textTheme.labelMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final t in allTags.take(20))
                        ActionChip(
                          label: Text(t),
                          onPressed: () => Navigator.pop(ctx, t),
                        ),
                    ],
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx, controller.text.trim());
                },
                child: const Text('添加'),
              ),
            ],
          );
        },
      ),
    );

    if (result != null && result.isNotEmpty) {
      final tags = List.of(note.tags);
      if (!tags.any((t) => t.toLowerCase() == result.toLowerCase())) {
        tags.add(result);
      }
      _repo.updateNote(widget.noteId, tags: tags);
    }
  }
}
