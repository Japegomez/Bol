import 'package:meal_planner/features/regions/domain/spain_regions.dart';

/// Public recipe counts per origin, as shown on the Explore map.
class RegionRecipeCounts {
  const RegionRecipeCounts({
    this.byCommunity = const {},
    this.byProvince = const {},
  });

  /// Aggregates `public_recipe_origin_counts` rows
  /// (`origin_community`, `origin_province`, `recipe_count`).
  factory RegionRecipeCounts.fromRows(Iterable<Map<String, dynamic>> rows) {
    final byCommunity = <String, int>{};
    final byProvince = <String, int>{};
    for (final row in rows) {
      final community = row['origin_community']?.toString();
      if (community == null) continue;
      final count = int.tryParse(row['recipe_count']?.toString() ?? '') ?? 0;
      byCommunity.update(community, (v) => v + count, ifAbsent: () => count);
      final province = row['origin_province']?.toString();
      if (province != null) {
        byProvince.update(province, (v) => v + count, ifAbsent: () => count);
      }
    }
    return RegionRecipeCounts(byCommunity: byCommunity, byProvince: byProvince);
  }

  final Map<String, int> byCommunity;
  final Map<String, int> byProvince;

  int get total => byCommunity.values.fold(0, (sum, v) => sum + v);

  /// Returns counts for every province belonging to [community] (0 when absent).
  Map<String, int> provinceCountsFor(SpainCommunity community) => {
    for (final province in community.provinces)
      province.code: byProvince[province.code] ?? 0,
  };
}
