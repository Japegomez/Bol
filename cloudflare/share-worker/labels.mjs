// Spanish wording of the recipe screen. Keep in sync with the app:
//   meal_planner/lib/features/recipes/domain/{ingredient_label,unit_mappings}.dart
//   meal_planner/lib/core/locale/localized_data.dart + lib/l10n/app_es.arb (tags)
//   meal_planner/lib/features/regions/domain/spain_regions.dart

const ABBREVIATED_UNITS = new Set(["g", "kg", "ml", "l"]);
const PLURALS = {
  unidad: "unidades",
  ...Object.fromEntries(
    (
      "pizca cucharadita cucharada vaso taza puñado hoja diente chorrito " +
      "rebanada rama trozo filete rodaja lata bote paquete sobre"
    )
      .split(" ")
      .map((unit) => [unit, `${unit}s`]),
  ),
};
const invert = (map) =>
  Object.fromEntries(Object.entries(map).map(([key, value]) => [value, key]));
const SINGULARS = invert(PLURALS);
// Units and tags are user text: "constructor" must not hit Object.prototype.
const lookup = (map, key) => (Object.hasOwn(map, key) ? map[key] : key);

export function ingredientLabel({ name, quantity, unit, is_to_taste }) {
  const label = name.toLowerCase();
  if (is_to_taste) return `${label} al gusto`;
  if (quantity == null) return label;
  if (!unit) return `${quantity} ${label}`;
  if (ABBREVIATED_UNITS.has(unit)) return `${quantity}${unit} de ${label}`;
  const singular = lookup(SINGULARS, unit);
  const shown = quantity > 1 ? lookup(PLURALS, singular) : singular;
  return `${quantity} ${shown} de ${label}`;
}

// In the order the app lists them; custom tags go last.
const TAGS = {
  main_course: "plato principal",
  dessert: "postre",
  breakfast: "desayuno",
  appetizer: "aperitivo",
  side_dish: "acompañamiento",
  vegetarian: "vegetariana",
  vegan: "vegano",
  pescatarian: "pescetariana",
  gluten_free: "sin gluten",
  lactose_free: "sin lactosa",
  dairy_free: "sin lácteos",
  egg_free: "sin huevo",
  nut_free: "sin frutos secos",
  peanut_free: "sin cacahuetes",
  soy_free: "sin soja",
  fish_free: "sin pescado",
  shellfish_free: "sin marisco",
  sugar_free: "sin azúcar",
  high_protein: "alto en proteínas",
  low_calorie: "baja en calorías",
  low_carb: "baja en carbohidratos",
  high_fiber: "alta en fibra",
  healthy: "saludable",
  spanish: "española",
  italian: "italiana",
  asian: "asiática",
  mexican: "mexicana",
  indian: "india",
  quick: "rápida",
  budget: "económica",
  batch_cooking: "batch cooking",
  freezer_friendly: "para congelar",
  no_oven: "sin horno",
  spicy: "picante",
  kid_friendly: "para niños",
  starter: "entrante",
  soup: "sopa",
  salad: "ensalada",
};
const TAG_KEYS = Object.keys(TAGS);
const LEGACY_TAGS = { ...invert(TAGS), tentempié: "appetizer", snack: "appetizer" };

export function tagLabels(tags) {
  const keys = new Set(
    (tags ?? [])
      .map((tag) => tag.trim())
      .filter(Boolean)
      .map((tag) => lookup(LEGACY_TAGS, tag)),
  );
  return [
    ...TAG_KEYS.filter((key) => keys.has(key)).map((key) => TAGS[key]),
    ...[...keys].filter((key) => !TAG_KEYS.includes(key)),
  ];
}

const COMMUNITIES = {
  AN: {
    name: "Andalucía",
    provinces: { AL: "Almería", CA: "Cádiz", CO: "Córdoba", GR: "Granada", H: "Huelva", J: "Jaén", MA: "Málaga", SE: "Sevilla" },
  },
  AR: {
    name: "Aragón",
    provinces: { HU: "Huesca", TE: "Teruel", Z: "Zaragoza" },
  },
  AS: {
    name: "Asturias",
    provinces: { O: "Asturias" },
  },
  IB: {
    name: "Illes Balears",
    provinces: { PM: "Illes Balears" },
  },
  CN: {
    name: "Canarias",
    provinces: { GC: "Las Palmas", TF: "Santa Cruz de Tenerife" },
  },
  CB: {
    name: "Cantabria",
    provinces: { S: "Cantabria" },
  },
  CL: {
    name: "Castilla y León",
    provinces: { AV: "Ávila", BU: "Burgos", LE: "León", P: "Palencia", SA: "Salamanca", SG: "Segovia", SO: "Soria", VA: "Valladolid", ZA: "Zamora" },
  },
  CM: {
    name: "Castilla-La Mancha",
    provinces: { AB: "Albacete", CR: "Ciudad Real", CU: "Cuenca", GU: "Guadalajara", TO: "Toledo" },
  },
  CT: {
    name: "Cataluña",
    provinces: { B: "Barcelona", GI: "Girona", L: "Lleida", T: "Tarragona" },
  },
  CE: {
    name: "Ceuta",
    provinces: { CE: "Ceuta" },
  },
  EX: {
    name: "Extremadura",
    provinces: { BA: "Badajoz", CC: "Cáceres" },
  },
  GA: {
    name: "Galicia",
    provinces: { C: "A Coruña", LU: "Lugo", OR: "Ourense", PO: "Pontevedra" },
  },
  RI: {
    name: "La Rioja",
    provinces: { LO: "La Rioja" },
  },
  MD: {
    name: "Comunidad de Madrid",
    provinces: { M: "Madrid" },
  },
  ML: {
    name: "Melilla",
    provinces: { ML: "Melilla" },
  },
  MC: {
    name: "Región de Murcia",
    provinces: { MU: "Murcia" },
  },
  NC: {
    name: "Navarra",
    provinces: { NA: "Navarra" },
  },
  PV: {
    name: "País Vasco",
    provinces: { VI: "Álava", SS: "Gipuzkoa", BI: "Bizkaia" },
  },
  VC: {
    name: "Comunitat Valenciana",
    provinces: { A: "Alicante", CS: "Castellón", V: "Valencia" },
  },
};

/** "La Alberca · Salamanca, Castilla y León", "Asturias"... or null. */
export function originLabel({ origin_community, origin_province, origin_locality }) {
  const community = COMMUNITIES[origin_community];
  if (!community) return null;
  const province = community.provinces[origin_province];
  const single = Object.keys(community.provinces).length === 1;
  const region =
    province && !single ? `${province}, ${community.name}` : community.name;
  const locality = origin_locality?.trim();
  return locality ? `${locality} · ${region}` : region;
}
