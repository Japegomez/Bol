/// Cooking preferences used by the first-run quiz, profile editor, and
/// recipe assistant (`generate_recipe`).
class CookingPreferences {
  const CookingPreferences({
    this.preferredOil = CookingOilKeys.evoo,
    this.fryingOil = CookingOilKeys.sameAsDefault,
    this.dietPattern = DietPatternKeys.omnivore,
    this.dislikedIngredients = const [],
    this.spiceLevel = SpiceLevelKeys.mild,
    this.defaultServings = 4,
    this.preferencesOnboardingCompletedAt,
  });

  final String preferredOil;
  final String fryingOil;
  final String dietPattern;
  final List<String> dislikedIngredients;
  final String spiceLevel;
  final int defaultServings;
  final DateTime? preferencesOnboardingCompletedAt;

  bool get preferencesOnboardingCompleted =>
      preferencesOnboardingCompletedAt != null;

  String get resolvedFryingOil =>
      fryingOil == CookingOilKeys.sameAsDefault ? preferredOil : fryingOil;

  CookingPreferences copyWith({
    String? preferredOil,
    String? fryingOil,
    String? dietPattern,
    List<String>? dislikedIngredients,
    String? spiceLevel,
    int? defaultServings,
    DateTime? preferencesOnboardingCompletedAt,
    bool clearPreferencesOnboardingCompletedAt = false,
  }) {
    return CookingPreferences(
      preferredOil: preferredOil ?? this.preferredOil,
      fryingOil: fryingOil ?? this.fryingOil,
      dietPattern: dietPattern ?? this.dietPattern,
      dislikedIngredients: dislikedIngredients ?? this.dislikedIngredients,
      spiceLevel: spiceLevel ?? this.spiceLevel,
      defaultServings: defaultServings ?? this.defaultServings,
      preferencesOnboardingCompletedAt: clearPreferencesOnboardingCompletedAt
          ? null
          : (preferencesOnboardingCompletedAt ??
                this.preferencesOnboardingCompletedAt),
    );
  }

  Map<String, dynamic> toAssistantJson() {
    return {
      'preferredOil': preferredOil,
      'fryingOil': resolvedFryingOil,
      'dietPattern': dietPattern,
      'dislikedIngredients': dislikedIngredients,
      'spiceLevel': spiceLevel,
      'defaultServings': defaultServings,
    };
  }

  factory CookingPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CookingPreferences();

    final dislikedRaw = json['dislikedIngredients'];
    final disliked = dislikedRaw is List
        ? dislikedRaw
              .map((e) => e?.toString() ?? '')
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];

    final completedRaw = json['preferencesOnboardingCompletedAt'];
    DateTime? completedAt;
    if (completedRaw != null) {
      completedAt = DateTime.tryParse(completedRaw.toString());
    }

    return CookingPreferences(
      preferredOil: normalizePreferredOilKey(json['preferredOil']?.toString()),
      fryingOil: normalizeFryingOilKey(json['fryingOil']?.toString()),
      dietPattern: normalizeDietPatternKey(json['dietPattern']?.toString()),
      dislikedIngredients: normalizeDislikedIngredients(disliked),
      spiceLevel: normalizeSpiceLevelKey(json['spiceLevel']?.toString()),
      defaultServings: normalizeDefaultServings(json['defaultServings']),
      preferencesOnboardingCompletedAt: completedAt,
    );
  }

  Map<String, dynamic> toDbUpdate({required bool markOnboardingComplete}) {
    return {
      'preferred_oil': preferredOil,
      'frying_oil': fryingOil,
      'diet_pattern': dietPattern,
      'disliked_ingredients': dislikedIngredients,
      'spice_level': spiceLevel,
      'default_servings': defaultServings,
      if (markOnboardingComplete)
        'preferences_onboarding_completed_at': DateTime.now()
            .toUtc()
            .toIso8601String(),
    };
  }
}

abstract final class CookingOilKeys {
  static const evoo = 'evoo';
  static const olive = 'olive';
  static const sunflower = 'sunflower';
  static const coconut = 'coconut';
  static const seed = 'seed';
  static const sameAsDefault = 'same_as_default';
  static const otherPrefix = 'other:';

  /// Catalog keys shown as radio options (excludes [sameAsDefault] and other).
  static const catalog = [evoo, olive, sunflower, coconut, seed];
}

abstract final class DietPatternKeys {
  static const omnivore = 'omnivore';
  static const vegetarian = 'vegetarian';
  static const vegan = 'vegan';
  static const pescatarian = 'pescatarian';

  static const all = [omnivore, vegetarian, vegan, pescatarian];
}

abstract final class SpiceLevelKeys {
  static const none = 'none';
  static const mild = 'mild';
  static const medium = 'medium';
  static const hot = 'hot';

  static const all = [none, mild, medium, hot];
}

const maxDislikedIngredients = 20;
const maxDislikedIngredientLength = 40;
const maxOtherOilLabelLength = 40;

final _otherOilLabelPattern = RegExp(r'^[a-z0-9][a-z0-9 _-]{0,39}$');
final _dislikedIngredientPattern = RegExp(r'^[^\s].{0,39}$');

bool isOtherOilKey(String key) => key.startsWith(CookingOilKeys.otherPrefix);

String? otherOilSubstance(String key) {
  if (!isOtherOilKey(key)) return null;
  final substance = key.substring(CookingOilKeys.otherPrefix.length).trim();
  return substance.isEmpty ? null : substance;
}

String? encodeOtherOil(String raw) {
  final normalized = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.isEmpty || normalized.length > maxOtherOilLabelLength) {
    return null;
  }
  if (!_otherOilLabelPattern.hasMatch(normalized)) return null;
  return '${CookingOilKeys.otherPrefix}$normalized';
}

String normalizePreferredOilKey(String? raw) {
  final key = (raw ?? '').trim().toLowerCase();
  if (CookingOilKeys.catalog.contains(key)) return key;
  if (isOtherOilKey(key) && otherOilSubstance(key) != null) {
    final encoded = encodeOtherOil(otherOilSubstance(key)!);
    if (encoded != null) return encoded;
  }
  return CookingOilKeys.evoo;
}

String normalizeFryingOilKey(String? raw) {
  final key = (raw ?? '').trim().toLowerCase();
  if (key == CookingOilKeys.sameAsDefault) return key;
  if (CookingOilKeys.catalog.contains(key)) return key;
  if (isOtherOilKey(key) && otherOilSubstance(key) != null) {
    final encoded = encodeOtherOil(otherOilSubstance(key)!);
    if (encoded != null) return encoded;
  }
  return CookingOilKeys.sameAsDefault;
}

String normalizeDietPatternKey(String? raw) {
  final key = (raw ?? '').trim().toLowerCase();
  if (DietPatternKeys.all.contains(key)) return key;
  return DietPatternKeys.omnivore;
}

String normalizeSpiceLevelKey(String? raw) {
  final key = (raw ?? '').trim().toLowerCase();
  if (SpiceLevelKeys.all.contains(key)) return key;
  return SpiceLevelKeys.mild;
}

int normalizeDefaultServings(dynamic raw) {
  final int? value;
  if (raw is int) {
    value = raw;
  } else if (raw is num) {
    value = raw.round();
  } else if (raw is String) {
    value = int.tryParse(raw);
  } else {
    value = null;
  }
  if (value == null || value < 1 || value > 12) return 4;
  return value;
}

String? encodeDislikedIngredient(String raw) {
  final normalized = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.isEmpty ||
      normalized.length > maxDislikedIngredientLength ||
      !_dislikedIngredientPattern.hasMatch(normalized)) {
    return null;
  }
  return normalized;
}

List<String> normalizeDislikedIngredients(Iterable<String> raw) {
  final seen = <String>{};
  final result = <String>[];
  for (final entry in raw) {
    final encoded = encodeDislikedIngredient(entry);
    if (encoded == null || !seen.add(encoded)) continue;
    result.add(encoded);
    if (result.length >= maxDislikedIngredients) break;
  }
  return result;
}

/// Human-readable oil name for the assistant prompt (Spanish defaults; the
/// model still writes recipe content in the recipe language).
String oilPreferenceDisplayName(String key) {
  if (isOtherOilKey(key)) {
    final substance = otherOilSubstance(key);
    if (substance != null && substance.isNotEmpty) {
      return substance[0].toUpperCase() + substance.substring(1);
    }
  }
  return switch (key) {
    CookingOilKeys.evoo => 'Aceite de oliva virgen extra',
    CookingOilKeys.olive => 'Aceite de oliva',
    CookingOilKeys.sunflower => 'Aceite de girasol',
    CookingOilKeys.coconut => 'Aceite de coco',
    CookingOilKeys.seed => 'Aceite de semillas',
    _ => 'Aceite de oliva virgen extra',
  };
}
