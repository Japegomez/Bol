import 'package:flutter/material.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/locale/localized_data.dart';

/// Collapsible section showing a recipe's category/tag chips on demand.
class RecipeCategoriesDropdown extends StatelessWidget {
  const RecipeCategoriesDropdown({required this.tags, super.key});

  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    final normalizedTags = sortedRecipeTags(tags);
    if (normalizedTags.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const ValueKey('recipe-categories-dropdown'),
          leading: const Icon(Icons.label_outline),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  l10n.recipeCategoriesSection,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${normalizedTags.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          expandedAlignment: Alignment.centerLeft,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: normalizedTags
                  .map((tag) => Chip(label: Text(localizedTagLabel(l10n, tag))))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
