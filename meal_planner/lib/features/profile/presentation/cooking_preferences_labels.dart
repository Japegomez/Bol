import 'package:meal_planner/features/profile/domain/cooking_preferences.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

String cookingOilLabel(AppLocalizations l10n, String key) {
  if (isOtherOilKey(key)) {
    final substance = otherOilSubstance(key);
    if (substance != null && substance.isNotEmpty) {
      return '${l10n.oilOther}: ${substance[0].toUpperCase()}${substance.substring(1)}';
    }
    return l10n.oilOther;
  }
  return switch (key) {
    CookingOilKeys.evoo => l10n.oilEvoo,
    CookingOilKeys.olive => l10n.oilOlive,
    CookingOilKeys.sunflower => l10n.oilSunflower,
    CookingOilKeys.coconut => l10n.oilCoconut,
    CookingOilKeys.seed => l10n.oilSeed,
    CookingOilKeys.sameAsDefault => l10n.sameAsPreferredOil,
    _ => l10n.oilEvoo,
  };
}

String dietPatternLabel(AppLocalizations l10n, String key) {
  return switch (key) {
    DietPatternKeys.omnivore => l10n.dietOmnivore,
    DietPatternKeys.vegetarian => l10n.dietVegetarian,
    DietPatternKeys.vegan => l10n.dietVegan,
    DietPatternKeys.pescatarian => l10n.dietPescatarian,
    _ => l10n.dietOmnivore,
  };
}

String spiceLevelLabel(AppLocalizations l10n, String key) {
  return switch (key) {
    SpiceLevelKeys.none => l10n.spiceNone,
    SpiceLevelKeys.mild => l10n.spiceMild,
    SpiceLevelKeys.medium => l10n.spiceMedium,
    SpiceLevelKeys.hot => l10n.spiceHot,
    _ => l10n.spiceMild,
  };
}
