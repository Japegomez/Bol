import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/supabase/models/shopping_item.dart';
import 'package:meal_planner/features/shopping/presentation/shopping_provider.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

ShoppingItem _recipeItem({
  required String id,
  String name = 'Huevo',
  required num quantity,
  required String unit,
  String category = 'Huevos y lácteos',
  bool isChecked = false,
  bool isManual = false,
  DateTime? createdAt,
}) {
  return ShoppingItem(
    id: id,
    shoppingListId: 'list-id',
    name: name,
    quantity: quantity,
    unit: unit,
    category: category,
    isChecked: isChecked,
    isManual: isManual,
    createdAt: createdAt ?? DateTime(2026),
  );
}

void main() {
  test('consolidates recipe items with singular and plural units', () {
    final items = consolidateShoppingItems([
      _recipeItem(id: 'one-egg', quantity: 1, unit: 'unidad'),
      _recipeItem(id: 'five-eggs', quantity: 5, unit: 'unidades'),
    ]);

    expect(items, hasLength(1));
    expect(items.single.quantity, 6);
    expect(items.single.unit, 'unidad');
  });

  test('groupShoppingItemsByCategory keeps item position when checked', () {
    final before = [
      _recipeItem(id: '1', name: 'Ajo', quantity: 2, unit: 'unidad'),
      _recipeItem(id: '2', name: 'Cebolla', quantity: 1, unit: 'unidad'),
      _recipeItem(id: '3', name: 'Tomate', quantity: 3, unit: 'unidad'),
    ];

    final after = [before[0].copyWith(isChecked: true), before[1], before[2]];

    final groupedBefore = groupShoppingItemsByCategory(before);
    final groupedAfter = groupShoppingItemsByCategory(after);

    expect(groupedBefore.values.single.map((i) => i.name).toList(), [
      'Ajo',
      'Cebolla',
      'Tomate',
    ]);
    expect(groupedAfter.values.single.map((i) => i.name).toList(), [
      'Ajo',
      'Cebolla',
      'Tomate',
    ]);
    expect(groupedAfter.values.single.first.isChecked, isTrue);
  });

  test(
    'groupShoppingItemsByCategory keeps stable order for same-name items when checked',
    () {
      final itemsBefore = [
        _recipeItem(
          id: 'b',
          name: 'Tomate',
          quantity: 2,
          unit: 'unidad',
          createdAt: DateTime(2026, 1, 2),
        ),
        _recipeItem(
          id: 'a',
          name: 'Tomate',
          quantity: 200,
          unit: 'g',
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
      final itemsAfter = [
        itemsBefore[0],
        itemsBefore[1].copyWith(isChecked: true),
      ];

      final groupedBefore = groupShoppingItemsByCategory(itemsBefore);
      final groupedAfter = groupShoppingItemsByCategory(itemsAfter);

      expect(groupedBefore.values.single.map((i) => i.id).toList(), ['a', 'b']);
      expect(groupedAfter.values.single.map((i) => i.id).toList(), ['a', 'b']);
    },
  );

  test('formatShoppingListForShare omits checked items', () {
    final l10n = lookupAppLocalizations(const Locale('es'));
    final grouped = groupShoppingItemsByCategory([
      _recipeItem(
        id: '1',
        name: 'Ajo',
        quantity: 1,
        unit: 'unidad',
        isChecked: true,
      ),
      _recipeItem(id: '2', name: 'Cebolla', quantity: 2, unit: 'unidad'),
    ]);

    final text = formatShoppingListForShare(l10n, grouped);

    expect(text.contains('cebolla'), isTrue);
    expect(text.contains('ajo'), isFalse);
  });
}
