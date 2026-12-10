import 'package:flutter/material.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';

enum RecipeCreationMethod { manual, dictate, photo }

Future<RecipeCreationMethod?> showRecipeCreationOptionsSheet(
  BuildContext context,
) {
  final l10n = context.l10n;
  return showModalBottomSheet<RecipeCreationMethod>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final colorScheme = theme.colorScheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.createRecipeOptionsTitle,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                color: colorScheme.primaryContainer,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () =>
                      Navigator.pop(sheetContext, RecipeCreationMethod.photo),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          size: 36,
                          color: colorScheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.createRecipeHeritageBanner.toUpperCase(),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.createRecipeFromPhoto,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.createRecipeFromPhotoSubtitle,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.mic_none),
                title: Text(l10n.createRecipeWithAssistant),
                subtitle: Text(l10n.createRecipeWithAssistantSubtitle),
                onTap: () =>
                    Navigator.pop(sheetContext, RecipeCreationMethod.dictate),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.createRecipeManual),
                subtitle: Text(l10n.createRecipeManualSubtitle),
                onTap: () =>
                    Navigator.pop(sheetContext, RecipeCreationMethod.manual),
              ),
            ],
          ),
        ),
      );
    },
  );
}
