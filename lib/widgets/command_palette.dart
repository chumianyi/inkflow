import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_scope.dart';
import '../models.dart';
import '../repository.dart';
import '../settings.dart';
import '../utils.dart';

Future<void> showCommandPalette(
  BuildContext context, {
  required void Function(String noteId) onOpenNote,
}) async {
  final repo = AppScope.of(context).repository;
  final settings = AppScope.of(context).settings;

  await showDialog<void>(
    context: context,
    barrierColor: Colors.black45,
    builder: (ctx) => _CommandPaletteDialog(
      repository: repo,
      settings: settings,
      onOpenNote: onOpenNote,
    ),
  );
}

class _CommandPaletteDialog extends StatefulWidget {
  final NoteRepository repository;
  final SettingsController settings;
  final void Function(String noteId) onOpenNote;

  const _CommandPaletteDialog({
    required this.repository,
    required this.settings,
    required this.onOpenNote,
  });

  @override
  State<_CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<_CommandPaletteDialog> {
  final TextEditingController _ctrl = TextEditingController();
  String _query = '';
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() {
          _query = _ctrl.text;
          _selected = 0;
        }));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<Note> get _matchingNotes {
    final q = _query.trim().toLowerCase();
    final all = widget.repository.rawNotes.where((n) => !n.trashed).toList();
    if (q.isEmpty) {
      all.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return all.take(6).toList();
    }
    return all
        .where((n) =>
            n.title.toLowerCase().contains(q) ||
            n.content.toLowerCase().contains(q))
        .take(6)
        .toList();
  }

  List<_Action> get _matchingActions {
    final q = _query.trim().toLowerCase();
    const actions = <_Action>[
      _Action(Icons.add, '新建笔记', 'create'),
      _Action(Icons.light_mode, '切换浅色主题', 'light'),
      _Action(Icons.dark_mode, '切换深色主题', 'dark'),
      _Action(Icons.brightness_auto, '跟随系统主题', 'system'),
      _Action(Icons.file_download_outlined, '导出为 JSON', 'export'),
      _Action(Icons.delete_sweep_outlined, '清空回收站', 'empty'),
    ];
    if (q.isEmpty) return actions;
    return actions.where((a) => a.label.toLowerCase().contains(q)).toList();
  }

  void _executeAction(String id) {
    switch (id) {
      case 'create':
        final note = widget.repository.createNote();
        widget.onOpenNote(note.id);
      case 'light':
        widget.settings.setThemeMode(ThemeMode.light);
      case 'dark':
        widget.settings.setThemeMode(ThemeMode.dark);
      case 'system':
        widget.settings.setThemeMode(ThemeMode.system);
      case 'export':
        Clipboard.setData(
          ClipboardData(text: widget.repository.exportJson()),
        );
      case 'empty':
        widget.repository.emptyTrash();
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final notes = _matchingNotes;
    final actions = _matchingActions;
    final total = notes.length + actions.length;

    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.fromLTRB(16, 80, 16, 0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '搜索笔记或输入命令…',
                  prefixIcon: Icon(Icons.search),
                  filled: false,
                  border: InputBorder.none,
                ),
                onSubmitted: (_) {
                  if (total > 0) _activateAt(_selected);
                },
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < notes.length; i++)
                        _noteItem(context, notes[i],
                            selected: i == _selected, index: i),
                      for (var i = 0; i < actions.length; i++)
                        _actionItem(
                          context,
                          actions[i],
                          selected: notes.length + i == _selected,
                        ),
                      if (total == 0)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            '没有匹配结果',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: scheme.outline),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _activateAt(int index) {
    final notes = _matchingNotes;
    final actions = _matchingActions;
    if (index < notes.length) {
      final note = notes[index];
      widget.onOpenNote(note.id);
      Navigator.pop(context);
    } else {
      final action = actions[index - notes.length];
      _executeAction(action.id);
    }
  }

  Widget _noteItem(BuildContext context, Note note,
      {required bool selected, required int index}) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => _activateAt(index),
      child: Container(
        color: selected ? scheme.secondaryContainer : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.notes, size: 18, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                note.title.isEmpty ? '无标题' : note.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              formatRelative(note.updatedAt),
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: scheme.outline),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionItem(BuildContext context, _Action action,
      {required bool selected}) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => _executeAction(action.id),
      child: Container(
        color: selected ? scheme.secondaryContainer : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(action.icon, size: 18, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Text(action.label),
          ],
        ),
      ),
    );
  }
}

class _Action {
  final IconData icon;
  final String label;
  final String id;
  const _Action(this.icon, this.label, this.id);
}
