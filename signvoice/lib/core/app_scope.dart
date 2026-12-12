import 'package:flutter/widgets.dart';

import 'package:signvoice/core/services/service_factory.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/services/tts_service.dart';
import 'package:signvoice/features/history/domain/history_repository.dart';
import 'package:signvoice/features/practice/domain/practice_repository.dart';

/// The app-wide services, created once in `main` (plan 14.1 and 14.2).
class AppServices {
  const AppServices({
    required this.platform,
    required this.settings,
    required this.history,
    required this.practice,
    required this.tts,
  });

  /// Creates the services for the platform this build runs on.
  static Future<AppServices> create() async {
    final platform = createServiceFactory();
    return AppServices(
      platform: platform,
      settings: await SettingsStore.load(),
      history: platform.createHistoryRepository(),
      practice: platform.createPracticeRepository(),
      tts: platform.createTts(),
    );
  }

  /// Camera, classifier, permission and device implementations.
  final ServiceFactory platform;
  final SettingsStore settings;
  final HistoryRepository history;
  final PracticeRepository practice;
  final TtsService tts;
}

/// Gives every widget below it the [AppServices]: `AppScope.of(context)`.
/// No package and no passing services through every constructor.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this widget.');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
