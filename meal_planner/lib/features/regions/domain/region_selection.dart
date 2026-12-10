import 'package:meal_planner/features/regions/domain/spain_regions.dart';

/// Multi-select region filter used on the Explore regions screen.
///
/// Picking provinces narrows their own community; communities with no picked
/// province match all of their recipes.
class RegionSelection {
  const RegionSelection({
    this.communities = const {},
    this.provinces = const {},
  });

  final Set<String> communities;
  final Set<String> provinces;

  bool get isEmpty => communities.isEmpty;

  RegionSelection toggleCommunity(String code) {
    if (!communities.contains(code)) {
      return RegionSelection(
        communities: {...communities, code},
        provinces: provinces,
      );
    }
    final community = spainCommunityByCode(code);
    final dropped = {...?community?.provinces.map((p) => p.code)};
    return RegionSelection(
      communities: {...communities}..remove(code),
      provinces: provinces.difference(dropped),
    );
  }

  RegionSelection toggleProvince(String code) {
    final next = {...provinces};
    if (!next.remove(code)) next.add(code);
    return RegionSelection(communities: communities, provinces: next);
  }

  /// Selected communities split into multiple provinces, in catalog order.
  List<SpainCommunity> get multiProvinceCommunities => [
    for (final community in spainCommunities)
      if (communities.contains(community.code) && !community.isSingleProvince)
        community,
  ];

  /// Communities sent to `list_public_recipes.p_communities`.
  Set<String> get queryCommunities => {
    for (final code in communities)
      if (!_hasPickedProvince(code)) code,
  };

  /// Provinces sent to `list_public_recipes.p_provinces`.
  Set<String> get queryProvinces => provinces;

  /// Short label for chips (province names when narrowed, else community names).
  String get displayLabel {
    final parts = <String>[];
    for (final community in spainCommunities) {
      if (!communities.contains(community.code)) continue;
      final picked = [
        for (final province in community.provinces)
          if (provinces.contains(province.code)) province.name,
      ];
      if (picked.isEmpty || community.isSingleProvince) {
        parts.add(community.name);
      } else {
        parts.addAll(picked);
      }
    }
    return parts.join(', ');
  }

  bool _hasPickedProvince(String communityCode) {
    final community = spainCommunityByCode(communityCode);
    if (community == null) return false;
    return community.provinces.any((p) => provinces.contains(p.code));
  }

  @override
  bool operator ==(Object other) =>
      other is RegionSelection &&
      _sameSet(other.communities, communities) &&
      _sameSet(other.provinces, provinces);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(communities),
    Object.hashAllUnordered(provinces),
  );
}

bool _sameSet(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);
