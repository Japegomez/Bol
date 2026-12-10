import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/locale/localized_data.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';
import 'package:meal_planner/core/supabase/models/shopping_item.dart';
import 'package:meal_planner/core/widgets/skeleton.dart';
import 'package:meal_planner/features/onboarding/presentation/onboarding_targets.dart';
import 'package:meal_planner/features/shopping/presentation/shopping_provider.dart';
import 'package:meal_planner/features/shopping/presentation/widgets/add_edit_item_sheet.dart';
import 'package:meal_planner/features/shopping/presentation/widgets/shopping_item_tile.dart';
import 'package:share_plus/share_plus.dart';

enum _ClearListAction { checked, all }

class ShoppingListScreen extends ConsumerWidget {
  const ShoppingListScreen({super.key});

  Future<void> _confirmClear(
    BuildContext context,
    WidgetRef ref, {
    required _ClearListAction action,
  }) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          action == _ClearListAction.checked
              ? l10n.clearCheckedTitle
              : l10n.clearListTitle,
        ),
        content: Text(
          action == _ClearListAction.checked
              ? l10n.clearCheckedConfirm
              : l10n.clearListConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.clear),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final notifier = ref.read(shoppingItemsProvider.notifier);
    if (action == _ClearListAction.checked) {
      await notifier.clearCheckedItems();
    } else {
      await notifier.clearList();
    }
  }

  Future<void> _shareList(
    BuildContext context,
    List<ShoppingItem> items,
  ) async {
    final unchecked = items.where((item) => !item.isChecked).toList();
    if (unchecked.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.shareListNothingToShare)),
      );
      return;
    }

    final grouped = groupShoppingItemsByCategory(unchecked);
    final text = formatShoppingListForShare(context.l10n, grouped);

    // iOS (especially iPad) requires an anchor rect for the share sheet.
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : const Rect.fromLTWH(0, 0, 1, 1);

    await SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: origin),
    );
  }

  Future<void> _openAddSheet(
    BuildContext context,
    WidgetRef ref, {
    required bool canEdit,
  }) async {
    final data = await AddEditItemSheet.show(context, canSave: canEdit);
    if (data == null) return;

    await ref
        .read(shoppingItemsProvider.notifier)
        .addManualItem(
          name: data['name'] as String,
          quantity: data['quantity'] as num?,
          unit: data['unit'] as String?,
          category: data['category'] as String?,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final itemsAsync = ref.watch(shoppingItemsProvider);
    final canEdit = ref.watch(canEditOfflineProvider);
    final items = itemsAsync.valueOrNull ?? const <ShoppingItem>[];
    final grouped = groupShoppingItemsByCategory(items);
    final isEmpty = items.isEmpty;
    final hasChecked = items.any((item) => item.isChecked);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shoppingListTitle),
        actions: [
          IconButton(
            key: OnboardingTargets.keyFor(OnboardingTarget.shoppingShareButton),
            onPressed: isEmpty ? null : () => _shareList(context, items),
            icon: const Icon(Icons.share_outlined),
            tooltip: l10n.shareListTooltip,
          ),
          PopupMenuButton<_ClearListAction>(
            enabled: !isEmpty && canEdit,
            tooltip: l10n.clearListTooltip,
            icon: const Icon(Icons.delete_sweep_outlined),
            onSelected: (action) => _confirmClear(context, ref, action: action),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _ClearListAction.checked,
                enabled: hasChecked,
                child: Text(l10n.clearCheckedItems),
              ),
              PopupMenuItem(
                value: _ClearListAction.all,
                child: Text(l10n.clearAllItems),
              ),
            ],
          ),
        ],
      ),
      body: itemsAsync.when(
        loading: () => const ShoppingListSkeleton(),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.shoppingListLoadError(error.toString())),
          ),
        ),
        data: (_) {
          if (isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.shoppingListEmpty,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.shoppingListEmptyHint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              for (final entry in grouped.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    localizedCategoryLabel(l10n, entry.key),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                for (final item in entry.value)
                  ShoppingItemTile(
                    item: item,
                    canEdit: canEdit,
                    onToggle: (checked) => ref
                        .read(shoppingItemsProvider.notifier)
                        .toggleItem(item.id, checked),
                    onEdit: (data) => ref
                        .read(shoppingItemsProvider.notifier)
                        .updateItem(
                          id: item.id,
                          name: data['name'] as String,
                          quantity: data['quantity'] as num?,
                          unit: data['unit'] as String?,
                          category: data['category'] as String?,
                        ),
                    onDelete: () => ref
                        .read(shoppingItemsProvider.notifier)
                        .deleteItem(item.id),
                  ),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        key: OnboardingTargets.keyFor(OnboardingTarget.shoppingAddFab),
        onPressed: canEdit
            ? () => _openAddSheet(context, ref, canEdit: canEdit)
            : null,
        tooltip: l10n.addItemTooltip,
        child: const Icon(Icons.add),
      ),
    );
  }
}
