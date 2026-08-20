import 'package:flutter/material.dart';
import '../app_scope.dart';
import '../models.dart';
import '../repository.dart';
import '../theme.dart';
import 'settings_sheet.dart';

class Sidebar extends StatelessWidget {
  final RepoState state;
  final ValueChanged<RepoState> onChanged;
  final VoidCallback onNewNote;
  final VoidCallback onCloseDrawer;

  const Sidebar({
    super.key,
    required this.state,
    required this.onChanged,
    required this.onNewNote,
    required this.onCloseDrawer,
  });

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repository;
    final settings = AppScope.of(context).settings;
    final scheme = Theme.of(context).colorScheme;
    final stats = repo.stats;

    return ListenableBuilder(
      listenable: Listenable.merge([repo, settings]),
      builder: (context, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.edit_note, color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Inkflow',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: '设置',
                    onPressed: () => showSettingsSheet(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FilledButton.icon(
                onPressed: onNewNote,
                icon: const Icon(Icons.add),
                label: const Text('新建笔记'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _viewTile(
                    context,
                    icon: Icons.notes,
                    label: '全部笔记',
                    count: stats.notes,
                    selected: state.view == ViewFilter.all &&
                        state.notebookId == null &&
                        state.tag == null,
                    onTap: () => _select(
                      RepoState(
                        view: ViewFilter.all,
                        sort: state.sort,
                      ),
                    ),
                  ),
                  _viewTile(
                    context,
                    icon: Icons.star_border,
                    label: '收藏',
                    count: stats.favorites,
                    selected: state.view == ViewFilter.favorites,
                    onTap: () => _select(
                      RepoState(view: ViewFilter.favorites, sort: state.sort),
                    ),
                  ),
                  _viewTile(
                    context,
                    icon: Icons.push_pin_outlined,
                    label: '固定',
                    count: stats.pinned,
                    selected: state.view == ViewFilter.pinned,
                    onTap: () => _select(
                      RepoState(view: ViewFilter.pinned, sort: state.sort),
                    ),
                  ),
                  _viewTile(
                    context,
                    icon: Icons.delete_outline,
                    label: '回收站',
                    count: stats.trashed,
                    selected: state.view == ViewFilter.trash,
                    onTap: () => _select(
                      RepoState(view: ViewFilter.trash, sort: state.sort),
                    ),
                  ),
                  const Divider(),
                  _sectionHeader(
                    context,
                    '笔记本',
                    Icons.add,
                    '新建笔记本',
                    () => _createNotebook(context),
                  ),
                  ..._buildNotebooks(context, repo),
                  const Divider(),
                  _sectionHeader(context, '标签', null, null, null),
                  ..._buildTags(context, repo),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '统计',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: scheme.outline,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${stats.notes} 篇笔记 · ${stats.words} 字 · ${stats.notebooks} 个笔记本 · ${stats.tags} 个标签',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _select(RepoState next) {
    onChanged(next);
    onCloseDrawer();
  }

  Widget _viewTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int count,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      selected: selected,
      selectedTileColor: scheme.secondaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      leading: Icon(
        icon,
        color: selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant,
      ),
      title: Text(label),
      trailing: Text(
        '$count',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selected ? scheme.onSecondaryContainer : scheme.outline,
            ),
      ),
      dense: true,
      onTap: onTap,
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    String title,
    IconData? actionIcon,
    String? actionTooltip,
    VoidCallback? onAction,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
      child: Row(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.outline,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const Spacer(),
          if (actionIcon != null)
            IconButton(
              icon: Icon(actionIcon, size: 18, color: scheme.onSurfaceVariant),
              tooltip: actionTooltip,
              visualDensity: VisualDensity.compact,
              onPressed: onAction,
            ),
        ],
      ),
    );
  }

  List<Widget> _buildNotebooks(BuildContext context, NoteRepository repo) {
    final scheme = Theme.of(context).colorScheme;
    final notebooks = repo.notebooks;
    return [
      for (final nb in notebooks)
        ListTile(
          selected: state.notebookId == nb.id,
          selectedTileColor: scheme.secondaryContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          leading: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: Color(nb.colorValue),
              shape: BoxShape.circle,
            ),
          ),
          title: Text(
            nb.name,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: state.notebookId == nb.id
                  ? scheme.onSecondaryContainer
                  : null,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${repo.noteCountFor(nb.id)}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: state.notebookId == nb.id
                          ? scheme.onSecondaryContainer
                          : scheme.outline,
                    ),
              ),
              _notebookMenu(context, nb),
            ],
          ),
          dense: true,
          onTap: () => _select(
            RepoState(notebookId: nb.id, sort: state.sort),
          ),
        ),
      ListTile(
        selected: state.notebookId == null && state.view == ViewFilter.all,
        selectedTileColor: scheme.secondaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(
          Icons.folder_outlined,
          size: 18,
          color: state.notebookId == null && state.view == ViewFilter.all
              ? scheme.onSecondaryContainer
              : scheme.onSurfaceVariant,
        ),
        title: const Text('未分类'),
        trailing: Text(
          '${repo.noteCountFor(null)}',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.outline,
              ),
        ),
        dense: true,
        onTap: () => _select(
          RepoState(notebookId: '', sort: state.sort),
        ),
      ),
    ];
  }

  Widget _notebookMenu(BuildContext context, Notebook nb) {
    return PopupMenuButton<String>(
      tooltip: '笔记本操作',
      icon: const Icon(Icons.more_horiz, size: 18),
      onSelected: (value) async {
        final repo = AppScope.of(context).repository;
        switch (value) {
          case 'rename':
            final name = await _promptName(
              context,
              title: '重命名笔记本',
              initial: nb.name,
            );
            if (name != null && name.isNotEmpty) {
              repo.updateNotebook(nb.id, name: name);
            }
          case 'color':
            final color = await _pickColor(context, current: nb.colorValue);
            if (color != null) {
              repo.updateNotebook(nb.id, colorValue: color);
            }
          case 'delete':
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('删除笔记本？'),
                content: Text('「${nb.name}」中的笔记会移入「未分类」，笔记本身不会被删除。'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('取消'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('删除'),
                  ),
                ],
              ),
            );
            if (ok == true) repo.deleteNotebook(nb.id);
        }
      },
      itemBuilder: (ctx) => [
        const PopupMenuItem(value: 'rename', child: Text('重命名')),
        const PopupMenuItem(value: 'color', child: Text('更改颜色')),
        const PopupMenuItem(value: 'delete', child: Text('删除笔记本')),
      ],
    );
  }

  List<Widget> _buildTags(BuildContext context, NoteRepository repo) {
    final scheme = Theme.of(context).colorScheme;
    final tags = repo.allTags;
    if (tags.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Text(
            '暂无标签',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.outline,
                ),
          ),
        ),
      ];
    }
    return [
      for (final tag in tags)
        ListTile(
          selected: state.tag == tag,
          selectedTileColor: scheme.secondaryContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          leading: Icon(
            Icons.sell_outlined,
            size: 18,
            color: state.tag == tag
                ? scheme.onSecondaryContainer
                : scheme.onSurfaceVariant,
          ),
          title: Text(
            '#$tag',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: state.tag == tag ? scheme.onSecondaryContainer : null,
            ),
          ),
          trailing: Text(
            '${repo.tagCount(tag)}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: state.tag == tag
                      ? scheme.onSecondaryContainer
                      : scheme.outline,
                ),
          ),
          dense: true,
          onTap: () {
            if (state.tag == tag) {
              _select(RepoState(sort: state.sort));
            } else {
              _select(RepoState(tag: tag, sort: state.sort));
            }
          },
        ),
    ];
  }

  Future<void> _createNotebook(BuildContext context) async {
    final repo = AppScope.of(context).repository;
    final name = await _promptName(context, title: '新建笔记本');
    if (name == null || name.isEmpty) return;
    if (!context.mounted) return;
    final color = await _pickColor(context);
    repo.createNotebook(name, color ?? 0xFF6750A4);
  }

  Future<String?> _promptName(
    BuildContext context, {
    required String title,
    String initial = '',
  }) async {
    final controller = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: '名称'),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    return result;
  }

  Future<int?> _pickColor(BuildContext context, {int? current}) async {
    int selected = current ?? 0xFF6750A4;
    return showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('选择颜色'),
          content: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in kNotebookColors)
                InkWell(
                  onTap: () => setState(() => selected = c.value),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Color(c.value),
                      shape: BoxShape.circle,
                      border: selected == c.value
                          ? Border.all(
                              color: Theme.of(ctx).colorScheme.onSurface,
                              width: 3,
                            )
                          : null,
                    ),
                    child: selected == c.value
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, selected),
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }
}
