import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_scope.dart';
import '../import_service.dart';
import '../repository.dart';
import '../settings.dart';
import '../theme.dart';

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final repo = AppScope.of(context).repository;
      final settings = AppScope.of(context).settings;
      return ListenableBuilder(
        listenable: Listenable.merge([repo, settings]),
        builder: (context, _) {
          final scheme = Theme.of(context).colorScheme;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('设置', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    _sectionLabel(context, '外观'),
                    Text(
                      '主题模式',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto),
                          label: Text('跟随系统'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode),
                          label: Text('浅色'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode),
                          label: Text('深色'),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (s) => settings.setThemeMode(s.first),
                      showSelectedIcon: false,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '主题色（Material You）',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final c in kSeedColors)
                            Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: InkWell(
                                onTap: () => settings.setSeedColor(c.value),
                                borderRadius: BorderRadius.circular(20),
                                child: Tooltip(
                                  message: c.name,
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: Color(c.value),
                                      shape: BoxShape.circle,
                                      border: settings.seedColor == c.value
                                          ? Border.all(
                                              color: scheme.onSurface,
                                              width: 3,
                                            )
                                          : null,
                                    ),
                                    child: settings.seedColor == c.value
                                        ? const Icon(Icons.check,
                                            color: Colors.white)
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _sectionLabel(context, '阅读'),
                    Text(
                      '默认阅读模式',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<ReadingMode>(
                      segments: const [
                        ButtonSegment(
                          value: ReadingMode.preview,
                          icon: Icon(Icons.article_outlined),
                          label: Text('预览'),
                        ),
                        ButtonSegment(
                          value: ReadingMode.ebook,
                          icon: Icon(Icons.menu_book_outlined),
                          label: Text('电子书'),
                        ),
                      ],
                      selected: {settings.readingMode},
                      onSelectionChanged: (s) =>
                          settings.setReadingMode(s.first),
                      showSelectedIcon: false,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '电子书模式支持翻页阅读与添加书签',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.outline),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _sectionLabel(context, '数据'),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.file_download_outlined),
                      title: const Text('导出为 JSON'),
                      subtitle: const Text('完整备份（含笔记本与标签）'),
                      onTap: () async {
                        await Clipboard.setData(
                          ClipboardData(text: repo.exportJson()),
                        );
                        if (context.mounted) {
                          _toast(context, 'JSON 已复制到剪贴板');
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.description_outlined),
                      title: const Text('导出为 Markdown'),
                      subtitle: const Text('所有笔记合并导出'),
                      onTap: () async {
                        await Clipboard.setData(
                          ClipboardData(text: repo.exportMarkdown()),
                        );
                        if (context.mounted) {
                          _toast(context, 'Markdown 已复制到剪贴板');
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.file_upload_outlined),
                      title: const Text('导入数据'),
                      subtitle: const Text('支持 JSON 或 Markdown'),
                      onTap: () => _importData(context, repo),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.upload_file_outlined),
                      title: const Text('导入文件'),
                      subtitle: const Text('支持 TXT / EPUB / PDF'),
                      onTap: () => _importFile(context, repo),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_sweep_outlined,
                          color: repo.stats.trashed > 0 ? scheme.error : null),
                      title: Text('清空回收站',
                          style: repo.stats.trashed > 0
                              ? TextStyle(color: scheme.error)
                              : null),
                      subtitle: Text('${repo.stats.trashed} 篇笔记在回收站'),
                      onTap: repo.stats.trashed > 0
                          ? () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (dctx) => AlertDialog(
                                  title: const Text('清空回收站？'),
                                  content: const Text('回收站中的笔记将被永久删除，不可恢复。'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(dctx, false),
                                      child: const Text('取消'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(dctx, true),
                                      child: const Text('清空'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                final removed = repo.emptyTrash();
                                if (context.mounted) {
                                  _toast(context, '已删除 $removed 篇笔记');
                                }
                              }
                            }
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _sectionLabel(context, '关于'),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Inkflow v1.0.0 · 基于 Flutter + Material 3\n笔记数据保存在本机，离线可用。',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.outline,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

Widget _sectionLabel(BuildContext context, String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.outline,
            fontWeight: FontWeight.w600,
          ),
    ),
  );
}

Future<void> _importData(BuildContext context, NoteRepository repo) async {
  final controller = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('导入数据'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '粘贴 JSON 或 Markdown 内容（自动识别格式）',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 8,
              autofocus: true,
              decoration: const InputDecoration(hintText: '在此粘贴内容…'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: const Text('导入'),
        ),
      ],
    ),
  );

  if (result == null || result.trim().isEmpty) return;
  try {
    final trimmed = result.trim();
    final int count;
    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      count = repo.importJson(trimmed);
    } else {
      count = repo.importMarkdown(trimmed);
    }
    if (context.mounted) {
      _toast(context, '成功导入 $count 篇笔记');
    }
  } catch (e) {
    if (context.mounted) {
      _toast(context, '导入失败：${e.toString()}');
    }
  }
}

Future<void> _importFile(BuildContext context, NoteRepository repo) async {
  try {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['txt', 'md', 'markdown', 'epub', 'pdf'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final count = await ImportService.importFile(repo, file.name, bytes);
    if (context.mounted) {
      _toast(context, '成功导入 $count 篇笔记');
    }
  } catch (e) {
    if (context.mounted) {
      _toast(context, '导入失败：$e');
    }
  }
}
