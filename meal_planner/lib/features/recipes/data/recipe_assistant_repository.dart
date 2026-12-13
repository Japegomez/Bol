import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/core/locale/localized_data.dart';
import 'package:meal_planner/core/offline/network_status.dart';
import 'package:meal_planner/core/supabase/supabase_client.dart';
import 'package:meal_planner/features/profile/domain/cooking_preferences.dart';
import 'package:meal_planner/features/recipes/domain/recipe_assistant_mapper.dart';
import 'package:meal_planner/features/recipes/domain/recipe_form_data.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const recipeAssistantNotRecipeRequestKey = 'recipeAssistantNotRecipeRequest';
const recipeAssistantRateLimitedKey = 'recipeAssistantRateLimited';
const recipeAssistantDailyLimitKey = 'recipeAssistantDailyLimitReached';
const recipeAssistantTooFastKey = 'recipeAssistantTooFast';
const recipeAssistantServiceAtCapacityKey = 'recipeAssistantServiceAtCapacity';
const recipeAssistantFailedKey = 'recipeAssistantFailed';
const recipeAssistantOfflineKey = 'recipeAssistantOffline';
const recipeAssistantNotConfiguredKey = 'recipeAssistantNotConfigured';
const recipeAssistantTimeoutKey = 'recipeAssistantTimeout';
const recipeAssistantPromptTooLongKey = 'recipeAssistantPromptTooLong';
const recipeAssistantMissingInputKey = 'recipeAssistantMissingInput';
const recipeAssistantImageTooLargeKey = 'recipeAssistantImageTooLarge';
const recipeAssistantInvalidImageKey = 'recipeAssistantInvalidImage';
const recipeAssistantAllergenConflictKey = 'recipeAssistantAllergenConflict';

/// Maximum characters allowed in the recipe assistant prompt.
const maxRecipeAssistantPromptLength = 3000;

/// Maximum characters allowed when dictating ingredients/steps for parsing.
const maxRecipeDictateTextLength = 3000;

const _parseSectionTimeout = Duration(seconds: 90);

/// Max raw image bytes after client-side pick/compress (~1 MB).
const maxRecipeAssistantImageBytes = 1024 * 1024;

/// Maximum photos the recipe assistant accepts in one request.
const maxRecipeAssistantImages = 4;

const _allowedImageMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

/// Client timeouts aligned with the Edge Function budget (~240s total).
const _recipeGenerationTimeout = Duration(seconds: 210);
const _nutritionGenerationTimeout = Duration(seconds: 200);
const _tagsGenerationTimeout = Duration(seconds: 90);

/// A single photo attached to a recipe-assistant prompt.
class RecipeAssistantImageInput {
  const RecipeAssistantImageInput({
    required this.bytes,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String mimeType;
}

/// Input from the recipe assistant prompt sheet (text and/or up to 4 images).
class RecipeAssistantPromptInput {
  const RecipeAssistantPromptInput({
    this.prompt = '',
    this.images = const [],
    this.userAllergens = const [],
    this.cookingPreferences,
    this.transcribe = false,
  });

  final String prompt;
  final List<RecipeAssistantImageInput> images;
  final List<String> userAllergens;
  final CookingPreferences? cookingPreferences;

  /// Transcribe the photographed recipe as written (family notebooks, cards)
  /// instead of adapting it; [prompt] is then only a note for the assistant.
  final bool transcribe;

  bool get hasText => prompt.trim().isNotEmpty;
  bool get hasImage => images.isNotEmpty;
  bool get hasContent => hasText || hasImage;
}

class GeneratedRecipeResult {
  const GeneratedRecipeResult({
    required this.formData,
    required this.sourceLang,
    this.allergenAdjustments = const [],
    this.adjustedAllergens = const [],
  });

  final RecipeFormData formData;
  final String sourceLang;
  final List<String> allergenAdjustments;
  final List<String> adjustedAllergens;
}

class EditedRecipeResult {
  const EditedRecipeResult({
    required this.formData,
    this.allergenAdjustments = const [],
    this.adjustedAllergens = const [],
  });

  final RecipeFormData formData;
  final List<String> allergenAdjustments;
  final List<String> adjustedAllergens;
}

/// Thrown when the edge function reports that the requested recipe cannot be
/// prepared without one of the user's allergens (e.g. egg in a tortilla).
class RecipeAssistantAllergenConflictException implements Exception {
  const RecipeAssistantAllergenConflictException({
    required this.message,
    this.conflictingAllergens = const [],
  });

  final String message;
  final List<String> conflictingAllergens;

  @override
  String toString() => message;
}

/// Validates prompt/image before calling the edge function.
/// Returns an error localization key, or `null` if valid.
String? validateRecipeAssistantInput(RecipeAssistantPromptInput input) {
  final trimmed = input.prompt.trim();
  if (trimmed.isEmpty && !input.hasImage) {
    return recipeAssistantMissingInputKey;
  }
  if (trimmed.length > maxRecipeAssistantPromptLength) {
    return recipeAssistantPromptTooLongKey;
  }
  if (!input.hasImage) return null;

  if (input.images.length > maxRecipeAssistantImages) {
    return recipeAssistantInvalidImageKey;
  }

  for (final image in input.images) {
    final mime = image.mimeType.toLowerCase().trim();
    if (!_allowedImageMimeTypes.contains(mime) || image.bytes.isEmpty) {
      return recipeAssistantInvalidImageKey;
    }
    if (image.bytes.length > maxRecipeAssistantImageBytes) {
      return recipeAssistantImageTooLargeKey;
    }
  }
  return null;
}

/// Builds the JSON body for `generate_recipe` (testable without network).
Map<String, dynamic> buildGenerateRecipeBody(RecipeAssistantPromptInput input) {
  final body = <String, dynamic>{
    'mode': 'generate_recipe',
    'prompt': input.prompt.trim(),
    if (input.transcribe) 'transcribe': true,
  };
  if (input.userAllergens.isNotEmpty) {
    body['userAllergens'] = input.userAllergens;
  }
  final cookingPreferences = input.cookingPreferences;
  if (cookingPreferences != null) {
    body['cookingPreferences'] = cookingPreferences.toAssistantJson();
  }
  if (input.hasImage) {
    body['images'] = [
      for (final image in input.images)
        {
          'imageBase64': base64Encode(image.bytes),
          'imageMimeType': image.mimeType.toLowerCase().trim(),
        },
    ];
  }
  return body;
}

/// Builds the JSON body for `generate_tags` (testable without network).
Map<String, dynamic> buildGenerateTagsBody({
  required String title,
  required int servings,
  required List<IngredientFormItem> ingredients,
  List<StepFormItem> steps = const [],
  int? prepTime,
  int? cookTime,
  String? tips,
  List<String>? existingTags,
}) {
  final validIngredients = ingredients
      .where((item) => item.name.trim().isNotEmpty)
      .toList();
  final validSteps = steps
      .where((step) => step.description.trim().isNotEmpty)
      .toList();
  final validExistingTags = tagsFromAssistantJson(existingTags ?? const []);
  final trimmedTips = tips?.trim() ?? '';

  return {
    'mode': 'generate_tags',
    'title': title.trim(),
    'servings': servings,
    'ingredients': [
      for (final item in validIngredients)
        {
          'name': item.name.trim(),
          'quantity': item.isToTaste ? null : item.quantity,
          'unit': item.isToTaste ? null : item.effectiveUnit,
          'category': item.category,
          'isOptional': item.isOptional,
          'isToTaste': item.isToTaste,
        },
    ],
    'steps': [
      for (final step in validSteps)
        {'description': step.description.trim(), 'isOptional': step.isOptional},
    ],
    'prepTime': ?prepTime,
    'cookTime': ?cookTime,
    if (trimmedTips.isNotEmpty) 'tips': trimmedTips,
    if (validExistingTags.isNotEmpty) 'existingTags': validExistingTags,
  };
}

/// Builds the JSON body for `edit_recipe` (testable without network).
Map<String, dynamic> buildEditRecipeBody({
  required RecipeFormData recipe,
  required String instruction,
  List<String> userAllergens = const [],
  CookingPreferences? cookingPreferences,
}) {
  final origin = recipe.origin;
  final body = <String, dynamic>{
    'mode': 'edit_recipe',
    'instruction': instruction.trim(),
    'recipe': {
      'title': recipe.title.trim(),
      'servings': recipe.servings < 1 ? 1 : recipe.servings,
      'prepTime': recipe.prepTime,
      'cookTime': recipe.cookTime,
      'tips': recipe.tips.trim().isEmpty ? null : recipe.tips.trim(),
      'origin': origin == null
          ? null
          : {
              'communityCode': origin.communityCode,
              'provinceCode': origin.provinceCode,
              'locality': origin.locality,
            },
      'tags': [
        for (final tag in recipe.tags)
          if (tag.trim().isNotEmpty) tag.trim(),
      ],
      'ingredients': [
        for (final item in recipe.validIngredients)
          {
            'name': item.name.trim(),
            'quantity': item.isToTaste ? null : item.quantity,
            'unit': item.isToTaste ? null : item.effectiveUnit,
            'category': item.category,
            'isOptional': item.isOptional,
            'isIncluded': item.isOptional ? item.isIncluded : true,
            'isToTaste': item.isToTaste,
          },
      ],
      'steps': [
        for (final step in recipe.validSteps)
          {
            'description': step.description.trim(),
            'isOptional': step.isOptional,
          },
      ],
      'nutrition': {
        'calories': recipe.nutrition.calories,
        'protein': recipe.nutrition.protein,
        'carbohydrates': recipe.nutrition.carbohydrates,
        'fat': recipe.nutrition.fat,
        'fiber': recipe.nutrition.fiber,
      },
    },
  };
  if (userAllergens.isNotEmpty) {
    body['userAllergens'] = userAllergens;
  }
  if (cookingPreferences != null) {
    body['cookingPreferences'] = cookingPreferences.toAssistantJson();
  }
  return body;
}

String? validateRecipeEditInstruction(String instruction) {
  final trimmed = instruction.trim();
  if (trimmed.isEmpty) return recipeAssistantMissingInputKey;
  if (trimmed.length > maxRecipeAssistantPromptLength) {
    return recipeAssistantPromptTooLongKey;
  }
  return null;
}

Map<String, dynamic> buildParseIngredientsBody(String text) {
  return {'mode': 'parse_ingredients', 'text': text.trim()};
}

Map<String, dynamic> buildParseStepsBody(String text) {
  return {'mode': 'parse_steps', 'text': text.trim()};
}

String? validateDictateParseText(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return recipeAssistantMissingInputKey;
  if (trimmed.length > maxRecipeDictateTextLength) {
    return recipeAssistantPromptTooLongKey;
  }
  return null;
}

class RecipeAssistantRepository {
  Future<GeneratedRecipeResult> generateRecipe(
    RecipeAssistantPromptInput input,
  ) async {
    await _ensureOnline();

    final validationError = validateRecipeAssistantInput(input);
    if (validationError != null) {
      throw Exception(validationError);
    }

    final data = await _invoke(
      body: buildGenerateRecipeBody(input),
      timeout: _recipeGenerationTimeout,
    );

    final recipeMap = data['recipe'];
    if (recipeMap is! Map) {
      throw Exception(recipeAssistantFailedKey);
    }

    final recipeJson = Map<String, dynamic>.from(recipeMap);
    final allergenAdjustments = _parseAllergenStringList(
      recipeJson['allergenAdjustments'],
    );
    final adjustedAllergens = resolveAdjustedAllergens(
      parsedKeys: _parseAllergenStringList(recipeJson['adjustedAllergens']),
      allergenAdjustments: allergenAdjustments,
      userAllergens: input.userAllergens,
      title: recipeJson['title']?.toString() ?? '',
    );
    return GeneratedRecipeResult(
      formData: recipeFromAssistantJson(recipeJson),
      sourceLang: detectedLangFromAssistantJson(recipeJson),
      allergenAdjustments: allergenAdjustments,
      adjustedAllergens: adjustedAllergens,
    );
  }

  Future<EditedRecipeResult> editRecipe({
    required RecipeFormData recipe,
    required String instruction,
    List<String> userAllergens = const [],
    CookingPreferences? cookingPreferences,
  }) async {
    await _ensureOnline();

    final validationError = validateRecipeEditInstruction(instruction);
    if (validationError != null) {
      throw Exception(validationError);
    }

    final data = await _invoke(
      body: buildEditRecipeBody(
        recipe: recipe,
        instruction: instruction,
        userAllergens: userAllergens,
        cookingPreferences: cookingPreferences,
      ),
      timeout: _recipeGenerationTimeout,
    );

    final recipeMap = data['recipe'];
    if (recipeMap is! Map) {
      throw Exception(recipeAssistantFailedKey);
    }

    final recipeJson = Map<String, dynamic>.from(recipeMap);
    final allergenAdjustments = _parseAllergenStringList(
      recipeJson['allergenAdjustments'],
    );
    final adjustedAllergens = resolveAdjustedAllergens(
      parsedKeys: _parseAllergenStringList(recipeJson['adjustedAllergens']),
      allergenAdjustments: allergenAdjustments,
      userAllergens: userAllergens,
      title: recipeJson['title']?.toString() ?? '',
    );

    return EditedRecipeResult(
      formData: editedRecipeFromAssistantJson(
        recipeJson,
        previousIngredients: recipe.ingredients,
      ),
      allergenAdjustments: allergenAdjustments,
      adjustedAllergens: adjustedAllergens,
    );
  }

  Future<NutritionFormData> generateNutrition({
    required String title,
    required int servings,
    required List<IngredientFormItem> ingredients,
    NutritionFormData? existingNutrition,
  }) async {
    await _ensureOnline();

    final validIngredients = ingredients
        .where((item) => item.name.trim().isNotEmpty)
        .toList();
    if (validIngredients.isEmpty) {
      throw Exception(recipeAssistantFailedKey);
    }

    final existingPayload = existingNutrition?.toAssistantPayload();

    final data = await _invoke(
      body: {
        'mode': 'generate_nutrition',
        'title': title.trim(),
        'servings': servings,
        'ingredients': validIngredients
            .map(
              (item) => {
                'name': item.name.trim(),
                'quantity': item.isToTaste ? null : item.quantity,
                'unit': item.isToTaste ? null : item.effectiveUnit,
                'category': item.category,
                'isOptional': item.isOptional,
                'isToTaste': item.isToTaste,
              },
            )
            .toList(),
        'existingNutrition': ?existingPayload,
      },
      timeout: _nutritionGenerationTimeout,
    );

    final nutritionMap = data['nutrition'];
    if (nutritionMap is! Map) {
      throw Exception(recipeAssistantFailedKey);
    }

    return nutritionFromAssistantJson(Map<String, dynamic>.from(nutritionMap));
  }

  Future<List<String>> generateTags({
    required String title,
    required int servings,
    required List<IngredientFormItem> ingredients,
    List<StepFormItem> steps = const [],
    int? prepTime,
    int? cookTime,
    String? tips,
    List<String>? existingTags,
  }) async {
    await _ensureOnline();

    final validIngredients = ingredients
        .where((item) => item.name.trim().isNotEmpty)
        .toList();
    if (validIngredients.isEmpty) {
      throw Exception(recipeAssistantFailedKey);
    }

    final data = await _invoke(
      body: buildGenerateTagsBody(
        title: title,
        servings: servings,
        ingredients: validIngredients,
        steps: steps,
        prepTime: prepTime,
        cookTime: cookTime,
        tips: tips,
        existingTags: existingTags,
      ),
      timeout: _tagsGenerationTimeout,
    );

    return tagsFromAssistantJson(data['tags']);
  }

  Future<List<IngredientFormItem>> parseIngredientsFromText(String text) async {
    await _ensureOnline();

    final validationError = validateDictateParseText(text);
    if (validationError != null) {
      throw Exception(validationError);
    }

    final data = await _invoke(
      body: buildParseIngredientsBody(text),
      timeout: _parseSectionTimeout,
    );

    final ingredients = ingredientsFromAssistantJson(data['ingredients']);
    if (ingredients.isEmpty) {
      throw Exception(recipeAssistantFailedKey);
    }
    return ingredients;
  }

  Future<List<StepFormItem>> parseStepsFromText(String text) async {
    await _ensureOnline();

    final validationError = validateDictateParseText(text);
    if (validationError != null) {
      throw Exception(validationError);
    }

    final data = await _invoke(
      body: buildParseStepsBody(text),
      timeout: _parseSectionTimeout,
    );

    final steps = stepsFromAssistantJson(data['steps']);
    if (steps.isEmpty) {
      throw Exception(recipeAssistantFailedKey);
    }
    return steps;
  }

  /// Invokes the edge function and normalizes both transport and application
  /// errors into the localized keys used by the UI.
  ///
  /// Note: `functions_client` throws [FunctionException] on any non-2xx
  /// response, so the specific error codes returned by the function body are
  /// read from [FunctionException.details].
  Future<Map<String, dynamic>> _invoke({
    required Map<String, dynamic> body,
    required Duration timeout,
  }) async {
    try {
      final response = await supabase.functions
          .invoke('recipe-assistant', body: body)
          .timeout(timeout);

      final data = response.data;
      if (data is! Map) {
        throw Exception(recipeAssistantFailedKey);
      }
      return Map<String, dynamic>.from(data);
    } on TimeoutException {
      throw Exception(recipeAssistantTimeoutKey);
    } on FunctionException catch (e) {
      _throwRecipeAssistantFunctionError(e.status, e.details);
    }
  }

  Future<void> _ensureOnline() async {
    if (!await NetworkStatus.isOnline) {
      throw Exception(recipeAssistantOfflineKey);
    }
  }
}

List<String> _parseAllergenStringList(dynamic raw) {
  if (raw is! List) return const [];
  return raw
      .map((e) => e?.toString().trim())
      .whereType<String>()
      .where((e) => e.isNotEmpty)
      .toList();
}

/// Prefers explicit [parsedKeys]; shares catalog normalization and title-based
/// inference with [inferAdjustedAllergens].
List<String> resolveAdjustedAllergens({
  required List<String> parsedKeys,
  required List<String> allergenAdjustments,
  required List<String> userAllergens,
  String title = '',
}) {
  return inferAdjustedAllergens(
    adjustedAllergens: parsedKeys,
    allergenAdjustments: allergenAdjustments,
    userAllergens: userAllergens,
    title: title,
  );
}

/// Normalizes edge-function error payloads (Map or JSON string).
Map<String, dynamic>? _functionErrorDetails(dynamic details) {
  if (details is Map) {
    return Map<String, dynamic>.from(details);
  }
  if (details is String) {
    final trimmed = details.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // Not JSON — ignore.
    }
  }
  return null;
}

/// Maps edge-function HTTP status / error payload to UI localization keys.
String mapRecipeAssistantFunctionError(int status, dynamic details) {
  final detailMap = _functionErrorDetails(details);
  final errorCode = detailMap?['error']?.toString();

  if (errorCode == 'allergen_conflict') {
    return recipeAssistantAllergenConflictKey;
  }
  if (errorCode == 'not_a_recipe_request') {
    return recipeAssistantNotRecipeRequestKey;
  }
  // Bare 422 without a known code: keep legacy behavior for older clients,
  // but only when there is no parsable error field.
  if (status == 422 && errorCode == null) {
    return recipeAssistantNotRecipeRequestKey;
  }
  if (errorCode == 'prompt_too_long') {
    return recipeAssistantPromptTooLongKey;
  }
  if (errorCode == 'missing_input' || errorCode == 'missing_prompt') {
    return recipeAssistantMissingInputKey;
  }
  if (errorCode == 'image_too_large') {
    return recipeAssistantImageTooLargeKey;
  }
  if (errorCode == 'invalid_image' || errorCode == 'too_many_images') {
    return recipeAssistantInvalidImageKey;
  }
  if (errorCode == 'too_fast') {
    return recipeAssistantTooFastKey;
  }
  if (errorCode == 'daily_limit_reached') {
    return recipeAssistantDailyLimitKey;
  }
  if (errorCode == 'service_at_capacity' || errorCode == 'quota_check_failed') {
    return recipeAssistantServiceAtCapacityKey;
  }
  if (status == 429 || errorCode == 'rate_limited') {
    return recipeAssistantRateLimitedKey;
  }
  if (status == 503 || errorCode == 'not_configured') {
    return recipeAssistantNotConfiguredKey;
  }
  return recipeAssistantFailedKey;
}

/// Throws a typed [RecipeAssistantAllergenConflictException] for the
/// `allergen_conflict` error code, otherwise throws an [Exception] carrying the
/// localized error key resolved by [mapRecipeAssistantFunctionError].
Never _throwRecipeAssistantFunctionError(int status, dynamic details) {
  final detailMap = _functionErrorDetails(details);
  final errorCode = detailMap?['error']?.toString();
  if (errorCode == 'allergen_conflict') {
    final message =
        detailMap?['message']?.toString() ?? recipeAssistantAllergenConflictKey;
    final conflicting = detailMap?['conflictingAllergens'] is List
        ? (detailMap!['conflictingAllergens'] as List<dynamic>)
              .map((e) => e.toString())
              .toList()
        : const <String>[];
    throw RecipeAssistantAllergenConflictException(
      message: message,
      conflictingAllergens: conflicting,
    );
  }
  throw Exception(mapRecipeAssistantFunctionError(status, details));
}

final recipeAssistantRepositoryProvider = Provider<RecipeAssistantRepository>((
  ref,
) {
  return RecipeAssistantRepository();
});

class RecipeAssistantDraft {
  const RecipeAssistantDraft({
    required this.formData,
    required this.sourceLang,
    this.allergenAdjustments = const [],
    this.adjustedAllergens = const [],
  });

  final RecipeFormData formData;
  final String sourceLang;
  final List<String> allergenAdjustments;
  final List<String> adjustedAllergens;
}

final recipeAssistantDraftProvider = StateProvider<RecipeAssistantDraft?>(
  (ref) => null,
);
