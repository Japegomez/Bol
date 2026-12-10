/// Spanish autonomous communities and provinces, keyed by the suffix of their
/// ISO 3166-2:ES code (e.g. `AN` for Andalucía, `SE` for Sevilla).
///
/// Keep in sync with the CHECK constraints in
/// `supabase/migrations/054_recipe_origin.sql`.
library;

class SpainProvince {
  const SpainProvince(this.code, this.name);

  final String code;
  final String name;
}

class SpainCommunity {
  const SpainCommunity(this.code, this.name, this.provinces);

  final String code;
  final String name;
  final List<SpainProvince> provinces;

  bool get isSingleProvince => provinces.length == 1;
}

const List<SpainCommunity> spainCommunities = [
  SpainCommunity('AN', 'Andalucía', [
    SpainProvince('AL', 'Almería'),
    SpainProvince('CA', 'Cádiz'),
    SpainProvince('CO', 'Córdoba'),
    SpainProvince('GR', 'Granada'),
    SpainProvince('H', 'Huelva'),
    SpainProvince('J', 'Jaén'),
    SpainProvince('MA', 'Málaga'),
    SpainProvince('SE', 'Sevilla'),
  ]),
  SpainCommunity('AR', 'Aragón', [
    SpainProvince('HU', 'Huesca'),
    SpainProvince('TE', 'Teruel'),
    SpainProvince('Z', 'Zaragoza'),
  ]),
  SpainCommunity('AS', 'Asturias', [SpainProvince('O', 'Asturias')]),
  SpainCommunity('IB', 'Illes Balears', [SpainProvince('PM', 'Illes Balears')]),
  SpainCommunity('CN', 'Canarias', [
    SpainProvince('GC', 'Las Palmas'),
    SpainProvince('TF', 'Santa Cruz de Tenerife'),
  ]),
  SpainCommunity('CB', 'Cantabria', [SpainProvince('S', 'Cantabria')]),
  SpainCommunity('CL', 'Castilla y León', [
    SpainProvince('AV', 'Ávila'),
    SpainProvince('BU', 'Burgos'),
    SpainProvince('LE', 'León'),
    SpainProvince('P', 'Palencia'),
    SpainProvince('SA', 'Salamanca'),
    SpainProvince('SG', 'Segovia'),
    SpainProvince('SO', 'Soria'),
    SpainProvince('VA', 'Valladolid'),
    SpainProvince('ZA', 'Zamora'),
  ]),
  SpainCommunity('CM', 'Castilla-La Mancha', [
    SpainProvince('AB', 'Albacete'),
    SpainProvince('CR', 'Ciudad Real'),
    SpainProvince('CU', 'Cuenca'),
    SpainProvince('GU', 'Guadalajara'),
    SpainProvince('TO', 'Toledo'),
  ]),
  SpainCommunity('CT', 'Cataluña', [
    SpainProvince('B', 'Barcelona'),
    SpainProvince('GI', 'Girona'),
    SpainProvince('L', 'Lleida'),
    SpainProvince('T', 'Tarragona'),
  ]),
  SpainCommunity('CE', 'Ceuta', [SpainProvince('CE', 'Ceuta')]),
  SpainCommunity('EX', 'Extremadura', [
    SpainProvince('BA', 'Badajoz'),
    SpainProvince('CC', 'Cáceres'),
  ]),
  SpainCommunity('GA', 'Galicia', [
    SpainProvince('C', 'A Coruña'),
    SpainProvince('LU', 'Lugo'),
    SpainProvince('OR', 'Ourense'),
    SpainProvince('PO', 'Pontevedra'),
  ]),
  SpainCommunity('RI', 'La Rioja', [SpainProvince('LO', 'La Rioja')]),
  SpainCommunity('MD', 'Comunidad de Madrid', [SpainProvince('M', 'Madrid')]),
  SpainCommunity('ML', 'Melilla', [SpainProvince('ML', 'Melilla')]),
  SpainCommunity('MC', 'Región de Murcia', [SpainProvince('MU', 'Murcia')]),
  SpainCommunity('NC', 'Navarra', [SpainProvince('NA', 'Navarra')]),
  SpainCommunity('PV', 'País Vasco', [
    SpainProvince('VI', 'Álava'),
    SpainProvince('SS', 'Gipuzkoa'),
    SpainProvince('BI', 'Bizkaia'),
  ]),
  SpainCommunity('VC', 'Comunitat Valenciana', [
    SpainProvince('A', 'Alicante'),
    SpainProvince('CS', 'Castellón'),
    SpainProvince('V', 'Valencia'),
  ]),
];

final Map<String, SpainCommunity> _communitiesByCode = {
  for (final community in spainCommunities) community.code: community,
};

/// Maximum length of the optional village / comarca text field.
const int maxOriginLocalityLength = 80;

SpainCommunity? spainCommunityByCode(String? code) =>
    code == null ? null : _communitiesByCode[code];

SpainProvince? spainProvinceByCode(
  String? communityCode,
  String? provinceCode,
) {
  final community = spainCommunityByCode(communityCode);
  if (community == null || provinceCode == null) return null;
  return community.provinces.where((p) => p.code == provinceCode).firstOrNull;
}

/// Where a recipe comes from: a community, optionally narrowed to a province
/// and/or a free-text village or comarca.
class RecipeOrigin {
  const RecipeOrigin({
    required this.communityCode,
    this.provinceCode,
    this.locality,
  });

  final String communityCode;
  final String? provinceCode;
  final String? locality;

  /// Builds an origin from stored codes, dropping unknown or inconsistent
  /// values. Single-province communities always carry their province.
  static RecipeOrigin? fromCodes(
    String? communityCode,
    String? provinceCode, {
    String? locality,
  }) {
    final community = spainCommunityByCode(communityCode);
    if (community == null) return null;
    final province = community.provinces
        .where((p) => p.code == provinceCode)
        .firstOrNull;
    final trimmedLocality = locality?.trim();
    final cleanLocality = trimmedLocality == null || trimmedLocality.isEmpty
        ? null
        : (trimmedLocality.length > maxOriginLocalityLength
              ? trimmedLocality.substring(0, maxOriginLocalityLength).trim()
              : trimmedLocality);
    return RecipeOrigin(
      communityCode: community.code,
      provinceCode:
          province?.code ??
          (community.isSingleProvince ? community.provinces.single.code : null),
      locality: cleanLocality,
    );
  }

  SpainCommunity get community => _communitiesByCode[communityCode]!;

  SpainProvince? get province {
    final code = provinceCode;
    if (code == null) return null;
    return community.provinces.where((p) => p.code == code).firstOrNull;
  }

  /// Concise label for compact cards (locality, else province, else community).
  String get shortName => locality ?? province?.name ?? community.name;

  /// e.g. "La Alberca · Salamanca, Castilla y León", "Jaén, Andalucía", "Asturias".
  String get displayName {
    final provinceName = province?.name;
    final region = (provinceName == null || community.isSingleProvince)
        ? community.name
        : '$provinceName, ${community.name}';
    return locality == null ? region : '$locality · $region';
  }

  @override
  bool operator ==(Object other) =>
      other is RecipeOrigin &&
      other.communityCode == communityCode &&
      other.provinceCode == provinceCode &&
      other.locality == locality;

  @override
  int get hashCode => Object.hash(communityCode, provinceCode, locality);
}
