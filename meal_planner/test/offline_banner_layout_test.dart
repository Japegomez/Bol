import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_planner/core/config/app_branding.dart';
import 'package:meal_planner/core/theme/app_theme.dart';
import 'package:meal_planner/core/widgets/connectivity_banner.dart';
import 'package:meal_planner/features/auth/data/auth_repository.dart';
import 'package:meal_planner/features/auth/presentation/auth_provider.dart';
import 'package:meal_planner/features/auth/presentation/login_screen.dart';
import 'package:meal_planner/features/connectivity/connectivity_notifier.dart';
import 'package:meal_planner/l10n/app_localizations.dart';
import 'package:meal_planner/router/home_shell.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Session;

const _statusBar = 50.0;

class _SilentAuthRepository extends AuthRepository {
  @override
  Session? get currentSession => null;
}

/// WCAG contrast ratio.
double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  late StreamController<List<ConnectivityResult>> connectivity;

  setUp(() => connectivity = StreamController());
  tearDown(() => connectivity.close());

  Future<void> setOnline(WidgetTester tester, {required bool online}) async {
    connectivity.add([
      online ? ConnectivityResult.wifi : ConnectivityResult.none,
    ]);
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(
    WidgetTester tester,
    RouteBase route, {
    ThemeData? theme,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 812);
    tester.view.padding = const FakeViewPadding(top: _statusBar, bottom: 34);
    addTearDown(tester.view.reset);

    final router = GoRouter(initialLocation: '/start', routes: [route]);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_SilentAuthRepository()),
          connectivityProvider.overrideWith((ref) => connectivity.stream),
        ],
        child: MaterialApp.router(
          theme: theme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          routerConfig: router,
          builder: (_, child) => ConnectivityBanner(child: child!),
        ),
      ),
    );
    await setOnline(tester, online: true);
  }

  testWidgets('tabs sit right below the offline banner', (tester) async {
    await pumpApp(
      tester,
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(navigationShell: shell),
        branches: [
          for (final path in ['/start', '/b', '/c', '/d', '/e'])
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: path,
                  builder: (_, _) => Scaffold(
                    appBar: AppBar(title: const Text('Title')),
                    body: const TextField(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );

    double toolbarTop() => tester.getTopLeft(find.byType(NavigationToolbar)).dy;
    expect(toolbarTop(), _statusBar);
    await tester.enterText(find.byType(TextField), 'draft');

    await setOnline(tester, online: false);
    final banner = tester.getRect(find.byType(MaterialBanner));
    expect(banner.bottom, greaterThan(_statusBar));
    expect(toolbarTop(), banner.bottom);
    expect(find.text('draft'), findsOneWidget);

    await setOnline(tester, online: true);
    expect(find.byType(MaterialBanner), findsNothing);
    expect(toolbarTop(), _statusBar);
    expect(find.text('draft'), findsOneWidget);
  });

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('offline banner is readable in ${theme.brightness.name} mode', (
      tester,
    ) async {
      await pumpApp(
        tester,
        GoRoute(path: '/start', builder: (_, _) => const Scaffold()),
        theme: theme,
      );
      await setOnline(tester, online: false);

      final background = tester
          .widget<MaterialBanner>(find.byType(MaterialBanner))
          .backgroundColor!;
      final text = tester.widget<Text>(find.text('Sin conexión')).style!.color!;
      final icon = tester.widget<Icon>(find.byIcon(Icons.wifi_off)).color!;
      expect(_contrast(text, background), greaterThanOrEqualTo(4.5));
      expect(_contrast(icon, background), greaterThanOrEqualTo(4.5));
    });
  }

  testWidgets('login has no extra gap below the offline banner', (
    tester,
  ) async {
    await pumpApp(
      tester,
      GoRoute(path: '/start', builder: (_, _) => const LoginScreen()),
    );
    expect(find.text(AppBranding.displayName), findsOneWidget);

    await setOnline(tester, online: false);
    final content = find.ancestor(
      of: find.byType(SingleChildScrollView),
      matching: find.byType(Center),
    );
    expect(
      tester.getTopLeft(content.first).dy,
      tester.getRect(find.byType(MaterialBanner)).bottom,
    );
  });
}
