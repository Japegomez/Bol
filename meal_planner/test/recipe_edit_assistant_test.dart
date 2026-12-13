import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';
import 'package:meal_planner/core/supabase/models/profile.dart';
import 'package:meal_planner/features/profile/domain/cooking_preferences.dart';
import 'package:meal_planner/features/profile/presentation/profile_provider.dart';
import 'package:meal_planner/features/recipes/data/recipe_assistant_repository.dart';
import 'package:meal_planner/features/recipes/domain/recipe_assistant_mapper.dart';
import 'package:meal_planner/features/recipes/domain/recipe_form_data.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_form_screen.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_provider.dart';
import 'package:meal_planner/features/regions/domain/spain_regions.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

class _FakeProfileNotifier extends ProfileNotifier {
  _FakeProfileNotifier([this._profile]);

  final Profile? _profile;

  @override
  Future<Profile?> build() async => _profile;
}

class _FakeRecipeFormNotifier extends RecipeFormNotifier {
  _FakeRecipeFormNotifier(this._initialData);

  final RecipeFormData _initialData;

  @override
  Future<RecipeFormState> build(String? recipeId) async {
    return RecipeFormState(data: _initialData, recipeId: recipeId);
  }
}

class _FakeRecipeAssistantRepository extends RecipeAssistantRepository {
  _FakeRecipeAssistantRepository({this.result, this.error});

  final EditedRecipeResult? result;
  final Object? error;

  RecipeFormData? lastRecipe;
  String? lastInstruction;
  List<String>? lastUserAllergens;
  CookingPreferences? lastCookingPreferences;

  @override
  Future<EditedRecipeResult> editRecipe({
    required RecipeFormData recipe,
    required String instruction,
    List<String> userAllergens = const [],
    CookingPreferences? cookingPreferences,
  }) async {
    lastRecipe = recipe;
    lastInstruction = instruction;
    lastUserAllergens = userAllergens;
    lastCookingPreferences = cookingPreferences;
    if (error != null) throw error!;
    return result!;
  }
}

void main() {
  group('validateRecipeEditInstruction', () {
    test('rejects empty or whitespace-only instruction', () {
      expect(
        validateRecipeEditInstruction('   '),
        recipeAssistantMissingInputKey,
      );
    });

    test('rejects oversized instruction', () {
      final oversized = 'a' * (maxRecipeAssistantPromptLength + 1);
      expect(
        validateRecipeEditInstruction(oversized),
        recipeAssistantPromptTooLongKey,
      );
    });

    test('accepts valid instruction', () {
      expect(
        validateRecipeEditInstruction('Cambia a 6 raciones y quita el ajo'),
        isNull,
      );
    });
  });

  group('buildEditRecipeBody', () {
    test('serializes all editable fields and omits empty placeholders', () {
      final recipe = RecipeFormData(
        title: '  Gazpacho andaluz  ',
        servings: 4,
        prepTime: 15,
        cookTime: 0,
        origin: const RecipeOrigin(
          communityCode: 'AN',
          provinceCode: 'SE',
          locality: 'Triana',
        ),
        tags: ['vegetarian', 'casera'],
        ingredients: [
          IngredientFormItem(
            name: 'Tomate',
            quantity: 1,
            unit: 'kg',
            category: 'vegetables',
          ),
          IngredientFormItem(
            name: 'Pan',
            quantity: 1,
            useCustomUnit: true,
            customUnit: 'rebanada gruesa',
            category: 'grains',
          ),
          IngredientFormItem(
            name: 'Sal',
            isToTaste: true,
            category: 'spices',
            isOptional: true,
          ),
          // Blank placeholder should be omitted.
          IngredientFormItem(),
        ],
        steps: [
          StepFormItem(description: 'Triturar todo bien'),
          // Blank placeholder should be omitted.
          StepFormItem(),
        ],
        nutrition: NutritionFormData(
          calories: 140,
          protein: 3,
          carbohydrates: 12,
          fat: 9,
          fiber: 3,
        ),
        tips: 'Servir muy frío',
      );

      final body = buildEditRecipeBody(
        recipe: recipe,
        instruction: '  Hazlo para 6 personas  ',
        userAllergens: const ['gluten_free'],
        cookingPreferences: const CookingPreferences(
          preferredOil: CookingOilKeys.sunflower,
          fryingOil: CookingOilKeys.sameAsDefault,
          dietPattern: DietPatternKeys.vegetarian,
          dislikedIngredients: ['cilantro'],
          spiceLevel: SpiceLevelKeys.none,
          defaultServings: 2,
        ),
      );

      expect(body['mode'], 'edit_recipe');
      expect(body['instruction'], 'Hazlo para 6 personas');
      expect(body['userAllergens'], ['gluten_free']);
      expect(body['cookingPreferences'], {
        'preferredOil': 'sunflower',
        'fryingOil': 'sunflower',
        'dietPattern': 'vegetarian',
        'dislikedIngredients': ['cilantro'],
        'spiceLevel': 'none',
        'defaultServings': 2,
      });

      final recipeMap = body['recipe'] as Map<String, dynamic>;
      expect(recipeMap['title'], 'Gazpacho andaluz');
      expect(recipeMap['servings'], 4);
      expect(recipeMap['prepTime'], 15);
      expect(recipeMap['cookTime'], 0);
      expect(recipeMap['tips'], 'Servir muy frío');
      expect(recipeMap['origin'], {
        'communityCode': 'AN',
        'provinceCode': 'SE',
        'locality': 'Triana',
      });
      expect(recipeMap['tags'], ['vegetarian', 'casera']);
      expect(recipeMap['ingredients'], [
        {
          'name': 'Tomate',
          'quantity': 1,
          'unit': 'kg',
          'category': 'vegetables',
          'isOptional': false,
          'isIncluded': true,
          'isToTaste': false,
        },
        {
          'name': 'Pan',
          'quantity': 1,
          'unit': 'rebanada gruesa',
          'category': 'grains',
          'isOptional': false,
          'isIncluded': true,
          'isToTaste': false,
        },
        {
          'name': 'Sal',
          'quantity': null,
          'unit': null,
          'category': 'spices',
          'isOptional': true,
          'isIncluded': true,
          'isToTaste': true,
        },
      ]);
      expect(recipeMap['steps'], [
        {'description': 'Triturar todo bien', 'isOptional': false},
      ]);
      expect(recipeMap['nutrition'], {
        'calories': 140,
        'protein': 3,
        'carbohydrates': 12,
        'fat': 9,
        'fiber': 3,
      });
    });

    test('omits userAllergens when empty and encodes null origin', () {
      final body = buildEditRecipeBody(
        recipe: RecipeFormData(title: 'Sopa', servings: 2),
        instruction: 'Añade sal',
      );

      expect(body.containsKey('userAllergens'), isFalse);
      final recipeMap = body['recipe'] as Map<String, dynamic>;
      expect(recipeMap['origin'], isNull);
      expect(recipeMap['tips'], isNull);
    });
  });

  group('originFromAssistantJson', () {
    test('parses community, province, and locality', () {
      final origin = originFromAssistantJson({
        'communityCode': 'cl',
        'provinceCode': 'sa',
        'locality': ' La Alberca ',
      });

      expect(
        origin,
        const RecipeOrigin(
          communityCode: 'CL',
          provinceCode: 'SA',
          locality: 'La Alberca',
        ),
      );
    });

    test('auto-fills single-province community code', () {
      final origin = originFromAssistantJson({
        'communityCode': 'AS',
        'provinceCode': null,
        'locality': null,
      });

      expect(
        origin,
        const RecipeOrigin(communityCode: 'AS', provinceCode: 'O'),
      );
    });

    test('returns null for unknown community code or null input', () {
      expect(originFromAssistantJson(null), isNull);
      expect(
        originFromAssistantJson({'communityCode': 'XX', 'provinceCode': null}),
        isNull,
      );
    });
  });

  group('editedRecipeFromAssistantJson', () {
    test(
      'maps all editable fields including origin, custom tags, and oils',
      () {
        final form = editedRecipeFromAssistantJson({
          'title': 'Fabada asturiana',
          'servings': 6,
          'prepTime': 20,
          'cookTime': 120,
          'tips': 'Reposar de un día para otro',
          'origin': {
            'communityCode': 'AS',
            'provinceCode': 'O',
            'locality': 'Villaviciosa',
          },
          'tags': ['navidad', 'main_course', 'sin gluten'],
          'ingredients': [
            {
              'name': 'Aceite de oliva',
              'quantity': 2,
              'unit': 'cucharada',
              'category': 'oils_vinegars',
              'isOptional': false,
              'isToTaste': false,
            },
            {
              'name': 'Azafrán',
              'quantity': 1,
              'unit': 'hebra',
              'category': 'spices',
              'isOptional': true,
              'isToTaste': false,
            },
          ],
          'steps': [
            {'description': 'Poner las fabes a remojo.', 'isOptional': false},
          ],
          'nutrition': {
            'calories': 620,
            'protein': 34,
            'carbohydrates': 48,
            'fat': 30,
            'fiber': 14,
          },
        });

        expect(form.title, 'Fabada asturiana');
        expect(form.servings, 6);
        expect(form.prepTime, 20);
        expect(form.cookTime, 120);
        expect(form.tips, 'Reposar de un día para otro');
        expect(
          form.origin,
          const RecipeOrigin(
            communityCode: 'AS',
            provinceCode: 'O',
            locality: 'Villaviciosa',
          ),
        );
        expect(form.tags, ['main_course', 'gluten_free', 'navidad']);
        expect(form.ingredients, hasLength(2));
        // Preserves explicit oil name without rewriting to EVOO.
        expect(form.ingredients[0].name, 'Aceite de oliva');
        // Supports custom units.
        expect(form.ingredients[1].useCustomUnit, isTrue);
        expect(form.ingredients[1].customUnit, 'hebra');
        expect(form.steps.single.description, 'Poner las fabes a remojo.');
        expect(form.nutrition.calories, 620);
        expect(form.nutrition.fiber, 14);
      },
    );

    test('preserves isIncluded for matching optional ingredients', () {
      final form = editedRecipeFromAssistantJson(
        {
          'title': 'Ensalada',
          'servings': 2,
          'prepTime': 5,
          'cookTime': 0,
          'tips': null,
          'origin': null,
          'tags': <String>[],
          'ingredients': [
            {
              'name': 'Lechuga',
              'quantity': 1,
              'unit': 'unidad',
              'category': 'vegetables',
              'isOptional': false,
              'isToTaste': false,
            },
            {
              'name': 'Queso',
              'quantity': 50,
              'unit': 'g',
              'category': 'dairy',
              'isOptional': true,
              'isToTaste': false,
            },
          ],
          'steps': [
            {'description': 'Mezclar', 'isOptional': false},
          ],
          'nutrition': {
            'calories': null,
            'protein': null,
            'carbohydrates': null,
            'fat': null,
            'fiber': null,
          },
        },
        previousIngredients: [
          IngredientFormItem(name: 'Lechuga', isOptional: false),
          IngredientFormItem(
            name: 'Queso',
            isOptional: true,
            isIncluded: false,
          ),
        ],
      );

      expect(form.ingredients[0].isIncluded, isTrue);
      expect(form.ingredients[1].isOptional, isTrue);
      expect(form.ingredients[1].isIncluded, isFalse);
    });

    test('handles all-null nutrition and empty ingredient/step lists', () {
      final form = editedRecipeFromAssistantJson({
        'title': 'Borrador',
        'servings': 2,
        'prepTime': null,
        'cookTime': null,
        'tips': null,
        'origin': null,
        'tags': <String>[],
        'ingredients': <dynamic>[],
        'steps': <dynamic>[],
        'nutrition': {
          'calories': null,
          'protein': null,
          'carbohydrates': null,
          'fat': null,
          'fiber': null,
        },
      });

      expect(form.title, 'Borrador');
      expect(form.origin, isNull);
      expect(form.nutrition.hasAnyValue, isFalse);
      expect(form.ingredients, hasLength(1));
      expect(form.ingredients.single.name, isEmpty);
      expect(form.steps, hasLength(1));
      expect(form.steps.single.description, isEmpty);
    });
  });

  group('snapshotEditableRecipeFormData', () {
    test('deep copies all editable fields with fresh keys', () {
      final original = RecipeFormData(
        title: 'Original',
        servings: 4,
        prepTime: 10,
        cookTime: 20,
        origin: const RecipeOrigin(communityCode: 'GA', provinceCode: 'LU'),
        tags: ['quick', 'abuela'],
        ingredients: [
          IngredientFormItem(name: 'Huevo', quantity: 2, unit: 'unidad'),
        ],
        steps: [StepFormItem(description: 'Batir')],
        nutrition: NutritionFormData(calories: 200),
        tips: 'Tip inicial',
      );

      final snapshot = snapshotEditableRecipeFormData(original);

      expect(snapshot.title, 'Original');
      expect(snapshot.origin, original.origin);
      expect(
        snapshot.ingredients.single.key,
        isNot(original.ingredients.single.key),
      );
      expect(snapshot.steps.single.key, isNot(original.steps.single.key));

      // Mutating original does not affect snapshot.
      original.title = 'Modificado';
      original.tags.add('vegan');
      original.ingredients.single.name = 'Otro';
      original.steps.single.description = 'Otro paso';
      original.nutrition.calories = 999;

      expect(snapshot.title, 'Original');
      expect(snapshot.tags, ['quick', 'abuela']);
      expect(snapshot.ingredients.single.name, 'Huevo');
      expect(snapshot.steps.single.description, 'Batir');
      expect(snapshot.nutrition.calories, 200);
      expect(snapshot.isPublic, original.isPublic);
    });
  });

  group('recipeFormHasUnsavedChanges', () {
    test('ignores ingredient and step row keys', () {
      final original = RecipeFormData(
        title: 'Tortilla',
        servings: 2,
        ingredients: [
          IngredientFormItem(name: 'Huevo', quantity: 2, unit: 'unidad'),
        ],
        steps: [StepFormItem(description: 'Batir')],
      );
      final current = snapshotEditableRecipeFormData(original);
      expect(
        recipeFormHasUnsavedChanges(current: current, original: original),
        isFalse,
      );
    });

    test('detects title edits', () {
      final original = RecipeFormData(title: 'Tortilla');
      final current = snapshotEditableRecipeFormData(original)
        ..title = 'Paella';
      expect(
        recipeFormHasUnsavedChanges(current: current, original: original),
        isTrue,
      );
    });
  });

  group('RecipeFormScreen edit with assistant', () {
    testWidgets(
      'applies assistant edits to all editable fields, preserves non-editable state, and supports undo',
      (tester) async {
        final initialData = RecipeFormData(
          title: 'Tortilla clásica',
          servings: 4,
          prepTime: 10,
          cookTime: 20,
          tags: ['spanish'],
          ingredients: [
            IngredientFormItem(
              name: 'Patata',
              quantity: 4,
              unit: 'unidad',
              category: 'vegetables',
            ),
          ],
          steps: [StepFormItem(description: 'Freír las patatas')],
          nutrition: NutritionFormData(calories: 320),
          tips: 'Servir templada',
          isPublic: true,
        );

        final editedData = RecipeFormData(
          title: 'Tortilla para 6 con cebolla',
          servings: 6,
          prepTime: 15,
          cookTime: 25,
          origin: const RecipeOrigin(
            communityCode: 'GA',
            provinceCode: 'C',
            locality: 'Betanzos',
          ),
          tags: ['spanish', 'vegetarian', 'casera'],
          ingredients: [
            IngredientFormItem(
              name: 'Patata',
              quantity: 6,
              unit: 'unidad',
              category: 'vegetables',
            ),
            IngredientFormItem(
              name: 'Cebolla',
              quantity: 1,
              unit: 'unidad',
              category: 'vegetables',
            ),
          ],
          steps: [StepFormItem(description: 'Pochar las patatas con cebolla')],
          nutrition: NutritionFormData(calories: 350, protein: 14),
          tips: 'Dejar poco cuajada',
        );

        final fakeRepo = _FakeRecipeAssistantRepository(
          result: EditedRecipeResult(
            formData: editedData,
            adjustedAllergens: const ['lactose_free'],
          ),
        );
        final testProfile = Profile(
          id: 'u1',
          username: 'chef',
          allergens: const ['lactose_free'],
          cookingPreferences: const CookingPreferences(
            preferredOil: CookingOilKeys.sunflower,
            dietPattern: DietPatternKeys.vegetarian,
            dislikedIngredients: ['cilantro'],
            spiceLevel: SpiceLevelKeys.none,
            defaultServings: 3,
          ),
          createdAt: DateTime(2026),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              canEditOfflineProvider.overrideWithValue(true),
              isOfflineProvider.overrideWithValue(false),
              profileProvider.overrideWith(
                () => _FakeProfileNotifier(testProfile),
              ),
              recipeFormProvider.overrideWith(
                () => _FakeRecipeFormNotifier(initialData),
              ),
              recipeAssistantRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const MaterialApp(
              locale: Locale('es'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: RecipeFormScreen(recipeId: 'r1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Button appears right next to "Elegir foto".
        expect(find.text('Elegir foto'), findsOneWidget);
        expect(find.text('Editar receta con asistente'), findsOneWidget);

        // Open edit sheet.
        await tester.tap(find.text('Editar receta con asistente'));
        await tester.pumpAndSettle();

        expect(find.text('Editar receta con el asistente'), findsOneWidget);
        expect(find.text('Dictar'), findsOneWidget);

        // Enter instruction and apply.
        await tester.enterText(
          find.byType(TextField).last,
          'Hazla para 6 personas, añade cebolla y pon origen Betanzos',
        );
        await tester.pump();

        await tester.tap(find.text('Aplicar cambios'));
        await tester.pumpAndSettle();

        // Repository received the instruction, user allergens, and preferences.
        expect(
          fakeRepo.lastInstruction,
          'Hazla para 6 personas, añade cebolla y pon origen Betanzos',
        );
        expect(fakeRepo.lastUserAllergens, ['lactose_free']);
        expect(
          fakeRepo.lastCookingPreferences?.preferredOil,
          CookingOilKeys.sunflower,
        );
        expect(
          fakeRepo.lastCookingPreferences?.dietPattern,
          DietPatternKeys.vegetarian,
        );

        // Allergen adjustments dialog is shown; dismiss it.
        expect(
          find.text('Ingredientes adaptados a tus alergias e intolerancias'),
          findsOneWidget,
        );
        await tester.tap(find.text('Entendido'));
        await tester.pumpAndSettle();

        // All editable fields updated on the form and model.
        expect(initialData.title, 'Tortilla para 6 con cebolla');
        expect(initialData.servings, 6);
        expect(initialData.prepTime, 15);
        expect(initialData.cookTime, 25);
        expect(
          initialData.origin,
          const RecipeOrigin(
            communityCode: 'GA',
            provinceCode: 'C',
            locality: 'Betanzos',
          ),
        );
        expect(initialData.tags, ['spanish', 'vegetarian', 'casera']);
        expect(initialData.ingredients.map((e) => e.name), [
          'Patata',
          'Cebolla',
        ]);
        expect(
          initialData.steps.single.description,
          'Pochar las patatas con cebolla',
        );
        expect(initialData.tips, 'Dejar poco cuajada');
        expect(initialData.nutrition.calories, 350);
        expect(initialData.nutrition.protein, 14);

        // Non-editable state preserved.
        expect(initialData.isPublic, isTrue);

        // Updated values are visible in the UI.
        expect(find.text('Tortilla para 6 con cebolla'), findsOneWidget);
        expect(find.text('Betanzos · A Coruña, Galicia'), findsOneWidget);
        expect(
          find.text('Receta actualizada con el asistente'),
          findsOneWidget,
        );

        // Undo restores the previous values.
        await tester.tap(find.text('Deshacer'));
        await tester.pumpAndSettle();

        expect(initialData.title, 'Tortilla clásica');
        expect(initialData.servings, 4);
        expect(initialData.origin, isNull);
        expect(initialData.ingredients.map((e) => e.name), ['Patata']);
        expect(initialData.nutrition.calories, 320);
        expect(find.text('Tortilla clásica'), findsOneWidget);
      },
    );

    testWidgets('assistant success snackbar dismisses after a short delay', (
      tester,
    ) async {
      final initialData = RecipeFormData(title: 'Pasta', servings: 2);
      final fakeRepo = _FakeRecipeAssistantRepository(
        result: EditedRecipeResult(
          formData: RecipeFormData(title: 'Pasta al pesto', servings: 2),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            canEditOfflineProvider.overrideWithValue(true),
            isOfflineProvider.overrideWithValue(false),
            profileProvider.overrideWith(_FakeProfileNotifier.new),
            recipeFormProvider.overrideWith(
              () => _FakeRecipeFormNotifier(initialData),
            ),
            recipeAssistantRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RecipeFormScreen(recipeId: 'r1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Editar receta con asistente'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Añade pesto');
      await tester.pump();
      await tester.tap(find.text('Aplicar cambios'));
      await tester.pumpAndSettle();

      expect(find.text('Receta actualizada con el asistente'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.text('Receta actualizada con el asistente'), findsNothing);
      expect(find.text('Pasta al pesto'), findsOneWidget);
    });

    testWidgets(
      'keeps sheet open with text preserved when assistant call fails',
      (tester) async {
        final initialData = RecipeFormData(title: 'Pasta', servings: 2);
        final fakeRepo = _FakeRecipeAssistantRepository(
          error: Exception(recipeAssistantNotRecipeRequestKey),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              canEditOfflineProvider.overrideWithValue(true),
              isOfflineProvider.overrideWithValue(false),
              profileProvider.overrideWith(_FakeProfileNotifier.new),
              recipeFormProvider.overrideWith(
                () => _FakeRecipeFormNotifier(initialData),
              ),
              recipeAssistantRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const MaterialApp(
              locale: Locale('es'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: RecipeFormScreen(recipeId: 'r1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Editar receta con asistente'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField).last,
          'Cuéntame un chiste',
        );
        await tester.pump();

        await tester.tap(find.text('Aplicar cambios'));
        await tester.pumpAndSettle();

        // Sheet remains open with user's text and localized error.
        expect(find.text('Editar receta con el asistente'), findsOneWidget);
        expect(find.text('Cuéntame un chiste'), findsOneWidget);
        expect(
          find.text(
            'Solo puedo ayudarte a elaborar recetas. Describe un plato o una receta.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'shows allergen conflict dialog and keeps sheet open on allergen_conflict',
      (tester) async {
        final initialData = RecipeFormData(title: 'Tortilla', servings: 4);
        final fakeRepo = _FakeRecipeAssistantRepository(
          error: const RecipeAssistantAllergenConflictException(
            message: 'No se puede sin huevo.',
            conflictingAllergens: ['egg_free'],
          ),
        );
        final testProfile = Profile(
          id: 'u1',
          username: 'chef',
          allergens: const ['egg_free'],
          createdAt: DateTime(2026),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              canEditOfflineProvider.overrideWithValue(true),
              isOfflineProvider.overrideWithValue(false),
              profileProvider.overrideWith(
                () => _FakeProfileNotifier(testProfile),
              ),
              recipeFormProvider.overrideWith(
                () => _FakeRecipeFormNotifier(initialData),
              ),
              recipeAssistantRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const MaterialApp(
              locale: Locale('es'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: RecipeFormScreen(recipeId: 'r1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Editar receta con asistente'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField).last,
          'Añade 2 huevos extra',
        );
        await tester.pump();

        await tester.tap(find.text('Aplicar cambios'));
        await tester.pumpAndSettle();

        // Conflict dialog is shown naming the allergen.
        expect(find.text('No se puede crear la receta'), findsOneWidget);
        await tester.tap(find.text('Entendido'));
        await tester.pumpAndSettle();

        // Sheet remains open with user's instruction preserved.
        expect(find.text('Editar receta con el asistente'), findsOneWidget);
        expect(find.text('Añade 2 huevos extra'), findsOneWidget);
      },
    );
  });
}
