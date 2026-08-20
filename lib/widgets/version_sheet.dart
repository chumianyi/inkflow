import 'package:flutter/material.dart';
import '../app_scope.dart';
import '../utils.dart';

Future<void> showVersionSheet(BuildContext context, String noteId) {
  final repo = AppScope.of(context).repository;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return ListenableBuilder(
            listenable: repo,
            builder: (context, _) {
              final versions = repo.versionsFor(noteId);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Row(
                      children: [
                        const Icon(Icons.history),
                        const SizedBox(width: 8),
                        Text(
                          '版本历史',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const Spacer(),
                        Text(
                          '${versions.length} 个快照',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: versions.isEmpty
                        ? Center(
                            child: Text(
                              '暂无历史版本\n编辑并保存笔记后会自动生成快照',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: versions.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, index) {
                              final v = versions[index];
                              final snippet = v.content
                                  .replaceAll(RegExp(r'\s+'), ' ')
                                  .trim();
                              return ListTile(
                                leading: const Icon(Icons.restore),
                                title: Text(
                                  v.title.isEmpty ? '（无标题）' : v.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(formatDateTime(v.createdAt)),
                                    if (snippet.isNotEmpty)
                                      Text(
                                        snippet,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  tooltip: '删除此快照',
                                  onPressed: () =>
                                      repo.deleteVersion(noteId, v.id),
                                ),
                                onTap: () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (dctx) => AlertDialog(
                                      title: const Text('恢复此版本？'),
                                      content: const Text(
                                          '当前内容会先保存为一个新快照，再恢复为所选版本。'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(dctx, false),
                                          child: const Text('取消'),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(dctx, true),
                                          child: const Text('恢复'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true) {
                                    repo.restoreVersion(noteId, v.id);
                                    if (context.mounted) {
                                      Navigator.pop(context);
                                    }
                                  }
                                },
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}
