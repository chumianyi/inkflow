import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../app_scope.dart';
import '../bookmarks.dart';
import '../markdown_view.dart';

class EbookScreen extends StatelessWidget {
  final String noteId;
  final String title;
  final String content;
  final VoidCallback onEdit;

  const EbookScreen({
    super.key,
    required this.noteId,
    required this.title,
    required this.content,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final bookmarks = AppScope.of(context).bookmarks;
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(
          title.isEmpty ? '电子书' : title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: '编辑',
            onPressed: onEdit,
          ),
        ],
      ),
      body: EbookReader(
        noteId: noteId,
        title: title,
        content: content,
        bookmarks: bookmarks,
        onEdit: onEdit,
      ),
    );
  }
}

class EbookReader extends StatefulWidget {
  final String noteId;
  final String title;
  final String content;
  final BookmarkStore bookmarks;
  final VoidCallback onEdit;

  const EbookReader({
    super.key,
    required this.noteId,
    required this.title,
    required this.content,
    required this.bookmarks,
    required this.onEdit,
  });

  @override
  State<EbookReader> createState() => _EbookReaderState();
}

class _EbookReaderState extends State<EbookReader> {
  late List<String> _pages = paginateMarkdown(widget.content);
  final PageController _controller = PageController();
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _scheduleJumpToInitial();
  }

  void _scheduleJumpToInitial() {
    final marks = widget.bookmarks.forNote(widget.noteId);
    _current = marks.isNotEmpty ? marks.first.clamp(0, _pages.length - 1) : 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.hasClients) _controller.jumpToPage(_current);
    });
  }

  @override
  void didUpdateWidget(covariant EbookReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.content != widget.content ||
        oldWidget.noteId != widget.noteId) {
      _pages = paginateMarkdown(widget.content);
      _current = 0;
      _scheduleJumpToInitial();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isBookmarked = widget.bookmarks.isBookmarked(widget.noteId, _current);
    final total = _pages.length;

    return Column(
      children: [
        Container(
          color: scheme.surfaceContainerLow,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: '上一页',
                onPressed: _current > 0 ? _prev : null,
              ),
              Text(
                '${_current + 1} / $total',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: '下一页',
                onPressed: _current < total - 1 ? _next : null,
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: isBookmarked ? scheme.tertiary : null,
                ),
                tooltip: isBookmarked ? '移除书签' : '添加书签',
                onPressed: () =>
                    widget.bookmarks.toggle(widget.noteId, _current),
              ),
              IconButton(
                icon: const Icon(Icons.bookmarks_outlined),
                tooltip: '书签列表',
                onPressed: _showBookmarks,
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: '编辑',
                onPressed: widget.onEdit,
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: total,
            onPageChanged: (i) => setState(() => _current = i),
            itemBuilder: (context, i) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
                child: MarkdownBody(
                  data: _pages[i],
                  selectable: true,
                  sizedImageBuilder: markdownImageBuilder,
                  styleSheet: _style(context),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _prev() => _controller.previousPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );

  void _next() => _controller.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );

  MarkdownStyleSheet _style(BuildContext context) {
    return MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
      blockSpacing: 14,
      p: const TextStyle(fontSize: 18, height: 1.7),
      h1: Theme.of(context).textTheme.headlineMedium,
      h2: Theme.of(context).textTheme.headlineSmall,
      h3: Theme.of(context).textTheme.titleLarge,
    );
  }

  void _showBookmarks() {
    final marks = widget.bookmarks.forNote(widget.noteId);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  '书签（${marks.length}）',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
              ),
              if (marks.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Text('暂无书签，翻页时点击书签图标即可添加'),
                )
              else
                for (final m in marks)
                  ListTile(
                    leading: Icon(
                      Icons.bookmark,
                      color: Theme.of(ctx).colorScheme.tertiary,
                    ),
                    title: Text('第 ${m + 1} 页'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: '移除',
                      onPressed: () {
                        widget.bookmarks.remove(widget.noteId, m);
                        Navigator.pop(ctx);
                      },
                    ),
                    onTap: () {
                      _controller.jumpToPage(m.clamp(0, _pages.length - 1));
                      Navigator.pop(ctx);
                    },
                  ),
            ],
          ),
        );
      },
    );
  }
}
