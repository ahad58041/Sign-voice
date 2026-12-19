import 'package:flutter/material.dart';
import 'package:signvoice/classic/home/classic_home_screen.dart';
import 'package:signvoice/classic/library/classic_library_screen.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/features/history/presentation/history_screen.dart';
import 'package:signvoice/features/home/presentation/home_screen.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/library_screen.dart';
import 'package:signvoice/features/settings/presentation/settings_screen.dart';

/// Root layout: four tabs behind a bottom navigation bar.
///
/// Tabs keep their state in an [IndexedStack]. Back on any tab other than
/// Home returns to Home instead of closing the app.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  /// Tab indexes, used by [selectTab].
  static const int homeTab = 0;
  static const int libraryTab = 1;
  static const int historyTab = 2;
  static const int settingsTab = 3;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = AppShell.homeTab;

  /// The Signs tab's filter, kept here so a folder on Home can set it.
  SignCategory? _category;

  void _openCategory(SignCategory category) {
    setState(() {
      _category = category;
      _currentIndex = AppShell.libraryTab;
    });
  }

  void selectTab(int index) {
    if (index == _currentIndex && _category == null) return;
    setState(() {
      _currentIndex = index;
      // The tab itself always shows every sign.
      _category = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == AppShell.homeTab,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) selectTab(AppShell.homeTab);
      },
      child: Scaffold(
        body: ValueListenableBuilder<UiStyle>(
          valueListenable: AppScope.of(context).settings.uiStyleListenable,
          builder: (context, style, _) {
            final classic = style == UiStyle.classic;
            return IndexedStack(
              index: _currentIndex,
              children: [
                for (final (i, tab) in [
                  if (classic)
                    ClassicHomeScreen(
                      onOpenLibrary: () => selectTab(AppShell.libraryTab),
                      onOpenHistory: () => selectTab(AppShell.historyTab),
                    )
                  else
                    HomeScreen(onOpenCategory: _openCategory),
                  if (classic)
                    const ClassicLibraryScreen()
                  else
                    LibraryScreen(
                      category: _category,
                      onShowAll: () => setState(() => _category = null),
                    ),
                  const HistoryScreen(),
                  SettingsScreen(
                    onOpenLibrary: () => selectTab(AppShell.libraryTab),
                  ),
                ].indexed)
                  // Hidden tabs stay built but stop animating (the hand on
                  // Home would otherwise keep drawing behind other tabs).
                  TickerMode(enabled: i == _currentIndex, child: tab),
              ],
            );
          },
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: selectTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.space_dashboard_outlined),
                selectedIcon: Icon(Icons.space_dashboard_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.back_hand_outlined),
                selectedIcon: Icon(Icons.back_hand_rounded),
                label: 'Signs',
              ),
              NavigationDestination(
                icon: Icon(Icons.history_outlined),
                selectedIcon: Icon(Icons.history_rounded),
                label: 'History',
              ),
              NavigationDestination(
                icon: Icon(Icons.tune_outlined),
                selectedIcon: Icon(Icons.tune_rounded),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
