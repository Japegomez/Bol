import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/auth/data/auth_repository.dart';
import 'package:meal_planner/features/auth/presentation/auth_provider.dart';
import 'package:meal_planner/features/auth/presentation/login_screen.dart';
import 'package:meal_planner/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Session;

class _SilentAuthRepository extends AuthRepository {
  @override
  Session? get currentSession => null;
}

void main() {
  testWidgets('auth flag clears after login screen is disposed mid sign-in', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_SilentAuthRepository()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('es'),
          home: LoginScreen(),
        ),
      ),
    );

    final state = tester.state<LoginScreenState>(find.byType(LoginScreen));
    final pending = state.debugRunAuth(() async {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await tester.pump();
    expect(container.read(authOperationInProgressProvider), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 40));
    await pending;

    expect(container.read(authOperationInProgressProvider), isFalse);
    expect(tester.takeException(), isNull);
  });
}
