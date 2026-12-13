import 'package:meal_planner/core/locale/localized_data.dart';
import 'package:meal_planner/features/recipes/domain/recipe_form_data.dart';
import 'package:meal_planner/features/recipes/domain/unit_mappings.dart';
import 'package:meal_planner/features/regions/domain/spain_regions.dart';

NutritionFormData nutritionFromAssistantJson(Map<String, dynamic> json) {
  return NutritionFormData(
    calories: _parseNonNegativeInt(json['calories']),
    protein: _parseNonNegativeInt(json['protein']),
    carbohydrates: _parseNonNegativeInt(json['carbohydrates']),
    fat: _parseNonNegativeInt(json['fat']),
    fiber: _parseNonNegativeInt(json['fiber']),
  );
}

RecipeFormData recipeFromAssistantJson(Map<String, dynamic> json) {
  final steps = stepsFromAssistantJson(json['steps']);
  final tags = tagsFromAssistantJson(json['tags']);
  final title = (json['title'] as String? ?? '').trim();
  final tips = (json['tips'] as String? ?? '').trim();
  final usesFryingOil = recipeUsesFryingOil(
    title: title,
    tips: tips,
    steps: steps.map((step) => step.description),
  );
  final ingredients = ingredientsFromAssistantJson(
    json['ingredients'],
    usesFryingOil: usesFryingOil,
  );

  return RecipeFormData(
    title: title,
    servings: _parseServings(json['servings']),
    prepTime: _parseOptionalInt(json['prepTime']),
    cookTime: _parseOptionalInt(json['cookTime']),
    tags: tags,
    ingredients: ingredients.isEmpty ? [IngredientFormItem()] : ingredients,
    steps: steps.isEmpty ? [StepFormItem()] : steps,
    nutrition: nutritionFromAssistantJson(
      Map<String, dynamic>.from(json['nutrition'] as Map? ?? const {}),
    ),
    tips: tips,
  );
}

RecipeOrigin? originFromAssistantJson(dynamic raw) {
  if (raw is! Map) return null;
  final map = Map<String, dynamic>.from(raw);
  final communityCode = map['communityCode']?.toString().trim().toUpperCase();
  final provinceCodeRaw = map['provinceCode']?.toString().trim().toUpperCase();
  final provinceCode = (provinceCodeRaw == null || provinceCodeRaw.isEmpty)
      ? null
      : provinceCodeRaw;
  final locality = map['locality']?.toString();
  return RecipeOrigin.fromCodes(
    communityCode,
    provinceCode,
    locality: locality,
  );
}

/// Maps tags returned by `edit_recipe`, preserving both suggested keys and
/// custom user tags.
List<String> editedTagsFromAssistantJson(dynamic raw) {
  if (raw is! List) return [];
  final tags = <String>[];
  for (final entry in raw) {
    if (entry is! String) continue;
    final trimmed = entry.trim();
    if (trimmed.isEmpty) continue;
    tags.add(trimmed);
  }
  return sortedRecipeTags(tags);
}

/// Maps a full recipe returned by `edit_recipe` into editable [RecipeFormData].
///
/// Unlike [recipeFromAssistantJson], preserves explicit ingredient names (no
/// generic oil rewriting or cooking-water filtering), custom tags, and origin.
/// When [previousIngredients] is provided, matching rows keep their
/// [IngredientFormItem.isIncluded] (optional shopping) state.
RecipeFormData editedRecipeFromAssistantJson(
  Map<String, dynamic> json, {
  List<IngredientFormItem>? previousIngredients,
}) {
  final steps = stepsFromAssistantJson(json['steps']);
  final tags = editedTagsFromAssistantJson(json['tags']);
  final title = (json['title'] as String? ?? '').trim();
  final tips = (json['tips'] as String? ?? '').trim();
  var ingredients = ingredientsFromAssistantJson(
    json['ingredients'],
    normalizeGenericOil: false,
    filterCookingWater: false,
  );
  ingredients = preserveIngredientInclusion(
    previous: previousIngredients ?? const [],
    edited: ingredients,
  );

  return RecipeFormData(
    title: title,
    servings: _parseServings(json['servings']),
    prepTime: _parseOptionalInt(json['prepTime']),
    cookTime: _parseOptionalInt(json['cookTime']),
    origin: originFromAssistantJson(json['origin']),
    tags: tags,
    ingredients: ingredients.isEmpty ? [IngredientFormItem()] : ingredients,
    steps: steps.isEmpty ? [StepFormItem()] : steps,
    nutrition: nutritionFromAssistantJson(
      Map<String, dynamic>.from(json['nutrition'] as Map? ?? const {}),
    ),
    tips: tips,
  );
}

/// Keeps optional-ingredient inclusion flags across an assistant edit.
///
/// Match key: normalized name. Values from the assistant JSON (`isIncluded`)
/// win when present; otherwise the previous flag is reused.
List<IngredientFormItem> preserveIngredientInclusion({
  required List<IngredientFormItem> previous,
  required List<IngredientFormItem> edited,
}) {
  if (previous.isEmpty || edited.isEmpty) return edited;

  final previousByName = <String, IngredientFormItem>{};
  for (final item in previous) {
    final key = item.name.trim().toLowerCase();
    if (key.isEmpty) continue;
    previousByName.putIfAbsent(key, () => item);
  }

  for (final item in edited) {
    if (!item.isOptional) {
      item.isIncluded = true;
      continue;
    }
    final prior = previousByName[item.name.trim().toLowerCase()];
    if (prior != null && prior.isOptional) {
      item.isIncluded = prior.isIncluded;
    }
  }
  return edited;
}

/// Deep copy of editable fields with fresh row keys (used for Undo).
RecipeFormData snapshotEditableRecipeFormData(RecipeFormData source) {
  return RecipeFormData(
    title: source.title,
    servings: source.servings,
    prepTime: source.prepTime,
    cookTime: source.cookTime,
    origin: source.origin,
    tags: List<String>.from(source.tags),
    ingredients: [
      for (final item in source.ingredients)
        IngredientFormItem(
          name: item.name,
          quantity: item.quantity,
          unit: item.unit,
          category: item.category,
          customUnit: item.customUnit,
          useCustomUnit: item.useCustomUnit,
          isOptional: item.isOptional,
          isIncluded: item.isIncluded,
          isToTaste: item.isToTaste,
        ),
    ],
    steps: [
      for (final step in source.steps)
        StepFormItem(
          description: step.description,
          isOptional: step.isOptional,
        ),
    ],
    nutrition: NutritionFormData(
      calories: source.nutrition.calories,
      protein: source.nutrition.protein,
      carbohydrates: source.nutrition.carbohydrates,
      fat: source.nutrition.fat,
      fiber: source.nutrition.fiber,
    ),
    tips: source.tips,
    isPublic: source.isPublic,
    existingPhotoPath: source.existingPhotoPath,
    removePhoto: source.removePhoto,
    pendingPhoto: source.pendingPhoto,
    forkedFromId: source.forkedFromId,
  );
}

bool recipeFormHasUnsavedChanges({
  required RecipeFormData current,
  required RecipeFormData original,
}) {
  if (current.title.trim() != original.title.trim()) return true;
  if (current.servings != original.servings) return true;
  if (current.prepTime != original.prepTime) return true;
  if (current.cookTime != original.cookTime) return true;
  if (current.origin != original.origin) return true;
  if (current.tips.trim() != original.tips.trim()) return true;
  if (current.isPublic != original.isPublic) return true;
  if (current.removePhoto != original.removePhoto) return true;
  if (current.existingPhotoPath != original.existingPhotoPath) return true;
  if (current.pendingPhoto?.path != original.pendingPhoto?.path) return true;
  if (!_sameStringLists(current.tags, original.tags)) return true;
  if (!_sameIngredients(current.ingredients, original.ingredients)) {
    return true;
  }
  if (!_sameSteps(current.steps, original.steps)) return true;
  if (current.nutrition.calories != original.nutrition.calories ||
      current.nutrition.protein != original.nutrition.protein ||
      current.nutrition.carbohydrates != original.nutrition.carbohydrates ||
      current.nutrition.fat != original.nutrition.fat ||
      current.nutrition.fiber != original.nutrition.fiber) {
    return true;
  }
  return false;
}

bool _sameStringLists(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameIngredients(List<IngredientFormItem> a, List<IngredientFormItem> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    final left = a[i];
    final right = b[i];
    if (left.name.trim() != right.name.trim() ||
        left.quantity != right.quantity ||
        left.unit != right.unit ||
        left.category != right.category ||
        left.customUnit.trim() != right.customUnit.trim() ||
        left.useCustomUnit != right.useCustomUnit ||
        left.isOptional != right.isOptional ||
        left.isIncluded != right.isIncluded ||
        left.isToTaste != right.isToTaste) {
      return false;
    }
  }
  return true;
}

bool _sameSteps(List<StepFormItem> a, List<StepFormItem> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].description.trim() != b[i].description.trim() ||
        a[i].isOptional != b[i].isOptional) {
      return false;
    }
  }
  return true;
}

String detectedLangFromAssistantJson(Map<String, dynamic> json) {
  final lang = (json['detectedLang'] as String? ?? '').trim().toLowerCase();
  if (lang.isEmpty) return 'es';
  return lang.split('-').first;
}

List<IngredientFormItem> ingredientsFromAssistantJson(
  dynamic raw, {
  bool usesFryingOil = false,
  bool normalizeGenericOil = true,
  bool filterCookingWater = true,
}) {
  if (raw is! List) return [];

  return raw
      .whereType<Map<Object?, Object?>>()
      .map((entry) {
        final map = Map<String, dynamic>.from(entry);
        final rawName = map['name'] as String? ?? '';
        final normalizedName = normalizeGenericOil
            ? normalizeAssistantOilName(rawName, usesFryingOil: usesFryingOil)
            : rawName;
        final name = _formatIngredientName(normalizedName);
        if (name.isEmpty ||
            (filterCookingWater && _isCookingWaterIngredient(name))) {
          return null;
        }

        final isToTaste = map['isToTaste'] == true;
        final rawUnit = map['unit'] as String?;
        final normalizedUnit = normalizeUnit(rawUnit);
        final useCustomUnit =
            normalizedUnit != null && !predefinedUnits.contains(normalizedUnit);

        final isOptional = map['isOptional'] == true;
        return IngredientFormItem(
          name: name,
          quantity: isToTaste ? null : _parseNum(map['quantity']),
          unit: useCustomUnit ? defaultIngredientUnit : normalizedUnit,
          category: normalizeCategoryKey(map['category'] as String?),
          customUnit: useCustomUnit ? normalizedUnit : '',
          useCustomUnit: useCustomUnit,
          isOptional: isOptional,
          isIncluded: isOptional ? map['isIncluded'] != false : true,
          isToTaste: isToTaste,
        );
      })
      .whereType<IngredientFormItem>()
      .toList();
}

String _formatIngredientName(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return trimmed;
  return trimmed[0].toUpperCase() + trimmed.substring(1);
}

/// True when the recipe likely deep-fries or fries in abundant oil.
bool recipeUsesFryingOil({
  required String title,
  required String tips,
  required Iterable<String> steps,
}) {
  // Ignore stir-fry / salteados so they keep EVOO by default.
  final haystack = '$title\n$tips\n${steps.join('\n')}'
      .toLowerCase()
      .replaceAll(RegExp(r'stir[-\s]?fry(?:ing)?'), '')
      .replaceAll(RegExp(r'saltear|salteado|wok'), '');
  final fryingPatterns = <RegExp>[
    RegExp(r'\b(deep[-\s]?fry|deep[-\s]?frying|french\s+fries)\b'),
    RegExp(r'\bfry(?:ing)?\b'),
    RegExp(r'\bfried\b'),
    RegExp(r'\bfre[ií]r\b'),
    RegExp(r'\bfre[ií]d[oa]s?\b'),
    RegExp(r'\bfritura\b'),
    RegExp(r'\bfreidora\b'),
    RegExp(r'\ben\s+aceite\s+(bien\s+)?caliente\b'),
    RegExp(r'\baceite\s+abundante\b'),
    RegExp(r'\bfrire\b'),
    RegExp(r'\bfitto\b'),
    RegExp(r'\bfritare\b'),
  ];
  return fryingPatterns.any((pattern) => pattern.hasMatch(haystack));
}

/// Rewrites generic oil names to EVOO by default, or sunflower oil for frying.
String normalizeAssistantOilName(String raw, {required bool usesFryingOil}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return trimmed;

  final normalized = _foldOilName(trimmed);
  final isGenericOil =
      normalized == 'aceite' ||
      normalized == 'oil' ||
      normalized == 'olio' ||
      normalized == 'óleo' ||
      normalized == 'oleo' ||
      normalized == 'oli' ||
      normalized == 'olio di oliva' ||
      normalized == 'aceite de oliva' ||
      normalized == 'olive oil' ||
      normalized == 'óleo de oliva' ||
      normalized == 'oleo de oliva' ||
      normalized == 'oli doliva' ||
      normalized == 'oli d oliva';

  if (!isGenericOil) return trimmed;

  if (usesFryingOil) {
    return _oilNameForLanguage(trimmed, frying: true);
  }
  return _oilNameForLanguage(trimmed, frying: false);
}

String _foldOilName(String value) {
  return value
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('à', 'a')
      .replaceAll('ä', 'a')
      .replaceAll('é', 'e')
      .replaceAll('è', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ì', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ò', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ù', 'u')
      .replaceAll("'", ' ')
      .replaceAll('’', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _oilNameForLanguage(String sample, {required bool frying}) {
  final folded = _foldOilName(sample);
  if (folded.contains('oil') || folded == 'oil') {
    return frying ? 'Sunflower oil' : 'Extra virgin olive oil';
  }
  if (folded.contains('olio') || folded == 'olio') {
    return frying ? 'Olio di girasole' : 'Olio extravergine di oliva';
  }
  if (folded.contains('azeite') ||
      folded.contains('óleo') ||
      folded.contains('oleo')) {
    return frying ? 'Óleo de girassol' : 'Azeite de oliva virgem extra';
  }
  if (folded == 'oli' ||
      folded.startsWith('oli ') ||
      folded.contains('oli d')) {
    return frying ? 'Oli de gira-sol' : 'Oli d\'oliva verge extra';
  }
  return frying ? 'Aceite de girasol' : 'Aceite de oliva virgen extra';
}

bool _isCookingWaterIngredient(String name) {
  final normalized = name.trim().toLowerCase();
  if (normalized.isEmpty) return false;

  final cookingWaterPatterns = <RegExp>[
    RegExp(
      r'^agua\s+(para|de)\s+(cocer|hervir|ebullir|coccion|cocción|bano|baño|vapor)',
    ),
    RegExp(r'^aigua\s+(per|de)\s+(coure|bullir|vapor)'),
    RegExp(r'^auga\s+(para|de)\s+(cocer|fervir|vapor)'),
    RegExp(r'^ura\s+(egiteko|fermintzeko)'),
    RegExp(r'^água\s+para\s+(cozer|ferver|vapor)'),
    RegExp(r'^water\s+for\s+(boiling|cooking|blanching|steaming)'),
    RegExp(r'^agua\s+hirviendo'),
    RegExp(r'^boiling\s+water'),
  ];

  return cookingWaterPatterns.any((pattern) => pattern.hasMatch(normalized));
}

List<StepFormItem> stepsFromAssistantJson(dynamic raw) {
  if (raw is! List) return [];

  return raw
      .whereType<Map<Object?, Object?>>()
      .map((entry) {
        final map = Map<String, dynamic>.from(entry);
        final description = (map['description'] as String? ?? '').trim();
        if (description.isEmpty) return null;
        return StepFormItem(
          description: description,
          isOptional: map['isOptional'] == true,
        );
      })
      .whereType<StepFormItem>()
      .toList();
}

/// Whether a form section already has user content (ignores empty placeholders).
bool recipeFormSectionHasContent({
  Iterable<IngredientFormItem>? ingredients,
  Iterable<StepFormItem>? steps,
}) {
  if (ingredients != null) {
    return ingredients.any((item) => item.name.trim().isNotEmpty);
  }
  if (steps != null) {
    return steps.any((step) => step.description.trim().isNotEmpty);
  }
  return false;
}

List<IngredientFormItem> mergeParsedIngredients({
  required List<IngredientFormItem> current,
  required List<IngredientFormItem> parsed,
  required bool replace,
}) {
  final incoming = parsed.isEmpty ? <IngredientFormItem>[] : parsed;
  if (incoming.isEmpty) {
    return current.isEmpty ? [IngredientFormItem()] : current;
  }
  if (replace || !recipeFormSectionHasContent(ingredients: current)) {
    return List<IngredientFormItem>.from(incoming);
  }
  final kept = current.where((item) => item.name.trim().isNotEmpty).toList();
  return [...kept, ...incoming];
}

List<StepFormItem> mergeParsedSteps({
  required List<StepFormItem> current,
  required List<StepFormItem> parsed,
  required bool replace,
}) {
  final incoming = parsed.isEmpty ? <StepFormItem>[] : parsed;
  if (incoming.isEmpty) {
    return current.isEmpty ? [StepFormItem()] : current;
  }
  if (replace || !recipeFormSectionHasContent(steps: current)) {
    return List<StepFormItem>.from(incoming);
  }
  final kept = current
      .where((step) => step.description.trim().isNotEmpty)
      .toList();
  return [...kept, ...incoming];
}

List<String> tagsFromAssistantJson(dynamic raw) {
  if (raw is! List) return [];

  final tags = <String>[];
  for (final entry in raw) {
    if (entry is! String) continue;
    final normalized = normalizeTagKey(entry.trim());
    if (normalized.isEmpty) continue;
    if (suggestedRecipeTagKeys.contains(normalized) &&
        !tags.contains(normalized)) {
      tags.add(normalized);
    }
  }
  return sortedRecipeTags(tags);
}

/// Replaces suggested chips with the assistant result and keeps custom tags.
List<String> mergeAssistantTags({
  required Iterable<String> currentTags,
  required Iterable<String> assistantTags,
}) {
  final suggested = tagsFromAssistantJson(assistantTags.toList());
  final merged = [...suggested];
  for (final entry in currentTags) {
    final normalized = normalizeTagKey(entry.trim());
    if (normalized.isEmpty || suggestedRecipeTagKeys.contains(normalized)) {
      continue;
    }
    if (!merged.contains(normalized)) {
      merged.add(normalized);
    }
  }
  return sortedRecipeTags(merged);
}

int _parseServings(dynamic value) {
  if (value is int && value >= 1) return value;
  if (value is num && value >= 1) return value.round();
  return 4;
}

int? _parseOptionalInt(dynamic value) {
  if (value == null) return null;
  if (value is int && value >= 0) return value;
  if (value is num && value >= 0) return value.round();
  return null;
}

num? _parseNum(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  if (value is String) return num.tryParse(value.replaceAll(',', '.'));
  return null;
}

/// Nutrition values are whole numbers only (round half away from zero via round).
int? _parseNonNegativeInt(dynamic value) {
  final parsed = _parseNum(value);
  if (parsed == null || parsed < 0) return null;
  return parsed.round();
}
