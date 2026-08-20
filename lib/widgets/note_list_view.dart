import 'dart:async';
import 'package:flutter/material.dart';
import '../app_scope.dart';
import '../export_service.dart';
import '../models.dart';
import '../repository.dart';
import '../utils.dart';

class NoteListView extends StatefulWidget {
  final RepoState state;
  final String? selectedNoteId;
  final ValueChanged<String> onSelectNote;
  final ValueChanged<String> onEditNote;
  final ValueChanged<String> onOpenEbook;
  final ValueChanged<RepoState> onStateChanged;
  final VoidCallback onNewNote;

  const NoteListView({
    super.key,
    required this.state,
    required this.selectedNoteId,
    required this.onSelectNote,
    required this.onEditNote,
    required this.onOpenEbook,
    required this.onStateChanged,
    required this.onNewNote,
  });

  @override
  State<NoteListView> createState() => _NoteListViewState();
}

class _NoteListViewState extends State<NoteListView> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.state.query;
  }

  @override
  void didUpdateWidget(covariant NoteListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.query != widget.state.query &&
        _searchCtrl.text != widget.state.query) {
      _searchCtrl.text = widget.state.query;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      widget.onStateChanged(RepoState(
        view: widget.state.view,
        notebookId: widget.state.notebookId,
        tag: widget.state.tag,
        query: value,
        sort: widget.state.sort,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repository;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: '搜索笔记…',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    suffixIcon: _searchCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              _onSearchChanged('');
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<SortKey>(
                tooltip: '排序',
                icon: const Icon(Icons.sort),
                onSelected: (s) => widget.onStateChanged(RepoState(
                  view: widget.state.view,
                  notebookId: widget.state.notebookId,
                  tag: widget.state.tag,
                  query: widget.state.query,
                  sort: s,
                )),
                itemBuilder: (ctx) => const [
                  PopupMenuItem(value: SortKey.updated, child: Text('按更新时间')),
                  PopupMenuItem(value: SortKey.created, child: Text('按创建时间')),
                  PopupMenuItem(value: SortKey.title, child: Text('按标题')),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: repo,
            builder: (context, _) {
              final notes = repo.filter(widget.state);
              if (notes.isEmpty) {
                return _emptyState(context);
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
                itemCount: notes.length,
                separatorBuilder: (_, __) => const SizedBox(height: 2),
                itemBuilder: (context, index) {
                  final note = notes[index];
                  return _NoteCard(
                    note: note,
                    selected: note.id == widget.selectedNoteId,
                    onTap: () => widget.onSelectNote(note.id),
                    onEdit: () => widget.onEditNote(note.id),
                    onOpenEbook: () => widget.onOpenEbook(note.id),
                    onChanged: () => setState(() {}),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _emptyState(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isTrash = widget.state.view == ViewFilter.trash;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isTrash
                ? Icons.delete_outline
                : widget.state.query.isNotEmpty
                    ? Icons.search_off
                    : Icons.note_add_outlined,
            size: 56,
            color: scheme.outline,
          ),
          const SizedBox(height: 12),
          Text(
            isTrash
                ? '回收站是空的'
                : widget.state.query.isNotEmpty
                    ? '没有匹配的笔记'
                    : '还没有笔记',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            isTrash
                ? '删除的笔记会出现在这里'
                : widget.state.query.isNotEmpty
                    ? '换个关键词试试'
                    : '点击下方按钮开始记录',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.outline),
          ),
          if (!isTrash && widget.state.query.isEmpty) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: widget.onNewNote,
              icon: const Icon(Icons.add),
              label: const Text('新建笔记'),
            ),
          ],
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final Note note;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onOpenEbook;
  final VoidCallback onChanged;

  const _NoteCard({
    required this.note,
    required this.selected,
    required this.onTap,
    required this.onEdit,
    required this.onOpenEbook,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repository;
    final scheme = Theme.of(context).colorScheme;
    final notebooks = repo.notebooks;

    Notebook? notebook;
    for (final nb in notebooks) {
      if (nb.id == note.notebookId) notebook = nb;
    }

    final title = note.title.isEmpty ? '无标题' : note.title;
    final snippet = note.snippet;

    return Card(
      color: selected ? scheme.secondaryContainer : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        onLongPress: () => _showActions(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (note.pinned)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(Icons.push_pin,
                          size: 14, color: scheme.primary),
                    ),
                  if (notebook != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Color(notebook.colorValue),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? scheme.onSecondaryContainer
                                : null,
                          ),
                    ),
                  ),
                  if (note.favorite)
                    Icon(Icons.star,
                        size: 14, color: scheme.tertiary),
                  const SizedBox(width: 4),
                  _noteMenu(context, repo),
                ],
              ),
              if (snippet.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  snippet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: selected
                            ? scheme.onSecondaryContainer.withValues(alpha: 0.7)
                            : scheme.onSurfaceVariant,
                      ),
                ),
              ],
              ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (note.tags.isNotEmpty)
                      Expanded(
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (final t in note.tags.take(4))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '#$t',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                              ),
                          ],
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
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _noteMenu(BuildContext context, NoteRepository repo) {
    return PopupMenuButton<String>(
      tooltip: '笔记操作',
      icon: const Icon(Icons.more_vert, size: 16),
      padding: EdgeInsets.zero,
      onSelected: (value) async {
        switch (value) {
          case 'pin':
            repo.updateNote(note.id, pinned: !note.pinned);
          case 'fav':
            repo.updateNote(note.id, favorite: !note.favorite);
          case 'trash':
            repo.trashNote(note.id);
          case 'restore':
            repo.restoreNote(note.id);
          case 'delete':
            final ok = await _confirmDelete(context);
            if (ok) repo.deleteNote(note.id);
        }
        onChanged();
      },
      itemBuilder: (ctx) => [
        PopupMenuItem(
          value: 'pin',
          child: Text(note.pinned ? '取消固定' : '固定'),
        ),
        PopupMenuItem(
          value: 'fav',
          child: Text(note.favorite ? '取消收藏' : '收藏'),
        ),
        if (note.trashed)
          const PopupMenuItem(value: 'restore', child: Text('恢复'))
        else
          const PopupMenuItem(value: 'trash', child: Text('移到回收站')),
        PopupMenuItem(
          value: 'delete',
          child: Text('永久删除',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
        ),
      ],
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('删除笔记？'),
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
    return ok == true;
  }

  void _showActions(BuildContext context) {
    final repo = AppScope.of(context).repository;
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  note.title.isEmpty ? '无标题' : note.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(formatRelative(note.updatedAt)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('编辑'),
                onTap: () {
                  Navigator.pop(ctx);
                  onEdit();
                },
              ),
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('电子书阅读'),
                onTap: () {
                  Navigator.pop(ctx);
                  onOpenEbook();
                },
              ),
              ListTile(
                leading: const Icon(Icons.article_outlined),
                title: const Text('分享为 TXT'),
                onTap: () {
                  Navigator.pop(ctx);
                  ExportService.shareNote(note, format: 'txt');
                },
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('分享为 PDF'),
                onTap: () {
                  Navigator.pop(ctx);
                  ExportService.shareNote(note, format: 'pdf');
                },
              ),
              ListTile(
                leading: Icon(note.pinned
                    ? Icons.push_pin
                    : Icons.push_pin_outlined),
                title: Text(note.pinned ? '取消固定' : '固定'),
                onTap: () {
                  repo.updateNote(note.id, pinned: !note.pinned);
                  Navigator.pop(ctx);
                  onChanged();
                },
              ),
              ListTile(
                leading:
                    Icon(note.favorite ? Icons.star : Icons.star_border),
                title: Text(note.favorite ? '取消收藏' : '收藏'),
                onTap: () {
                  repo.updateNote(note.id, favorite: !note.favorite);
                  Navigator.pop(ctx);
                  onChanged();
                },
              ),
              if (note.trashed)
                ListTile(
                  leading: const Icon(Icons.restore_from_trash),
                  title: const Text('从回收站恢复'),
                  onTap: () {
                    repo.restoreNote(note.id);
                    Navigator.pop(ctx);
                    onChanged();
                  },
                )
              else
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('移到回收站'),
                  onTap: () {
                    repo.trashNote(note.id);
                    Navigator.pop(ctx);
                    onChanged();
                  },
                ),
              ListTile(
                leading: Icon(Icons.delete_forever, color: scheme.error),
                title: Text('永久删除',
                    style: TextStyle(color: scheme.error)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await _confirmDelete(context);
                  if (ok) {
                    repo.deleteNote(note.id);
                    onChanged();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
