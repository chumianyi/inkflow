import 'package:flutter/material.dart';
import '../app_scope.dart';
import '../widgets/editor.dart';

class EditorScreen extends StatefulWidget {
  final String noteId;
  final EditorMode initialMode;
  const EditorScreen({
    super.key,
    required this.noteId,
    this.initialMode = EditorMode.preview,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repository;
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(
          repo.getNote(widget.noteId)?.title.isEmpty == false
              ? repo.getNote(widget.noteId)!.title
              : '编辑笔记',
          style: const TextStyle(fontSize: 18),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Editor(noteId: widget.noteId, initialMode: widget.initialMode),
    );
  }
}
