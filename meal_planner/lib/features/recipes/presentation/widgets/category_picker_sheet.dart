import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/locale/localized_data.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

/// Short text for the selected categories, or `null` when there are none.
String? categoryFilterLabel(AppLocalizations l10n, Set<String> tags) {
  if (tags.isEmpty) return null;
  final labels = tags.map((tag) => localizedTagLabel(l10n, tag)).toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  if (labels.length <= 2) return labels.join(', ');
  return '${labels.take(2).join(', ')} +${labels.length - 2}';
}

/// Opens a bottom sheet letting the user pick recipe categories/tags from
/// [tagsProvider].
///
/// Returns the selected tag keys when confirmed, or `null` when dismissed.
Future<Set<String>?> showCategoryPickerSheet(
  BuildContext context, {
  required ProviderListenable<AsyncValue<Set<String>>> tagsProvider,
  required Set<String> initialTags,
}) {
  return showModalBottomSheet<Set<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CategoryPickerSheet(
      tagsProvider: tagsProvider,
      initialTags: initialTags,
    ),
  );
}

class _CategoryPickerSheet extends ConsumerStatefulWidget {
  const _CategoryPickerSheet({
    required this.tagsProvider,
    required this.initialTags,
  });

  final ProviderListenable<AsyncValue<Set<String>>> tagsProvider;
  final Set<String> initialTags;

  @override
  ConsumerState<_CategoryPickerSheet> createState() =>
      _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends ConsumerState<_CategoryPickerSheet> {
  late final Set<String> _selected = Set<String>.from(widget.initialTags);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tagsAsync = ref.watch(widget.tagsProvider);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.exploreCategoriesTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (_selected.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(_selected.clear),
                      child: Text(l10n.clearTags),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: tagsAsync.when(
                  data: (tags) {
                    final allTags = {...tags, ..._selected}.toList()
                      ..sort(
                        (a, b) =>
                            localizedTagLabel(l10n, a).toLowerCase().compareTo(
                              localizedTagLabel(l10n, b).toLowerCase(),
                            ),
                      );
                    if (allTags.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          l10n.exploreCategoriesEmpty,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }
                    return SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: allTags
                            .map(
                              (tag) => FilterChip(
                                label: Text(localizedTagLabel(l10n, tag)),
                                selected: _selected.contains(tag),
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selected.add(tag);
                                    } else {
                                      _selected.remove(tag);
                                    }
                                  });
                                },
                              ),
                            )
                            .toList(),
                      ),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      l10n.errorWithMessage('$error'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const ValueKey('explore-categories-apply'),
                onPressed: () =>
                    Navigator.of(context).pop(Set<String>.from(_selected)),
                child: Text(l10n.exploreCategoriesApply),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
