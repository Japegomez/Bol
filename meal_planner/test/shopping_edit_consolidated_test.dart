import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/local_db/local_cache_store.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';
import 'package:meal_planner/core/supabase/models/household.dart';
import 'package:meal_planner/core/supabase/models/shopping_item.dart';
import 'package:meal_planner/features/household/presentation/household_provider.dart';
import 'package:meal_planner/features/shopping/data/shopping_repository.dart';
import 'package:meal_planner/features/shopping/presentation/shopping_list_screen.dart';
import 'package:meal_planner/features/shopping/presentation/shopping_provider.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

class _FakeShoppingRepository extends ShoppingRepository {
  _FakeShoppingRepository(this._items) : super(LocalCacheStore.disabled());

  final List<ShoppingItem> _items;
  final List<String> deletedIds = [];
  bool? lastClearPlanSlot;

  @override
  Future<List<ShoppingItem>> getItemsForList(String listId) async {
    return List.of(_items);
  }

  @override
  Future<ShoppingItem> updateItem({
    required String id,
    required String name,
    num? quantity,
    String? unit,
    String? category,
    bool clearPlanSlot = false,
    String? householdId,
  }) async {
    lastClearPlanSlot = clearPlanSlot;
    final index = _items.indexWhere((item) => item.id == id);
    final existing = _items[index];
    final updated = existing.copyWith(
      name: name,
      quantity: quantity,
      unit: unit,
      category: category,
      planSlotId: clearPlanSlot ? null : existing.planSlotId,
      ingredientId: clearPlanSlot ? null : existing.ingredientId,
    );
    _items[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteItem(String id, {String? householdId}) async {
    deletedIds.add(id);
    _items.removeWhere((item) => item.id == id);
  }
}

class _TestHouseholdNotifier extends HouseholdNotifier {
  @override
  Future<Household?> build() async => null;
}

class _TestShoppingItemsNotifier extends ShoppingItemsNotifier {
  _TestShoppingItemsNotifier(this._initialItems);

  final List<ShoppingItem> _initialItems;

  @override
  Future<List<ShoppingItem>> build() async => List.of(_initialItems);
}

ShoppingItem _item({
  required String id,
  String name = 'Huevo',
  num? quantity = 2,
  String? unit = 'unidad',
  String? category = 'Huevos y lácteos',
  bool isChecked = false,
  String? planSlotId,
}) {
  return ShoppingItem(
    id: id,
    shoppingListId: 'list-1',
    name: name,
    quantity: quantity,
    unit: unit,
    category: category,
    isChecked: isChecked,
    isManual: false,
    planSlotId: planSlotId,
    createdAt: DateTime(2026),
  );
}

void main() {
  testWidgets(
    'editing a consolidated shopping item updates total quantity and removes redundant rows',
    (tester) async {
      final initialItems = [
        _item(id: 'item-1', quantity: 2, unit: 'unidad', planSlotId: 'slot-a'),
        _item(
          id: 'item-2',
          quantity: 4,
          unit: 'unidades',
          planSlotId: 'slot-b',
        ),
        _item(
          id: 'item-3',
          name: 'Leche',
          quantity: 1,
          unit: 'l',
          planSlotId: 'slot-a',
        ),
      ];
      final fakeRepo = _FakeShoppingRepository(List.of(initialItems));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            shoppingRepositoryProvider.overrideWithValue(fakeRepo),
            canEditOfflineProvider.overrideWithValue(true),
            currentHouseholdProvider.overrideWith(_TestHouseholdNotifier.new),
            shoppingItemsProvider.overrideWith(
              () => _TestShoppingItemsNotifier(initialItems),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ShoppingListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Consolidated item shows 2 + 4 = 6 unidades de huevo.
      expect(find.text('6 unidades de huevo'), findsOneWidget);

      // Long-press opens the edit sheet even for consolidated items.
      await tester.longPress(find.text('6 unidades de huevo'));
      await tester.pumpAndSettle();

      // Quantity field is prefilled with the consolidated quantity (6).
      expect(find.text('6'), findsOneWidget);

      // Update quantity to 3 and save.
      final quantityField = find.widgetWithText(TextFormField, '6');
      await tester.enterText(quantityField, '3');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      // Displayed quantity is now 3, redundant row was deleted, planSlot cleared.
      expect(find.text('3 unidades de huevo'), findsOneWidget);
      expect(find.text('6 unidades de huevo'), findsNothing);
      expect(fakeRepo.deletedIds, ['item-2']);
      expect(fakeRepo.lastClearPlanSlot, isTrue);
      // Unrelated item remains untouched.
      expect(find.text('1l de leche'), findsOneWidget);
    },
  );
}
