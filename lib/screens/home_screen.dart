import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_scope.dart';
import '../ebook_reader.dart';
import '../repository.dart';
import '../settings.dart';
import '../widgets/editor.dart';
import '../widgets/note_list_view.dart';
import '../widgets/sidebar.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/command_palette.dart';
import 'editor_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  RepoState _state = const RepoState();
  String? _selectedNoteId;
  bool _editing = false;

  NoteRepository get _repo => AppScope.of(context).repository;

  bool get _isWide => MediaQuery.sizeOf(context).width >= 840;

  void _newNote() {
    final note = _repo.createNote();
    _openNote(note.id);
  }

  void _openNote(String id) {
    setState(() {
      _selectedNoteId = id;
      _editing = false;
    });
    if (!_isWide) {
      final readingMode = AppScope.of(context).settings.readingMode;
      final note = _repo.getNote(id);
      if (readingMode == ReadingMode.ebook && note != null) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EbookScreen(
              noteId: note.id,
              title: note.title,
              content: note.content,
              onEdit: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => EditorScreen(
                      noteId: id,
                      initialMode: EditorMode.edit,
                    ),
                  ),
                );
              },
            ),
          ),
        );
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EditorScreen(noteId: id),
          ),
        );
      }
    }
  }

  void _editNote(String id) {
    if (_isWide) {
      setState(() {
        _selectedNoteId = id;
        _editing = true;
      });
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EditorScreen(noteId: id, initialMode: EditorMode.edit),
        ),
      );
    }
  }

  void _openEbook(String id) {
    final note = _repo.getNote(id);
    if (note == null) return;
    if (_isWide) {
      setState(() {
        _selectedNoteId = id;
        _editing = false;
      });
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EbookScreen(
            noteId: note.id,
            title: note.title,
            content: note.content,
            onEdit: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) =>
                      EditorScreen(noteId: id, initialMode: EditorMode.edit),
                ),
              );
            },
          ),
        ),
      );
    }
  }

  void _closeDrawer() {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  void _openCommandPalette() {
    showCommandPalette(context, onOpenNote: _openNote);
  }

  Widget _buildEditorPane(String? noteId) {
    if (noteId == null) return const _EmptyEditor();
    final note = _repo.getNote(noteId);
    if (note == null) return const _EmptyEditor();
    if (_editing) {
      return Editor(noteId: noteId, initialMode: EditorMode.edit);
    }
    final readingMode = AppScope.of(context).settings.readingMode;
    if (readingMode == ReadingMode.ebook) {
      return EbookReader(
        noteId: note.id,
        title: note.title,
        content: note.content,
        bookmarks: AppScope.of(context).bookmarks,
        onEdit: () => setState(() => _editing = true),
      );
    }
    return Editor(noteId: noteId, initialMode: EditorMode.preview);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 840;

    String? effectiveSelected = _selectedNoteId;
    if (effectiveSelected != null &&
        _repo.getNote(effectiveSelected) == null) {
      effectiveSelected = null;
    }

    final sidebar = Sidebar(
      state: _state,
      onChanged: (s) => setState(() => _state = s),
      onNewNote: _newNote,
      onCloseDrawer: isWide ? () {} : _closeDrawer,
    );

    final noteList = NoteListView(
      state: _state,
      selectedNoteId: effectiveSelected,
      onSelectNote: _openNote,
      onEditNote: _editNote,
      onOpenEbook: _openEbook,
      onStateChanged: (s) => setState(() => _state = s),
      onNewNote: _newNote,
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true):
            _newNote,
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): _newNote,
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openCommandPalette,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _openCommandPalette,
      },
      child: Focus(
        autofocus: true,
        child: isWide
            ? Scaffold(
                body: Row(
                  children: [
                    SizedBox(width: 264, child: sidebar),
                    const VerticalDivider(width: 1),
                    SizedBox(width: 344, child: noteList),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: _buildEditorPane(effectiveSelected),
                    ),
                  ],
                ),
              )
            : Scaffold(
                key: _scaffoldKey,
                appBar: AppBar(
                  title: const Text('Inkflow'),
                  leading: Builder(
                    builder: (ctx) => IconButton(
                      icon: const Icon(Icons.menu),
                      tooltip: '菜单',
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.settings_outlined),
                      tooltip: '设置',
                      onPressed: () => showSettingsSheet(context),
                    ),
                  ],
                ),
                drawer: Drawer(
                  width: 300,
                  child: SafeArea(child: sidebar),
                ),
                body: noteList,
                floatingActionButton: FloatingActionButton(
                  onPressed: _newNote,
                  tooltip: '新建笔记',
                  child: const Icon(Icons.add),
                ),
              ),
      ),
    );
  }
}

class _EmptyEditor extends StatelessWidget {
  const _EmptyEditor();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.edit_note, size: 72, color: scheme.outline),
          const SizedBox(height: 16),
          Text(
            '选择一篇笔记开始编辑',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '或按 Ctrl/Cmd + N 新建笔记',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.outline),
          ),
        ],
      ),
    );
  }
}
