import 'dart:math';

/// 生成一个 128 位随机 ID（无外部依赖）。
String newId() {
  final rnd = Random.secure();
  final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class Note {
  final String id;
  String title;
  String content;
  String? notebookId;
  bool pinned;
  bool favorite;
  bool trashed;
  final int createdAt;
  int updatedAt;
  List<String> tags;

  Note({
    required this.id,
    required this.title,
    required this.content,
    this.notebookId,
    this.pinned = false,
    this.favorite = false,
    this.trashed = false,
    required this.createdAt,
    required this.updatedAt,
    List<String>? tags,
  }) : tags = tags ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'notebookId': notebookId,
        'pinned': pinned,
        'favorite': favorite,
        'trashed': trashed,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'tags': tags,
      };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        content: json['content'] as String? ?? '',
        notebookId: json['notebookId'] as String?,
        pinned: json['pinned'] as bool? ?? false,
        favorite: json['favorite'] as bool? ?? false,
        trashed: json['trashed'] as bool? ?? false,
        createdAt: json['createdAt'] as int? ?? 0,
        updatedAt: json['updatedAt'] as int? ?? 0,
        tags: (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      );

  Note copy() => Note(
        id: id,
        title: title,
        content: content,
        notebookId: notebookId,
        pinned: pinned,
        favorite: favorite,
        trashed: trashed,
        createdAt: createdAt,
        updatedAt: updatedAt,
        tags: List.of(tags),
      );

  int get wordCount =>
      content.trim().isEmpty ? 0 : content.trim().split(RegExp(r'\s+')).length;

  int get charCount => content.length;

  String get snippet {
    final plain = content
        .replaceAll(RegExp(r'[#>*`~\-\[\]()!]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return plain.length > 120 ? plain.substring(0, 120) : plain;
  }
}

class Notebook {
  final String id;
  String name;
  int colorValue;
  final int createdAt;

  Notebook({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorValue': colorValue,
        'createdAt': createdAt,
      };

  factory Notebook.fromJson(Map<String, dynamic> json) => Notebook(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        colorValue: json['colorValue'] as int? ?? 0xFF8B7CF6,
        createdAt: json['createdAt'] as int? ?? 0,
      );
}

class NoteVersion {
  final String id;
  final String noteId;
  final String title;
  final String content;
  final int createdAt;

  NoteVersion({
    required this.id,
    required this.noteId,
    required this.title,
    required this.content,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'noteId': noteId,
        'title': title,
        'content': content,
        'createdAt': createdAt,
      };

  factory NoteVersion.fromJson(Map<String, dynamic> json) => NoteVersion(
        id: json['id'] as String,
        noteId: json['noteId'] as String,
        title: json['title'] as String? ?? '',
        content: json['content'] as String? ?? '',
        createdAt: json['createdAt'] as int? ?? 0,
      );
}
