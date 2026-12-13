import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';
import 'package:meal_planner/features/recipes/domain/recipe_form_data.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_form_screen.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_provider.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

class _FakeRecipeFormNotifier extends RecipeFormNotifier {
  _FakeRecipeFormNotifier({this.savedId = 'created-id'});

  final String savedId;

  @override
  Future<RecipeFormState> build(String? recipeId) async {
    return RecipeFormState(
      data: RecipeFormData(title: 'Tortilla', servings: 2),
      recipeId: recipeId,
    );
  }

  @override
  Future<String?> save() async {
    final current = state.valueOrNull;
    return current?.recipeId ?? savedId;
  }
}

void main() {
  testWidgets(
    'saving an edited recipe opened from planner returns to detail in planner tab',
    (tester) async {
      late StatefulNavigationShell capturedShell;

      final router = GoRouter(
        initialLocation: '/home/planner',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) {
              capturedShell = shell;
              return Scaffold(
                body: shell,
                bottomNavigationBar: NavigationBar(
                  selectedIndex: shell.currentIndex,
                  onDestinationSelected: shell.goBranch,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.menu_book),
                      label: 'Recetario',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calendar_month),
                      label: 'Plan',
                    ),
                  ],
                ),
              );
            },
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/home/recipes',
                    builder: (_, _) => const Scaffold(
                      body: Center(child: Text('Recipes List')),
                    ),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (_, _) => const RecipeFormScreen(),
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (context, state) {
                          final id = state.pathParameters['id']!;
                          return Scaffold(
                            body: Column(
                              children: [
                                Text('Recipe Detail $id'),
                                TextButton(
                                  onPressed: () =>
                                      context.push('/home/recipes/$id/edit'),
                                  child: const Text('Edit Recipe'),
                                ),
                              ],
                            ),
                          );
                        },
                        routes: [
                          GoRoute(
                            path: 'edit',
                            builder: (_, state) => RecipeFormScreen(
                              recipeId: state.pathParameters['id'],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/home/planner',
                    builder: (context, _) => Scaffold(
                      body: Center(
                        child: TextButton(
                          onPressed: () => context.push('/home/recipes/r1'),
                          child: const Text('Open From Plan'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            canEditOfflineProvider.overrideWithValue(true),
            recipeFormProvider.overrideWith(_FakeRecipeFormNotifier.new),
          ],
          child: MaterialApp.router(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Start on Plan branch (index 1).
      expect(capturedShell.currentIndex, 1);

      // Open recipe detail from Plan.
      await tester.tap(find.text('Open From Plan'));
      await tester.pumpAndSettle();
      expect(capturedShell.currentIndex, 1);
      expect(find.text('Recipe Detail r1'), findsOneWidget);

      // Enter edit mode from the recipe detail inside Plan.
      await tester.tap(find.text('Edit Recipe'));
      await tester.pumpAndSettle();
      expect(capturedShell.currentIndex, 1);
      expect(find.byType(RecipeFormScreen), findsOneWidget);

      // Save the edited recipe.
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      // Must stay on Plan branch showing Recipe Detail, NOT Recipes tab, and
      // Plan must no longer be stuck in edit mode.
      expect(capturedShell.currentIndex, 1);
      expect(find.text('Recipe Detail r1'), findsOneWidget);
      expect(find.byType(RecipeFormScreen), findsNothing);

      // Switching to Recetario and back to Plan still shows Recipe Detail.
      capturedShell.goBranch(0);
      await tester.pumpAndSettle();
      expect(find.text('Recipes List'), findsOneWidget);

      capturedShell.goBranch(1);
      await tester.pumpAndSettle();
      expect(find.text('Recipe Detail r1'), findsOneWidget);
      expect(find.byType(RecipeFormScreen), findsNothing);
    },
  );

  testWidgets(
    'saving a new recipe navigates to the created recipe detail screen',
    (tester) async {
      late StatefulNavigationShell capturedShell;

      final router = GoRouter(
        initialLocation: '/home/recipes',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) {
              capturedShell = shell;
              return Scaffold(body: shell);
            },
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/home/recipes',
                    builder: (context, _) => Scaffold(
                      body: TextButton(
                        onPressed: () => context.push('/home/recipes/new'),
                        child: const Text('New Recipe'),
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (_, _) => const RecipeFormScreen(),
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (_, state) => Scaffold(
                          body: Text(
                            'Recipe Detail ${state.pathParameters['id']}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            canEditOfflineProvider.overrideWithValue(true),
            recipeFormProvider.overrideWith(
              () => _FakeRecipeFormNotifier(savedId: 'new-42'),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('New Recipe'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeFormScreen), findsOneWidget);

      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(capturedShell.currentIndex, 0);
      expect(find.text('Recipe Detail new-42'), findsOneWidget);
      expect(find.byType(RecipeFormScreen), findsNothing);
    },
  );

  testWidgets(
    'Edit recipe with assistant button is placed below Choose photo with updated label',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            canEditOfflineProvider.overrideWithValue(true),
            recipeFormProvider.overrideWith(_FakeRecipeFormNotifier.new),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RecipeFormScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Elegir foto'), findsOneWidget);
      expect(find.text('Editar receta con asistente'), findsOneWidget);

      final choosePhotoRect = tester.getRect(
        find.byKey(const ValueKey('recipe-form-choose-photo')),
      );
      final editAssistantRect = tester.getRect(
        find.byKey(const ValueKey('recipe-form-edit-with-assistant')),
      );

      expect(
        editAssistantRect.top,
        greaterThanOrEqualTo(choosePhotoRect.bottom),
      );
    },
  );

  testWidgets('closing an edited recipe with unsaved changes asks to discard', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/edit',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Recipes List')),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, _) => const RecipeFormScreen(recipeId: 'recipe-1'),
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          canEditOfflineProvider.overrideWithValue(true),
          recipeFormProvider.overrideWith(_FakeRecipeFormNotifier.new),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Tortilla'),
      'Paella',
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    expect(find.byType(RecipeFormScreen), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(RecipeFormScreen), findsOneWidget);
    expect(find.text('Paella'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();

    expect(find.byType(RecipeFormScreen), findsNothing);
    expect(find.text('Recipes List'), findsOneWidget);
  });

  testWidgets(
    'closing an edited recipe without changes does not ask to discard',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/edit',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('Recipes List')),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, _) => const RecipeFormScreen(recipeId: 'recipe-1'),
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            canEditOfflineProvider.overrideWithValue(true),
            recipeFormProvider.overrideWith(_FakeRecipeFormNotifier.new),
          ],
          child: MaterialApp.router(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.text('¿Descartar los cambios?'), findsNothing);
      expect(find.byType(RecipeFormScreen), findsNothing);
      expect(find.text('Recipes List'), findsOneWidget);
    },
  );
}
