import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

const _kStorageKey = 'inkflow_data_v1';

enum ViewFilter { all, favorites, pinned, trash }

enum SortKey { updated, created, title }

class RepoState {
  final ViewFilter view;
  final String? notebookId;
  final String? tag;
  final String query;
  final SortKey sort;
  const RepoState({
    this.view = ViewFilter.all,
    this.notebookId,
    this.tag,
    this.query = '',
    this.sort = SortKey.updated,
  });
}

class NoteRepository extends ChangeNotifier {
  List<Note> _notes = [];
  List<Notebook> _notebooks = [];
  Map<String, List<NoteVersion>> _versions = {};

  SharedPreferences? _prefs;
  Timer? _saveTimer;
  bool _loaded = false;

  bool get isLoaded => _loaded;

  List<Note> get rawNotes => List.unmodifiable(_notes);
  List<Notebook> get notebooks => List.unmodifiable(_notebooks);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_kStorageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _notes = ((data['notes'] as List<dynamic>?) ?? [])
            .map((e) => Note.fromJson(e as Map<String, dynamic>))
            .toList();
        _notebooks = ((data['notebooks'] as List<dynamic>?) ?? [])
            .map((e) => Notebook.fromJson(e as Map<String, dynamic>))
            .toList();
        final v = (data['versions'] as Map<String, dynamic>?) ?? {};
        _versions = v.map((k, list) => MapEntry(
            k,
            (list as List<dynamic>)
                .map((e) => NoteVersion.fromJson(e as Map<String, dynamic>))
                .toList()));
      } catch (_) {
        _notes = [];
        _notebooks = [];
        _versions = {};
      }
    }
    if (_notes.isEmpty && _notebooks.isEmpty) {
      _seedWelcome();
    }
    _loaded = true;
    notifyListeners();
  }

  void _seedWelcome() {
    final t = DateTime.now().millisecondsSinceEpoch;
    final welcome = Note(
      id: newId(),
      title: '欢迎使用 Inkflow',
      content: '''
# 欢迎使用 Inkflow 🎉

Inkflow 是一款基于 **Material 3 (Material You)** 的全功能 Markdown 笔记应用。

## 快速上手

- **新建笔记**：点击右下角 + 按钮，或按 `Ctrl/Cmd + N`
- **阅读与编辑**：点击笔记进入**预览**；**长按**笔记弹出操作菜单，可**编辑**、**删除**、**分享**
- **删除确认**：永久删除前会弹出确认，避免误删
- **Markdown**：支持标题、粗体、斜体、列表、任务清单、代码块、引用、表格等

## 图片

- 编辑时点击工具栏的**图片**图标，即可从相册选择图片插入到文字旁
- 预览模式与电子书模式都会显示图片

## 分享与导出

- 点击笔记右上角「更多」，可**分享为 TXT** 或**分享为 PDF**（自动打包生成文件）
- 也可在设置中导出为 Markdown 或 JSON 完整备份

## 电子书模式

- 在**设置 → 阅读**中，可切换默认阅读模式为「电子书」
- 电子书模式支持**左右翻页**阅读，并可**添加书签**随时跳转
- 电子书阅读器内点击书签图标即可收藏当前页

## 导入文档

- 在**设置 → 导入文件**中，可导入 **TXT / EPUB / PDF** 文档，自动转为笔记

## 组织你的笔记

- 创建**笔记本**为笔记分类，并自定义颜色
- 使用**标签**横向串联不同笔记本的笔记
- **收藏**与**固定**重要笔记，快速访问
- 编辑历史会自动保存**版本**，可随时恢复

> 小提示：在系统设置中开启动态取色（Android 12+），应用会自动跟随壁纸颜色。

开始记录你的第一条笔记吧 ✨
''',
      tags: ['指南'],
      createdAt: t,
      updatedAt: t,
    );
    _notes.add(welcome);
    _notebooks.add(Notebook(
      id: newId(),
      name: '默认笔记本',
      colorValue: 0xFF6750A4,
      createdAt: t,
    ));
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), _saveNow);
  }

  Future<void> _saveNow() async {
    if (_prefs == null) return;
    final data = {
      'version': 1,
      'notes': _notes.map((e) => e.toJson()).toList(),
      'notebooks': _notebooks.map((e) => e.toJson()).toList(),
      'versions': _versions.map(
          (k, v) => MapEntry(k, v.map((e) => e.toJson()).toList())),
    };
    await _prefs!.setString(_kStorageKey, jsonEncode(data));
  }

  Future<void> flush() => _saveNow();

  // ---------- Notes ----------

  Note? getNote(String id) {
    for (final n in _notes) {
      if (n.id == id) return n;
    }
    return null;
  }

  List<Note> filter(RepoState state) {
    var list = _notes.where((n) {
      if (state.view == ViewFilter.trash) return n.trashed;
      if (n.trashed) return false;
      switch (state.view) {
        case ViewFilter.favorites:
          return n.favorite;
        case ViewFilter.pinned:
          return n.pinned;
        case ViewFilter.all:
          return true;
        case ViewFilter.trash:
          return false;
      }
    }).toList();

    if (state.notebookId != null) {
      list = list.where((n) => n.notebookId == state.notebookId).toList();
    }
    if (state.tag != null) {
      list = list.where((n) => n.tags.contains(state.tag)).toList();
    }
    if (state.query.isNotEmpty) {
      final q = state.query.toLowerCase();
      list = list
          .where((n) =>
              n.title.toLowerCase().contains(q) ||
              n.content.toLowerCase().contains(q))
          .toList();
    }

    switch (state.sort) {
      case SortKey.updated:
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        break;
      case SortKey.created:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case SortKey.title:
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
    }
    return list;
  }

  Note createNote({String title = '', String content = '', String? notebookId}) {
    final t = DateTime.now().millisecondsSinceEpoch;
    final note = Note(
      id: newId(),
      title: title,
      content: content,
      notebookId: notebookId,
      createdAt: t,
      updatedAt: t,
    );
    _notes.add(note);
    _scheduleSave();
    notifyListeners();
    return note;
  }

  Note? updateNote(
    String id, {
    String? title,
    String? content,
    String? notebookId,
    bool? pinned,
    bool? favorite,
    List<String>? tags,
  }) {
    final note = getNote(id);
    if (note == null) return null;

    final titleChanged = title != null && title != note.title;
    final contentChanged = content != null && content != note.content;
    if (titleChanged || contentChanged) {
      _snapshot(note);
    }

    if (title != null) note.title = title;
    if (content != null) note.content = content;
    if (notebookId != null) note.notebookId = notebookId;
    if (pinned != null) note.pinned = pinned;
    if (favorite != null) note.favorite = favorite;
    if (tags != null) note.tags = _cleanTags(tags);
    note.updatedAt = DateTime.now().millisecondsSinceEpoch;

    _scheduleSave();
    notifyListeners();
    return note;
  }

  List<String> _cleanTags(List<String> tags) {
    final out = <String>[];
    for (final raw in tags) {
      final t = raw.trim();
      if (t.isEmpty) continue;
      final lower = t.toLowerCase();
      if (!out.any((e) => e.toLowerCase() == lower)) out.add(t);
      if (out.length >= 50) break;
    }
    return out;
  }

  void deleteNote(String id) {
    _notes.removeWhere((n) => n.id == id);
    _versions.remove(id);
    _scheduleSave();
    notifyListeners();
  }

  void trashNote(String id) {
    final note = getNote(id);
    if (note == null) return;
    note.trashed = true;
    note.updatedAt = DateTime.now().millisecondsSinceEpoch;
    _scheduleSave();
    notifyListeners();
  }

  void restoreNote(String id) {
    final note = getNote(id);
    if (note == null) return;
    note.trashed = false;
    note.updatedAt = DateTime.now().millisecondsSinceEpoch;
    _scheduleSave();
    notifyListeners();
  }

  int emptyTrash() {
    final before = _notes.length;
    final ids = _notes.where((n) => n.trashed).map((n) => n.id).toList();
    _notes.removeWhere((n) => n.trashed);
    for (final id in ids) {
      _versions.remove(id);
    }
    _scheduleSave();
    notifyListeners();
    return before - _notes.length;
  }

  // ---------- Notebooks ----------

  int noteCountFor(String? notebookId) {
    if (notebookId == null) {
      return _notes.where((n) => !n.trashed && n.notebookId == null).length;
    }
    return _notes
        .where((n) => !n.trashed && n.notebookId == notebookId)
        .length;
  }

  Notebook createNotebook(String name, int colorValue) {
    final nb = Notebook(
      id: newId(),
      name: name,
      colorValue: colorValue,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _notebooks.add(nb);
    _scheduleSave();
    notifyListeners();
    return nb;
  }

  void updateNotebook(String id, {String? name, int? colorValue}) {
    for (final nb in _notebooks) {
      if (nb.id == id) {
        if (name != null) nb.name = name;
        if (colorValue != null) nb.colorValue = colorValue;
      }
    }
    _scheduleSave();
    notifyListeners();
  }

  void deleteNotebook(String id) {
    for (final n in _notes) {
      if (n.notebookId == id) n.notebookId = null;
    }
    _notebooks.removeWhere((nb) => nb.id == id);
    _scheduleSave();
    notifyListeners();
  }

  // ---------- Tags ----------

  List<String> get allTags {
    final map = <String, int>{};
    for (final n in _notes) {
      if (n.trashed) continue;
      for (final t in n.tags) {
        map[t] = (map[t] ?? 0) + 1;
      }
    }
    final keys = map.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return keys;
  }

  int tagCount(String tag) {
    return _notes.where((n) => !n.trashed && n.tags.contains(tag)).length;
  }

  // ---------- Versions ----------

  List<NoteVersion> versionsFor(String noteId) =>
      List.unmodifiable(_versions[noteId] ?? const []);

  void _snapshot(Note note) {
    final list = _versions[note.id] ?? [];
    if (list.isNotEmpty) {
      final last = list.first;
      if (last.title == note.title && last.content == note.content) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - last.createdAt < 15000) return;
    }
    final v = NoteVersion(
      id: newId(),
      noteId: note.id,
      title: note.title,
      content: note.content,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _versions[note.id] = [v, ...list];
    if (_versions[note.id]!.length > 100) {
      _versions[note.id] = _versions[note.id]!.sublist(0, 100);
    }
  }

  Note? restoreVersion(String noteId, String versionId) {
    final list = _versions[noteId] ?? [];
    NoteVersion? v;
    for (final e in list) {
      if (e.id == versionId) {
        v = e;
        break;
      }
    }
    if (v == null) return null;
    final note = getNote(noteId);
    if (note == null) return null;
    _snapshot(note);
    note.title = v.title;
    note.content = v.content;
    note.updatedAt = DateTime.now().millisecondsSinceEpoch;
    _scheduleSave();
    notifyListeners();
    return note;
  }

  void deleteVersion(String noteId, String versionId) {
    _versions[noteId]?.removeWhere((e) => e.id == versionId);
    _scheduleSave();
    notifyListeners();
  }

  // ---------- Stats ----------

  ({int notes, int favorites, int pinned, int trashed, int notebooks, int tags, int words, int chars}) get stats {
    var words = 0;
    var chars = 0;
    var notes = 0;
    var favorites = 0;
    var pinned = 0;
    var trashed = 0;
    for (final n in _notes) {
      if (n.trashed) {
        trashed++;
        continue;
      }
      notes++;
      if (n.favorite) favorites++;
      if (n.pinned) pinned++;
      words += n.wordCount;
      chars += n.charCount;
    }
    return (
      notes: notes,
      favorites: favorites,
      pinned: pinned,
      trashed: trashed,
      notebooks: _notebooks.length,
      tags: allTags.length,
      words: words,
      chars: chars,
    );
  }

  // ---------- Export / Import ----------

  String exportJson() {
    final data = {
      'app': 'inkflow',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'notebooks': _notebooks.map((n) => n.toJson()).toList(),
      'notes': _notes.map((n) => n.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  String exportMarkdown() {
    final buf = StringBuffer();
    for (final n in _notes) {
      buf.writeln('# ${n.title.isEmpty ? '无标题' : n.title}');
      buf.writeln();
      if (n.tags.isNotEmpty) buf.writeln('标签：${n.tags.join(', ')}');
      final nb = _notebooks.where((e) => e.id == n.notebookId).toList();
      if (nb.isNotEmpty) buf.writeln('笔记本：${nb.first.name}');
      buf.writeln();
      buf.writeln(n.content);
      buf.writeln();
      buf.writeln('---');
      buf.writeln();
    }
    return buf.toString();
  }

  int importJson(String raw) {
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic>) throw const FormatException('无效的 JSON');
    final notes = data['notes'];
    if (notes is! List) throw const FormatException('缺少 notes 数组');
    final notebookMap = <String, String>{};
    for (final nb in (data['notebooks'] as List<dynamic>? ?? [])) {
      if (nb is Map<String, dynamic>) {
        final name = nb['name']?.toString() ?? '导入笔记本';
        if (!notebookMap.containsKey(name)) {
          final created = createNotebook(name, nb['colorValue'] as int? ?? 0xFF6750A4);
          notebookMap[name] = created.id;
        }
      }
    }
    var count = 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final raw in notes) {
      if (raw is! Map<String, dynamic>) continue;
      final n = Note.fromJson(raw);
      final note = Note(
        id: newId(),
        title: n.title,
        content: n.content,
        notebookId: null,
        pinned: n.pinned,
        favorite: n.favorite,
        trashed: n.trashed,
        createdAt: n.createdAt == 0 ? nowMs : n.createdAt,
        updatedAt: n.updatedAt == 0 ? nowMs : n.updatedAt,
        tags: _cleanTags(n.tags),
      );
      final nbName = raw['notebook']?.toString();
      if (nbName != null && notebookMap.containsKey(nbName)) {
        note.notebookId = notebookMap[nbName];
      } else if (raw['notebookId'] != null) {
        note.notebookId = raw['notebookId'].toString();
      }
      _notes.add(note);
      count++;
    }
    _scheduleSave();
    notifyListeners();
    return count;
  }

  int importMarkdown(String raw) {
    final blocks = raw.split(RegExp(r'\n---\s*\n'));
    var count = 0;
    for (final block in blocks) {
      final trimmed = block.trim();
      if (trimmed.isEmpty) continue;
      final lines = trimmed.split('\n');
      String title = '';
      final contentLines = <String>[];
      List<String> tags = [];
      for (final line in lines) {
        if (title.isEmpty && line.startsWith('# ')) {
          title = line.substring(2).trim();
          continue;
        }
        if (line.startsWith('标签：')) {
          tags = line.substring(3).split(',').map((e) => e.trim()).toList();
          continue;
        }
        contentLines.add(line);
      }
      final note = createNote(
        title: title,
        content: contentLines.join('\n').trim(),
      );
      note.tags = _cleanTags(tags);
      count++;
    }
    _scheduleSave();
    notifyListeners();
    return count;
  }
}
