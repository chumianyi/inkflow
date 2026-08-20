import 'package:flutter/widgets.dart';
import 'repository.dart';
import 'settings.dart';

class AppScope extends InheritedWidget {
  final NoteRepository repository;
  final SettingsController settings;

  const AppScope({
    super.key,
    required this.repository,
    required this.settings,
    required super.child,
  });

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => true;
}
