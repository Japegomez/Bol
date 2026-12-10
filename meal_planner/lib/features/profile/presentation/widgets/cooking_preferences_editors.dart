import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/locale/localized_data.dart';
import 'package:meal_planner/features/profile/domain/cooking_preferences.dart';
import 'package:meal_planner/features/profile/presentation/cooking_preferences_labels.dart';

typedef AllergensChanged = void Function(Set<String> allergens);
typedef PreferencesChanged = void Function(CookingPreferences preferences);

class AllergiesPreferencesEditor extends StatelessWidget {
  const AllergiesPreferencesEditor({
    required this.allergens,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final Set<String> allergens;
  final AllergensChanged onChanged;
  final bool enabled;

  List<String> get _customAllergens {
    final customs = allergens.where(isCustomAllergenKey).toList()..sort();
    return customs;
  }

  Future<void> _addCustom(BuildContext context) async {
    if (!enabled) return;
    if (_customAllergens.length >= maxCustomAllergens) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.customAllergyLimitReached)),
      );
      return;
    }

    final l10n = context.l10n;
    final controller = TextEditingController();
    String? fieldError;

    final result = await showAdaptiveDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(l10n.customAllergyDialogTitle),
              content: TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                maxLength: maxCustomAllergenLabelLength,
                decoration: InputDecoration(
                  hintText: l10n.customAllergyHint,
                  errorText: fieldError,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final encoded = encodeCustomAllergen(controller.text);
                    if (encoded == null) {
                      setDialogState(() {
                        fieldError = l10n.customAllergyInvalid;
                      });
                      return;
                    }
                    if (hasEquivalentCustomAllergen(allergens, encoded)) {
                      setDialogState(() {
                        fieldError = l10n.customAllergyDuplicate;
                      });
                      return;
                    }
                    Navigator.pop(dialogContext, encoded);
                  },
                  child: Text(l10n.add),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      onChanged({...allergens, result});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.allergiesHint, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        for (final key in allergenTagKeys)
          CheckboxListTile(
            value: allergens.contains(key),
            title: Text(allergenLabel(l10n, key)),
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: !enabled
                ? null
                : (checked) {
                    final next = {...allergens};
                    if (checked == true) {
                      next.add(key);
                    } else {
                      next.remove(key);
                    }
                    onChanged(next);
                  },
          ),
        for (final customKey in _customAllergens)
          CheckboxListTile(
            value: true,
            title: Text(allergenLabel(l10n, customKey)),
            controlAffinity: ListTileControlAffinity.leading,
            secondary: IconButton(
              icon: const Icon(Icons.close),
              onPressed: !enabled
                  ? null
                  : () {
                      final next = {...allergens}..remove(customKey);
                      onChanged(next);
                    },
            ),
            onChanged: !enabled
                ? null
                : (checked) {
                    if (checked != true) {
                      final next = {...allergens}..remove(customKey);
                      onChanged(next);
                    }
                  },
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: enabled ? () => _addCustom(context) : null,
            icon: const Icon(Icons.add),
            label: Text(l10n.customAllergyAdd),
          ),
        ),
      ],
    );
  }
}

class OilPreferencesEditor extends StatefulWidget {
  const OilPreferencesEditor({
    required this.preferences,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final CookingPreferences preferences;
  final PreferencesChanged onChanged;
  final bool enabled;

  @override
  State<OilPreferencesEditor> createState() => _OilPreferencesEditorState();
}

class _OilPreferencesEditorState extends State<OilPreferencesEditor> {
  late final TextEditingController _preferredOther;
  late final TextEditingController _fryingOther;

  @override
  void initState() {
    super.initState();
    _preferredOther = TextEditingController(
      text: otherOilSubstance(widget.preferences.preferredOil) ?? '',
    );
    _fryingOther = TextEditingController(
      text: otherOilSubstance(widget.preferences.fryingOil) ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant OilPreferencesEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final preferredSubstance =
        otherOilSubstance(widget.preferences.preferredOil) ?? '';
    if (_preferredOther.text != preferredSubstance &&
        isOtherOilKey(widget.preferences.preferredOil)) {
      _preferredOther.text = preferredSubstance;
    }
    final fryingSubstance =
        otherOilSubstance(widget.preferences.fryingOil) ?? '';
    if (_fryingOther.text != fryingSubstance &&
        isOtherOilKey(widget.preferences.fryingOil)) {
      _fryingOther.text = fryingSubstance;
    }
  }

  @override
  void dispose() {
    _preferredOther.dispose();
    _fryingOther.dispose();
    super.dispose();
  }

  void _setPreferred(String key) {
    widget.onChanged(widget.preferences.copyWith(preferredOil: key));
  }

  void _setFrying(String key) {
    widget.onChanged(widget.preferences.copyWith(fryingOil: key));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final preferredIsOther = isOtherOilKey(widget.preferences.preferredOil);
    final fryingIsOther = isOtherOilKey(widget.preferences.fryingOil);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.preferredOilLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        RadioGroup<String>(
          groupValue: preferredIsOther
              ? CookingOilKeys.otherPrefix
              : widget.preferences.preferredOil,
          onChanged: (value) {
            if (!widget.enabled || value == null) return;
            if (value == CookingOilKeys.otherPrefix) {
              final encoded = encodeOtherOil(
                _preferredOther.text.isEmpty ? 'custom' : _preferredOther.text,
              );
              _setPreferred(encoded ?? '${CookingOilKeys.otherPrefix}custom');
              return;
            }
            _setPreferred(value);
          },
          child: Column(
            children: [
              for (final key in CookingOilKeys.catalog)
                RadioListTile<String>(
                  value: key,
                  title: Text(cookingOilLabel(l10n, key)),
                  enabled: widget.enabled,
                ),
              RadioListTile<String>(
                value: CookingOilKeys.otherPrefix,
                title: Text(l10n.oilOther),
                enabled: widget.enabled,
              ),
            ],
          ),
        ),
        if (preferredIsOther)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _preferredOther,
              enabled: widget.enabled,
              decoration: InputDecoration(
                labelText: l10n.oilOtherHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                final encoded = encodeOtherOil(value);
                if (encoded != null) _setPreferred(encoded);
              },
            ),
          ),
        const SizedBox(height: 8),
        Text(
          l10n.fryingOilLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        RadioGroup<String>(
          groupValue: fryingIsOther
              ? CookingOilKeys.otherPrefix
              : widget.preferences.fryingOil,
          onChanged: (value) {
            if (!widget.enabled || value == null) return;
            if (value == CookingOilKeys.otherPrefix) {
              final encoded = encodeOtherOil(
                _fryingOther.text.isEmpty ? 'custom' : _fryingOther.text,
              );
              _setFrying(encoded ?? '${CookingOilKeys.otherPrefix}custom');
              return;
            }
            _setFrying(value);
          },
          child: Column(
            children: [
              RadioListTile<String>(
                value: CookingOilKeys.sameAsDefault,
                title: Text(l10n.sameAsPreferredOil),
                enabled: widget.enabled,
              ),
              for (final key in CookingOilKeys.catalog)
                RadioListTile<String>(
                  value: key,
                  title: Text(cookingOilLabel(l10n, key)),
                  enabled: widget.enabled,
                ),
              RadioListTile<String>(
                value: CookingOilKeys.otherPrefix,
                title: Text(l10n.oilOther),
                enabled: widget.enabled,
              ),
            ],
          ),
        ),
        if (fryingIsOther)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _fryingOther,
              enabled: widget.enabled,
              decoration: InputDecoration(
                labelText: l10n.oilOtherHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                final encoded = encodeOtherOil(value);
                if (encoded != null) _setFrying(encoded);
              },
            ),
          ),
      ],
    );
  }
}

class DietPreferencesEditor extends StatelessWidget {
  const DietPreferencesEditor({
    required this.preferences,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final CookingPreferences preferences;
  final PreferencesChanged onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return RadioGroup<String>(
      groupValue: preferences.dietPattern,
      onChanged: (value) {
        if (!enabled || value == null) return;
        onChanged(preferences.copyWith(dietPattern: value));
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final key in DietPatternKeys.all)
            RadioListTile<String>(
              value: key,
              title: Text(dietPatternLabel(l10n, key)),
              enabled: enabled,
            ),
        ],
      ),
    );
  }
}

class ExtrasPreferencesEditor extends StatelessWidget {
  const ExtrasPreferencesEditor({
    required this.preferences,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final CookingPreferences preferences;
  final PreferencesChanged onChanged;
  final bool enabled;

  Future<void> _addDisliked(BuildContext context) async {
    if (!enabled) return;
    if (preferences.dislikedIngredients.length >= maxDislikedIngredients) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.dislikedIngredientLimitReached)),
      );
      return;
    }

    final l10n = context.l10n;
    final controller = TextEditingController();
    String? fieldError;

    final result = await showAdaptiveDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(l10n.dislikedIngredientDialogTitle),
              content: TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                maxLength: maxDislikedIngredientLength,
                decoration: InputDecoration(
                  hintText: l10n.dislikedIngredientsHint,
                  errorText: fieldError,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final encoded = encodeDislikedIngredient(controller.text);
                    if (encoded == null) {
                      setDialogState(() {
                        fieldError = l10n.dislikedIngredientInvalid;
                      });
                      return;
                    }
                    Navigator.pop(dialogContext, encoded);
                  },
                  child: Text(l10n.add),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null) return;
    final next = normalizeDislikedIngredients([
      ...preferences.dislikedIngredients,
      result,
    ]);
    onChanged(preferences.copyWith(dislikedIngredients: next));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.dislikedIngredientsLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          l10n.dislikedIngredientsHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in preferences.dislikedIngredients)
              InputChip(
                label: Text(item),
                onDeleted: !enabled
                    ? null
                    : () {
                        final next = preferences.dislikedIngredients
                            .where((e) => e != item)
                            .toList();
                        onChanged(
                          preferences.copyWith(dislikedIngredients: next),
                        );
                      },
              ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: enabled ? () => _addDisliked(context) : null,
            icon: const Icon(Icons.add),
            label: Text(l10n.dislikedIngredientAdd),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.spiceLevelLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        RadioGroup<String>(
          groupValue: preferences.spiceLevel,
          onChanged: (value) {
            if (!enabled || value == null) return;
            onChanged(preferences.copyWith(spiceLevel: value));
          },
          child: Column(
            children: [
              for (final key in SpiceLevelKeys.all)
                RadioListTile<String>(
                  value: key,
                  title: Text(spiceLevelLabel(l10n, key)),
                  enabled: enabled,
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.defaultServingsLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: preferences.defaultServings.toString(),
          enabled: enabled,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(border: OutlineInputBorder()),
          onChanged: (value) {
            final parsed = int.tryParse(value);
            if (parsed == null) return;
            onChanged(
              preferences.copyWith(
                defaultServings: normalizeDefaultServings(parsed),
              ),
            );
          },
        ),
      ],
    );
  }
}
