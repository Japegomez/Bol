import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/recipes/data/recipe_assistant_repository.dart';
import 'package:meal_planner/features/recipes/domain/recipe_assistant_mapper.dart';
import 'package:meal_planner/features/recipes/domain/recipe_form_data.dart';

void main() {
  group('buildParseIngredientsBody / buildParseStepsBody', () {
    test('builds parse_ingredients body with trimmed text', () {
      expect(buildParseIngredientsBody('  2 eggs  '), {
        'mode': 'parse_ingredients',
        'text': '2 eggs',
      });
    });

    test('builds parse_steps body with trimmed text', () {
      expect(buildParseStepsBody('  Mix well  '), {
        'mode': 'parse_steps',
        'text': 'Mix well',
      });
    });
  });

  group('validateDictateParseText', () {
    test('rejects empty text', () {
      expect(validateDictateParseText('   '), recipeAssistantMissingInputKey);
    });

    test('rejects oversized text', () {
      final long = 'a' * (maxRecipeDictateTextLength + 1);
      expect(validateDictateParseText(long), recipeAssistantPromptTooLongKey);
    });

    test('accepts valid text', () {
      expect(validateDictateParseText('200 g flour'), isNull);
    });
  });

  group('mergeParsedIngredients', () {
    test('replaces when section is empty placeholders', () {
      final current = [IngredientFormItem()];
      final parsed = [IngredientFormItem(name: 'Huevo', quantity: 2)];
      final merged = mergeParsedIngredients(
        current: current,
        parsed: parsed,
        replace: false,
      );
      expect(merged, hasLength(1));
      expect(merged.first.name, 'Huevo');
    });

    test('appends when section has content and replace is false', () {
      final current = [IngredientFormItem(name: 'Sal')];
      final parsed = [IngredientFormItem(name: 'Pimienta')];
      final merged = mergeParsedIngredients(
        current: current,
        parsed: parsed,
        replace: false,
      );
      expect(merged.map((e) => e.name), ['Sal', 'Pimienta']);
    });

    test('replaces when replace is true', () {
      final current = [IngredientFormItem(name: 'Sal')];
      final parsed = [IngredientFormItem(name: 'Pimienta')];
      final merged = mergeParsedIngredients(
        current: current,
        parsed: parsed,
        replace: true,
      );
      expect(merged.map((e) => e.name), ['Pimienta']);
    });
  });

  group('mergeParsedSteps', () {
    test('appends non-empty steps', () {
      final current = [StepFormItem(description: 'Corta')];
      final parsed = [StepFormItem(description: 'Mezcla')];
      final merged = mergeParsedSteps(
        current: current,
        parsed: parsed,
        replace: false,
      );
      expect(merged.map((e) => e.description), ['Corta', 'Mezcla']);
    });

    test('replaces empty placeholders without asking', () {
      final current = [StepFormItem()];
      final parsed = [StepFormItem(description: 'Hornea')];
      final merged = mergeParsedSteps(
        current: current,
        parsed: parsed,
        replace: false,
      );
      expect(merged.map((e) => e.description), ['Hornea']);
    });
  });

  group('ingredientsFromAssistantJson / stepsFromAssistantJson', () {
    test('maps ingredient maps', () {
      final items = ingredientsFromAssistantJson([
        {
          'name': 'patata',
          'quantity': 3,
          'unit': 'unidad',
          'category': 'vegetables',
          'isOptional': false,
          'isToTaste': false,
        },
      ]);
      expect(items, hasLength(1));
      expect(items.first.name, 'Patata');
      expect(items.first.quantity, 3);
    });

    test('maps step maps', () {
      final steps = stepsFromAssistantJson([
        {'description': ' Remueve ', 'isOptional': true},
      ]);
      expect(steps, hasLength(1));
      expect(steps.first.description, 'Remueve');
      expect(steps.first.isOptional, isTrue);
    });
  });
}
