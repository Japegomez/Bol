import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
import { enforceAiQuota } from "../_shared/ai_quota.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const INGREDIENT_CATEGORY_KEYS = [
  "meat_fish",
  "vegetables",
  "fruits",
  "dairy",
  "grains",
  "legumes",
  "spices",
  "oils_vinegars",
  "canned",
  "nuts",
  "beverages",
  "baking",
  "frozen",
  "sauces",
  "other",
] as const;

const PREDEFINED_UNITS = [
  "g",
  "kg",
  "ml",
  "l",
  "unidad",
  "pizca",
  "cucharadita",
  "cucharada",
  "vaso",
  "taza",
  "puñado",
  "hoja",
  "diente",
  "chorrito",
  "rebanada",
  "rama",
  "trozo",
  "filete",
  "rodaja",
  "lata",
  "bote",
  "paquete",
  "sobre",
] as const;

const SUGGESTED_RECIPE_TAG_KEYS = [
  "main_course",
  "dessert",
  "breakfast",
  "appetizer",
  "side_dish",
  "vegetarian",
  "vegan",
  "pescatarian",
  "gluten_free",
  "lactose_free",
  "dairy_free",
  "egg_free",
  "nut_free",
  "peanut_free",
  "soy_free",
  "fish_free",
  "shellfish_free",
  "sugar_free",
  "high_protein",
  "low_calorie",
  "low_carb",
  "high_fiber",
  "healthy",
  "spanish",
  "italian",
  "asian",
  "mexican",
  "indian",
  "quick",
  "budget",
  "batch_cooking",
  "freezer_friendly",
  "no_oven",
  "spicy",
  "kid_friendly",
] as const;

type AssistantMode =
  | "generate_recipe"
  | "edit_recipe"
  | "generate_nutrition"
  | "generate_tags"
  | "parse_ingredients"
  | "parse_steps";

type OriginInput = {
  communityCode: string;
  provinceCode?: string | null;
  locality?: string | null;
};

const MAX_ORIGIN_LOCALITY_LENGTH = 80;

/**
 * Keep in sync with `meal_planner/lib/features/regions/domain/spain_regions.dart`
 * and `supabase/migrations/054_recipe_origin.sql`.
 */
const SPAIN_PROVINCES_BY_COMMUNITY: Record<string, readonly string[]> = {
  AN: ["AL", "CA", "CO", "GR", "H", "J", "MA", "SE"],
  AR: ["HU", "TE", "Z"],
  AS: ["O"],
  IB: ["PM"],
  CN: ["GC", "TF"],
  CB: ["S"],
  CL: ["AV", "BU", "LE", "P", "SA", "SG", "SO", "VA", "ZA"],
  CM: ["AB", "CR", "CU", "GU", "TO"],
  CT: ["B", "GI", "L", "T"],
  CE: ["CE"],
  EX: ["BA", "CC"],
  GA: ["C", "LU", "OR", "PO"],
  RI: ["LO"],
  MD: ["M"],
  ML: ["ML"],
  MC: ["MU"],
  NC: ["NA"],
  PV: ["VI", "SS", "BI"],
  VC: ["A", "CS", "V"],
};

const SPAIN_COMMUNITY_CODES = Object.keys(SPAIN_PROVINCES_BY_COMMUNITY);

const SPAIN_REGIONS_PROMPT_REFERENCE = [
  "AN=Andalucía (AL=Almería, CA=Cádiz, CO=Córdoba, GR=Granada, H=Huelva, J=Jaén, MA=Málaga, SE=Sevilla)",
  "AR=Aragón (HU=Huesca, TE=Teruel, Z=Zaragoza)",
  "AS=Asturias (O=Asturias)",
  "IB=Illes Balears (PM=Illes Balears)",
  "CN=Canarias (GC=Las Palmas, TF=Santa Cruz de Tenerife)",
  "CB=Cantabria (S=Cantabria)",
  "CL=Castilla y León (AV=Ávila, BU=Burgos, LE=León, P=Palencia, SA=Salamanca, SG=Segovia, SO=Soria, VA=Valladolid, ZA=Zamora)",
  "CM=Castilla-La Mancha (AB=Albacete, CR=Ciudad Real, CU=Cuenca, GU=Guadalajara, TO=Toledo)",
  "CT=Cataluña (B=Barcelona, GI=Girona, L=Lleida, T=Tarragona)",
  "CE=Ceuta (CE=Ceuta)",
  "EX=Extremadura (BA=Badajoz, CC=Cáceres)",
  "GA=Galicia (C=A Coruña, LU=Lugo, OR=Ourense, PO=Pontevedra)",
  "RI=La Rioja (LO=La Rioja)",
  "MD=Comunidad de Madrid (M=Madrid)",
  "ML=Melilla (ML=Melilla)",
  "MC=Región de Murcia (MU=Murcia)",
  "NC=Navarra (NA=Navarra)",
  "PV=País Vasco (VI=Álava, SS=Gipuzkoa, BI=Bizkaia)",
  "VC=Comunitat Valenciana (A=Alicante, CS=Castellón, V=Valencia)",
].join("; ");

function normalizeOrigin(raw: unknown): OriginInput | null {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return null;
  const source = raw as Record<string, unknown>;
  const rawCommunity = typeof source.communityCode === "string"
    ? source.communityCode.trim().toUpperCase()
    : "";
  const provinces = SPAIN_PROVINCES_BY_COMMUNITY[rawCommunity];
  if (!provinces) return null;

  const rawProvince = typeof source.provinceCode === "string"
    ? source.provinceCode.trim().toUpperCase()
    : "";
  let provinceCode: string | null = provinces.includes(rawProvince)
    ? rawProvince
    : null;
  if (provinceCode === null && provinces.length === 1) {
    provinceCode = provinces[0]!;
  }

  let locality: string | null = null;
  if (typeof source.locality === "string") {
    const trimmed = source.locality.trim();
    if (trimmed.length > 0) {
      locality = trimmed.length > MAX_ORIGIN_LOCALITY_LENGTH
        ? trimmed.slice(0, MAX_ORIGIN_LOCALITY_LENGTH).trim()
        : trimmed;
    }
  }

  return {
    communityCode: rawCommunity,
    provinceCode,
    locality,
  };
}

type IngredientInput = {
  name: string;
  quantity?: number | null;
  unit?: string | null;
  category?: string | null;
  isOptional?: boolean;
  /** Optional shopping inclusion; only meaningful when isOptional is true. */
  isIncluded?: boolean;
  isToTaste?: boolean;
};

type StepInput = {
  description: string;
  isOptional?: boolean;
};

const SIN_TAG_KEYS = [
  "gluten_free",
  "lactose_free",
  "dairy_free",
  "egg_free",
  "nut_free",
  "peanut_free",
  "soy_free",
  "fish_free",
  "shellfish_free",
  "sugar_free",
] as const;

const MAXIMIZE_TAG_KEYS = SUGGESTED_RECIPE_TAG_KEYS.filter(
  (tag) => !(SIN_TAG_KEYS as readonly string[]).includes(tag),
);

const TAG_SELECTION_RULES = `Tag selection (applies whenever you return tags):
- Select tags ONLY from the allowed enum. Never invent custom tags.
- Be MAXIMAL, not selective. Walk through EVERY allowed tag and include it if it reasonably applies. Returning only 2–3 tags is usually wrong. A typical complete dish should get many tags (often 6 or more).
- Do NOT pick a small "best" subset. If two course tags fit, include both. Breakfast, appetizer, and side_dish are also course tags: include every one that fits.
- Default for non-"sin" tags (${MAXIMIZE_TAG_KEYS.join(", ")}): if it is plausible from the title, ingredients, steps, or times, INCLUDE it. When unsure on these, include rather than omit.
- vegetarian = no meat and no fish/seafood. vegan = no animal products (also include vegetarian when vegan applies). pescatarian = the dish contains fish/seafood and no meat; do NOT add pescatarian to vegetarian/vegan dishes.
- quick = total prep+cook typically 30 minutes or less. budget = inexpensive pantry staples. batch_cooking = reheats well in quantity. freezer_friendly = freezes well. kid_friendly = not very spicy/bitter/alcoholic, familiar flavours. healthy = vegetable-forward or reasonably balanced, not deep-fried. no_oven = the recipe does not require an oven (stovetop, raw, fridge, microwave, grill, etc.).
- Cuisine tags (spanish, italian, asian, mexican, indian): include every cuisine that clearly fits the dish.
- The ONLY tags that require caution are the "sin"/allergen-free tags: ${SIN_TAG_KEYS.join(", ")}. Include a "sin" tag ONLY when you are certain from the listed ingredients and steps that it applies. If there is ANY doubt (hidden ingredients, sauces, broths, traces, processed foods, incomplete information), omit that "sin" tag. Never guess a "sin" tag.
- Allergen rules (none of the ingredients or typical derivatives may contain it): gluten_free (pasta, bread, flour, puff pastry unless gluten-free supermarket versions); lactose_free (milk, cheese, butter, cream unless lactose-free; lactose-free dairy is OK and preferred); dairy_free (no milk, cheese, butter, cream, yogurt, whey — stricter than lactose_free; use plant analogues, not lactose-free dairy; do not add dairy_free only because lactose_free applies); egg_free (eggs, mayonnaise, fresh pasta); nut_free (tree nuts: almond, walnut, hazelnut, cashew, pistachio — peanuts are peanut_free, not nut_free); peanut_free (peanuts, peanut butter, peanut oil); soy_free (tofu, soy sauce, edamame); fish_free (fish; shellfish is shellfish_free); shellfish_free (shrimp, mussel, squid, etc.); sugar_free (added sugar, honey, syrups).`;

function buildAllergenRules(userAllergens: readonly string[]): string {
  if (userAllergens.length === 0) return "";
  const labels = userAllergens.map((key) => {
    if (isCustomAllergenKey(key)) {
      const substance = customAllergenSubstance(key) ?? key;
      return `${key} (custom: ${substance})`;
    }
    const label = ALLERGEN_LABELS[key as keyof typeof ALLERGEN_LABELS];
    return label ? `${key} (${label})` : key;
  });
  const hasLactose = userAllergens.includes("lactose_free");
  const hasDairy = userAllergens.includes("dairy_free");
  const lactoseVsDairyNote = hasLactose && hasDairy
    ? `- Both lactose_free and dairy_free apply: treat dairy as dairy_free (stricter). Do NOT use lactose-free dairy; use plant-based analogues instead (vegan cheese, oat/soy milk, margarine without dairy).`
    : hasLactose
    ? `- lactose_free: lactose-free supermarket dairy (leche/queso/yogur/mantequilla/nata sin lactosa) is SAFE and preferred when it preserves the dish. Name the ingredient as the safe version (e.g. "Queso sin lactosa").`
    : hasDairy
    ? `- dairy_free: NO dairy at all, including lactose-free dairy. Prefer plant-based supermarket analogues (queso vegetal, leche de avena, etc.).`
    : "";

  return `

USER ALLERGIES / INTOLERANCES (mandatory constraints):
The user is allergic/intolerant to the following allergen keys: ${labels.join(", ")}.
- You MUST NOT include ANY ingredient that contains or typically derives from these allergens in its unsafe form. This includes hidden sources (sauces, broths, marinades, processed foods, thickeners, emulsifiers).
- Prefer ADAPTING the recipe with commonly available supermarket safe versions of the SAME ingredient role whenever the dish can still be made. Do NOT reject a recipe only because the classic version uses the allergen — if a store-bought analogue exists, USE IT and list it by its safe name.
- Strong examples that MUST be adapted (not rejected):
  - gluten_free: masa de hojaldre / pasta / pan / harina / pan rallado / tortillas de trigo SIN GLUTEN; noodles de arroz; etc.
  - lactose_free (when dairy_free is NOT also selected): leche/queso/yogur/mantequilla/nata SIN LACTOSA.
  - dairy_free: plant milks, vegan cheese, dairy-free margarine — never lactose-free dairy.
  - egg_free: omit garnish egg or replace binder with a sensible egg-free option when the dish is not defined by egg.
  - nut_free / peanut_free: omit crushed nuts/peanuts as garnish; replace nut paste only when a sensible seed/other paste keeps the dish.
  - Custom keys (custom:…): treat the free-text substance after "custom:" as a hard allergen to avoid or safely substitute the same way.
- Prefer keeping the dish identity with safe analogues over inventing a totally different dish.
- Do not announce the change inside ingredients, steps, or tips — record each change as a separate short Spanish sentence in "allergenAdjustments".
- When you adapted the recipe for allergies, you MAY keep a short marker in the title such as "adaptado" in lowercase (e.g. "Empanada de queso y bacon adaptado"). Never capitalize it as "Adaptado". Do not put long explanations in the title.
- Every allergenAdjustments note MUST explicitly name the allergen or intolerance substance (without "sin"), e.g. "Se sustituyó la masa de hojaldre por masa de hojaldre sin gluten." or "Se usó queso sin lactosa por la intolerancia a la lactosa.". Vague notes without naming the allergen/intolerance are forbidden.
- CRITICAL: when any user allergen is omitted or substituted, "allergenAdjustments" MUST be a non-empty array with one note per avoided allergen, AND "adjustedAllergens" MUST list the matching keys from the user's list (including custom:… keys). Never return an empty allergenAdjustments / adjustedAllergens if you adapted the recipe for allergies.
${lactoseVsDairyNote}
- ONLY return {"error":"allergen_conflict","message":"<Spanish explanation that MUST name the allergen/intolerance>","conflictingAllergens":[<keys>]} when the allergen is the defining CORE of the dish AND no sensible supermarket-available substitute preserves that core identity (e.g. egg in a classic Spanish tortilla de patatas; peanut paste as the irreplaceable base of satay; wheat flour as the irreplaceable base of traditional bread with no GF alternative requested). Empanadas, tarts, pasta, cakes, sauces, and similar dishes with widely available GF / lactose-free / plant analogues MUST be adapted, not rejected.
- When in doubt, ADAPT and produce the recipe.
- allergen_conflict "message" MUST explicitly name each conflicting allergen/intolerance substance (without "sin"), e.g. "No se puede crear la receta sin el alérgeno o intolerancia: huevo.". Never return a generic message that omits the allergen name.
- "conflictingAllergens" must list ONLY keys from the user's list that make the recipe impossible (never empty on allergen_conflict). For custom allergies use the exact custom:… key.
- When you DO produce a recipe, add the matching "sin" tag for every PREDEFINED user allergen (gluten_free, lactose_free, …) to "tags". Do NOT invent tags for custom:… keys.
- Always include "allergenAdjustments" and "adjustedAllergens" as arrays (empty only if the original dish never contained those allergens).`;
}

const ALLERGEN_LABELS: Record<string, string> = {
  gluten_free: "gluten",
  lactose_free: "lactosa",
  dairy_free: "lácteos",
  egg_free: "huevo",
  nut_free: "frutos secos",
  peanut_free: "cacahuetes",
  soy_free: "soja",
  fish_free: "pescado",
  shellfish_free: "marisco",
  sugar_free: "azúcar",
};

/** Fallback notes when the LLM adapts for allergens but forgets allergenAdjustments. */
const ALLERGEN_ADJUSTMENT_FALLBACKS: Record<string, string> = {
  gluten_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: gluten.",
  lactose_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: lactosa.",
  dairy_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: lácteos.",
  egg_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: huevo.",
  nut_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: frutos secos.",
  peanut_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: cacahuetes.",
  soy_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: soja.",
  fish_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: pescado.",
  shellfish_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: marisco.",
  sugar_free:
    "Se ha modificado la receta por el alérgeno o intolerancia: azúcar.",
};

const CUSTOM_ALLERGEN_PREFIX = "custom:";
const MAX_CUSTOM_ALLERGENS = 10;
const CUSTOM_ALLERGEN_KEY_RE =
  /^custom:[\p{L}\p{N}][\p{L}\p{N} _-]{0,39}$/u;

function isCustomAllergenKey(key: string): boolean {
  return key.startsWith(CUSTOM_ALLERGEN_PREFIX);
}

function customAllergenSubstance(key: string): string | null {
  if (!isCustomAllergenKey(key)) return null;
  const label = key.slice(CUSTOM_ALLERGEN_PREFIX.length).trim();
  return label.length > 0 ? label : null;
}

function isValidAllergenKey(key: string): boolean {
  if ((SIN_TAG_KEYS as readonly string[]).includes(key)) return true;
  return CUSTOM_ALLERGEN_KEY_RE.test(key);
}

function allergenDisplayName(key: string): string {
  if (isCustomAllergenKey(key)) {
    return customAllergenSubstance(key) ?? key;
  }
  return ALLERGEN_LABELS[key] ?? key;
}

function fallbackAllergenAdjustments(userAllergens: readonly string[]): string[] {
  return userAllergens
    .map((key) => {
      const predefined = ALLERGEN_ADJUSTMENT_FALLBACKS[key];
      if (predefined) return predefined;
      if (isCustomAllergenKey(key)) {
        const substance = customAllergenSubstance(key);
        if (!substance) return null;
        return `Se ha modificado la receta por el alérgeno o intolerancia: ${substance}.`;
      }
      return null;
    })
    .filter((note): note is string => typeof note === "string" && note.length > 0);
}

function parseUserAllergens(body: unknown): string[] {
  const raw = (body as Record<string, unknown> | null)?.userAllergens;
  if (!Array.isArray(raw)) return [];
  const seen = new Set<string>();
  const predefined: string[] = [];
  const customs: string[] = [];
  for (const item of raw) {
    if (typeof item !== "string") continue;
    const key = item.trim().toLowerCase();
    if (!isValidAllergenKey(key) || seen.has(key)) continue;
    seen.add(key);
    if (isCustomAllergenKey(key)) {
      customs.push(key);
    } else {
      predefined.push(key);
    }
  }
  customs.sort();
  return [...predefined, ...customs.slice(0, MAX_CUSTOM_ALLERGENS)];
}

const OIL_CATALOG_KEYS = new Set([
  "evoo",
  "olive",
  "sunflower",
  "coconut",
  "seed",
]);
const DIET_PATTERN_KEYS = new Set([
  "omnivore",
  "vegetarian",
  "vegan",
  "pescatarian",
]);
const SPICE_LEVEL_KEYS = new Set(["none", "mild", "medium", "hot"]);
const MAX_DISLIKED_INGREDIENTS = 20;
const MAX_DISLIKED_INGREDIENT_LENGTH = 40;

type CookingPreferencesPayload = {
  preferredOil: string;
  fryingOil: string;
  dietPattern: string;
  dislikedIngredients: string[];
  spiceLevel: string;
  defaultServings: number;
};

function oilDisplayName(key: string): string {
  if (key.startsWith("other:")) {
    const substance = key.slice("other:".length).trim();
    if (substance.length > 0) {
      return substance[0]!.toUpperCase() + substance.slice(1);
    }
  }
  switch (key) {
    case "evoo":
      return "Aceite de oliva virgen extra";
    case "olive":
      return "Aceite de oliva";
    case "sunflower":
      return "Aceite de girasol";
    case "coconut":
      return "Aceite de coco";
    case "seed":
      return "Aceite de semillas";
    default:
      return "Aceite de oliva virgen extra";
  }
}

function normalizeOilPreferenceKey(
  raw: unknown,
  fallback: string,
  allowSameAsDefault: boolean,
): string {
  if (typeof raw !== "string") return fallback;
  const key = raw.trim().toLowerCase();
  if (allowSameAsDefault && key === "same_as_default") return key;
  if (OIL_CATALOG_KEYS.has(key)) return key;
  if (key.startsWith("other:")) {
    const substance = key.slice("other:".length).trim();
    if (
      substance.length > 0 &&
      substance.length <= 40 &&
      /^[a-z0-9][a-z0-9 _-]{0,39}$/.test(substance)
    ) {
      return `other:${substance}`;
    }
  }
  return fallback;
}

function normalizeDietPatternKey(raw: unknown): string {
  if (typeof raw !== "string") return "omnivore";
  const key = raw.trim().toLowerCase();
  return DIET_PATTERN_KEYS.has(key) ? key : "omnivore";
}

function normalizeSpiceLevelKey(raw: unknown): string {
  if (typeof raw !== "string") return "mild";
  const key = raw.trim().toLowerCase();
  return SPICE_LEVEL_KEYS.has(key) ? key : "mild";
}

function normalizeDefaultServings(raw: unknown): number {
  const value = typeof raw === "number"
    ? Math.round(raw)
    : typeof raw === "string"
    ? Number.parseInt(raw, 10)
    : NaN;
  if (!Number.isFinite(value) || value < 1 || value > 12) return 4;
  return value;
}

function normalizeDislikedIngredients(raw: unknown): string[] {
  if (!Array.isArray(raw)) return [];
  const seen = new Set<string>();
  const out: string[] = [];
  for (const item of raw) {
    if (typeof item !== "string") continue;
    const normalized = item.trim().toLowerCase().replace(/\s+/g, " ");
    if (
      normalized.length === 0 ||
      normalized.length > MAX_DISLIKED_INGREDIENT_LENGTH ||
      seen.has(normalized)
    ) {
      continue;
    }
    seen.add(normalized);
    out.push(normalized);
    if (out.length >= MAX_DISLIKED_INGREDIENTS) break;
  }
  return out;
}

function parseCookingPreferences(
  body: unknown,
): CookingPreferencesPayload | null {
  const raw = (body as Record<string, unknown> | null)?.cookingPreferences;
  if (raw == null || typeof raw !== "object" || Array.isArray(raw)) {
    return null;
  }
  const prefs = raw as Record<string, unknown>;
  const preferredOil = normalizeOilPreferenceKey(
    prefs.preferredOil,
    "evoo",
    false,
  );
  let fryingOil = normalizeOilPreferenceKey(
    prefs.fryingOil,
    "same_as_default",
    true,
  );
  if (fryingOil === "same_as_default") {
    fryingOil = preferredOil;
  }
  return {
    preferredOil,
    fryingOil,
    dietPattern: normalizeDietPatternKey(prefs.dietPattern),
    dislikedIngredients: normalizeDislikedIngredients(prefs.dislikedIngredients),
    spiceLevel: normalizeSpiceLevelKey(prefs.spiceLevel),
    defaultServings: normalizeDefaultServings(prefs.defaultServings),
  };
}

function buildCookingPreferenceRules(
  prefs: CookingPreferencesPayload,
): string {
  const preferredOilName = oilDisplayName(prefs.preferredOil);
  const fryingOilName = oilDisplayName(prefs.fryingOil);

  const dietRules = (() => {
    switch (prefs.dietPattern) {
      case "vegetarian":
        return `- Diet pattern: vegetarian. Do NOT use meat, poultry, or fish/seafood. Eggs and dairy are allowed unless allergens forbid them. Align tags (e.g. vegetarian) when applicable.`;
      case "vegan":
        return `- Diet pattern: vegan. Do NOT use any animal products (meat, fish, eggs, dairy, honey, gelatin). Use plant analogues. Align tags (e.g. vegan) when applicable.`;
      case "pescatarian":
        return `- Diet pattern: pescatarian. Fish and seafood are allowed; do NOT use meat or poultry. Align tags when applicable.`;
      default:
        return `- Diet pattern: omnivore. No extra protein restrictions beyond allergens and dislikes.`;
    }
  })();

  const spiceRules = (() => {
    switch (prefs.spiceLevel) {
      case "none":
        return `- Spice level: none. Avoid chili, hot paprika, cayenne, fresh hot peppers, and similar heat. Mild sweet paprika is OK if traditional.`;
      case "medium":
        return `- Spice level: medium. Moderate heat is welcome (guindilla, chile, hot paprika) without making the dish extremely spicy.`;
      case "hot":
        return `- Spice level: hot. Prefer noticeably spicy seasoning when it fits the dish.`;
      default:
        return `- Spice level: mild. Light warmth only; do not make dishes strongly spicy unless the user asks.`;
    }
  })();

  const dislikeRules = prefs.dislikedIngredients.length > 0
    ? `- Disliked ingredients (taste preference, NOT allergies): ${
      prefs.dislikedIngredients.join(", ")
    }. Avoid them or substitute quietly. Never return allergen_conflict for these; they are not allergens.`
    : `- Disliked ingredients: none configured.`;

  return `

COOKING PREFERENCES (personalization — apply when inventing or adapting; user text overrides servings/spice if they specify otherwise):
- Everyday oil: ${preferredOilName}. When the recipe needs oil that is NOT deep-frying / frying in abundant hot oil, use this oil name (translated to the recipe language). Do NOT default to AOVE/EVOO or generic "oil"/"aceite".
- Frying oil (abundant hot oil / deep-fry only): ${fryingOilName}. Use this instead of sunflower defaults for fritters, french fries, churros, fried chicken, etc.
- Keep specialty oils only when the dish specifically requires them (e.g. sesame for Asian dressings) and they do not conflict with allergens.
${dietRules}
${dislikeRules}
${spiceRules}
- Default servings: ${prefs.defaultServings}. If the user does not specify a serving count, use ${prefs.defaultServings} (not the cuisine's "most common" count).`;
}

function filterAllergenKeysAgainstUser(
  raw: unknown,
  userAllergens: readonly string[],
): string[] {
  if (!Array.isArray(raw)) return [];
  const allowed = new Set(userAllergens);
  const seen = new Set<string>();
  const out: string[] = [];
  for (const item of raw) {
    if (typeof item !== "string") continue;
    const key = item.trim().toLowerCase();
    if (!allowed.has(key) || seen.has(key)) continue;
    seen.add(key);
    out.push(key);
  }
  return out;
}

/** Fold common Spanish/Portuguese diacritics for deterministic matching. */
function foldDiacritics(input: string): string {
  return input
    .normalize("NFD")
    .replace(/\p{M}/gu, "")
    .toLowerCase();
}

function isWordChar(ch: string | undefined): boolean {
  if (!ch) return false;
  return /[\p{L}\p{N}]/u.test(ch);
}

/** Whole-term match so "pan" does not hit "empanada". */
function containsTerm(haystack: string, term: string): boolean {
  const needle = foldDiacritics(term.trim());
  if (!needle) return false;
  const text = foldDiacritics(haystack);
  let from = 0;
  while (from <= text.length) {
    const idx = text.indexOf(needle, from);
    if (idx < 0) return false;
    const before = idx === 0 ? undefined : text[idx - 1];
    const afterIdx = idx + needle.length;
    const after = afterIdx >= text.length ? undefined : text[afterIdx];
    if (!isWordChar(before) && !isWordChar(after)) return true;
    from = idx + 1;
  }
  return false;
}

type AllergenTaxonomy = {
  /** Ingredient terms that typically indicate the allergen is present. */
  unsafe: readonly string[];
  /** Markers that make an otherwise unsafe ingredient acceptable. */
  safeMarkers?: readonly string[];
};

/**
 * Maintained taxonomy for predefined allergen keys. Matching is deterministic
 * (substring with word boundaries on folded text). Safe markers allow
 * supermarket adaptations (e.g. "queso sin lactosa" for lactose_free).
 */
const ALLERGEN_TAXONOMY: Record<string, AllergenTaxonomy> = {
  gluten_free: {
    unsafe: [
      "trigo",
      "harina",
      "gluten",
      "pan",
      "pan rallado",
      "pasta",
      "espagueti",
      "macarron",
      "fideo",
      "hojaldre",
      "masa",
      "galleta",
      "cerveza",
      "seitan",
      "wheat",
      "flour",
      "bread",
      "pastry",
      "noodle",
      "couscous",
      "semola",
      "cebada",
      "centeno",
      "avena",
    ],
    safeMarkers: [
      "sin gluten",
      "gluten-free",
      "gluten free",
      "de arroz",
      "de maiz",
      "trigo sarraceno",
      "buckwheat",
    ],
  },
  lactose_free: {
    unsafe: [
      "leche",
      "queso",
      "yogur",
      "yogurt",
      "mantequilla",
      "nata",
      "crema",
      "lactosa",
      "milk",
      "cheese",
      "butter",
      "cream",
      "whey",
      "suero",
    ],
    safeMarkers: [
      "sin lactosa",
      "lactose-free",
      "lactose free",
      "de avena",
      "de soja",
      "de almendra",
      "de coco",
      "vegetal",
      "vegano",
      "vegan",
    ],
  },
  dairy_free: {
    unsafe: [
      "leche",
      "queso",
      "yogur",
      "yogurt",
      "mantequilla",
      "nata",
      "crema",
      "lactosa",
      "lacteo",
      "milk",
      "cheese",
      "butter",
      "cream",
      "whey",
      "suero",
      "bechamel",
    ],
    // Lactose-free dairy is still dairy — not a safe marker here.
    safeMarkers: [
      "de avena",
      "de soja",
      "de almendra",
      "de coco",
      "vegetal",
      "vegano",
      "vegan",
      "plant-based",
      "sin lacteos",
      "dairy-free",
      "dairy free",
    ],
  },
  egg_free: {
    unsafe: [
      "huevo",
      "huevos",
      "egg",
      "eggs",
      "mayonesa",
      "mayonnaise",
      "clara",
      "yema",
    ],
    safeMarkers: ["sin huevo", "egg-free", "egg free", "sustituto de huevo"],
  },
  nut_free: {
    unsafe: [
      "almendra",
      "nuez",
      "nueces",
      "avellana",
      "anacardo",
      "pistacho",
      "nuez de brasil",
      "nuez de pecan",
      "macadamia",
      "frutos secos",
      "almond",
      "walnut",
      "hazelnut",
      "cashew",
      "pistachio",
    ],
    safeMarkers: ["sin frutos secos", "nut-free", "nut free"],
  },
  peanut_free: {
    unsafe: [
      "cacahuete",
      "cacahuate",
      "mani",
      "peanut",
      "crema de cacahuete",
      "mantequilla de cacahuete",
    ],
    safeMarkers: ["sin cacahuete", "peanut-free", "peanut free"],
  },
  soy_free: {
    unsafe: [
      "soja",
      "soy",
      "tofu",
      "edamame",
      "miso",
      "tempeh",
      "salsa de soja",
      "soy sauce",
    ],
    safeMarkers: ["sin soja", "soy-free", "soy free"],
  },
  fish_free: {
    unsafe: [
      "pescado",
      "fish",
      "salmon",
      "atun",
      "bacalao",
      "merluza",
      "sardina",
      "anchoa",
      "trout",
      "cod",
      "tuna",
    ],
    safeMarkers: ["sin pescado", "fish-free", "fish free"],
  },
  shellfish_free: {
    unsafe: [
      "marisco",
      "gamba",
      "langostino",
      "camaron",
      "mejillón",
      "mejillon",
      "calamar",
      "pulpo",
      "ostra",
      "almeja",
      "shrimp",
      "prawn",
      "mussel",
      "squid",
      "shellfish",
    ],
    safeMarkers: ["sin marisco", "shellfish-free", "shellfish free"],
  },
  sugar_free: {
    unsafe: [
      "azucar",
      "sugar",
      "miel",
      "honey",
      "sirope",
      "syrup",
      "melaza",
      "panela",
    ],
    safeMarkers: [
      "sin azucar",
      "sugar-free",
      "sugar free",
      "edulcorante",
      "stevia",
      "eritritol",
    ],
  },
};

function ingredientNamesFromRecipe(result: Record<string, unknown>): string[] {
  if (!Array.isArray(result.ingredients)) return [];
  const names: string[] = [];
  for (const item of result.ingredients) {
    if (!item || typeof item !== "object") continue;
    const name = (item as Record<string, unknown>).name;
    if (typeof name === "string" && name.trim()) {
      names.push(name.trim());
    }
  }
  return names;
}

function stepDescriptionsFromRecipe(result: Record<string, unknown>): string[] {
  if (!Array.isArray(result.steps)) return [];
  const descriptions: string[] = [];
  for (const item of result.steps) {
    if (!item || typeof item !== "object") continue;
    const description = (item as Record<string, unknown>).description;
    if (typeof description === "string" && description.trim()) {
      descriptions.push(description.trim());
    }
  }
  return descriptions;
}

/** True when the text is telling the cook to avoid/omit the allergen. */
function textAvoidsAllergen(text: string, allergenKey: string): boolean {
  const lower = text.toLowerCase();
  if (
    /\b(sin|evitar|evita|omite|omitir|quita|quitar|no\s+uses|no\s+añadas|no\s+agregues|without|avoid|omit|remove|skip)\b/i
      .test(lower)
  ) {
    return true;
  }
  if (isCustomAllergenKey(allergenKey)) {
    const substance = customAllergenSubstance(allergenKey);
    if (substance && containsTerm(text, `sin ${substance}`)) return true;
    return false;
  }
  const taxonomy = ALLERGEN_TAXONOMY[allergenKey];
  if (!taxonomy) return false;
  return (taxonomy.safeMarkers ?? []).some((marker) =>
    containsTerm(text, marker)
  );
}

/** True when a step looks like it adds an allergen rather than avoiding it. */
function stepAddsAllergen(step: string, allergenKey: string): boolean {
  if (textAvoidsAllergen(step, allergenKey)) return false;
  if (isCustomAllergenKey(allergenKey)) {
    const substance = customAllergenSubstance(allergenKey);
    if (!substance) return false;
    return containsTerm(step, substance);
  }
  const taxonomy = ALLERGEN_TAXONOMY[allergenKey];
  if (!taxonomy) return false;
  return taxonomy.unsafe.some((term) => containsTerm(step, term));
}

function ingredientViolatesAllergen(
  ingredientName: string,
  allergenKey: string,
): boolean {
  if (isCustomAllergenKey(allergenKey)) {
    const substance = customAllergenSubstance(allergenKey);
    if (!substance) return false;
    return containsTerm(ingredientName, substance);
  }

  const taxonomy = ALLERGEN_TAXONOMY[allergenKey];
  if (!taxonomy) return false;

  const hasUnsafe = taxonomy.unsafe.some((term) =>
    containsTerm(ingredientName, term)
  );
  if (!hasUnsafe) return false;

  const markers = taxonomy.safeMarkers ?? [];
  const hasSafe = markers.some((marker) => containsTerm(ingredientName, marker));
  return !hasSafe;
}

/**
 * Returns user allergen keys still present (unadapted) in recipe ingredients
 * or in steps that instruct adding those allergens (ignoring avoid/omit wording).
 */
function findConflictingAllergensInRecipe(
  result: Record<string, unknown>,
  userAllergens: readonly string[],
): string[] {
  if (userAllergens.length === 0) return [];
  const ingredients = ingredientNamesFromRecipe(result);
  const steps = stepDescriptionsFromRecipe(result);
  if (ingredients.length === 0 && steps.length === 0) return [];

  const conflicting: string[] = [];
  for (const allergen of userAllergens) {
    const inIngredients = ingredients.some((name) =>
      ingredientViolatesAllergen(name, allergen)
    );
    const inSteps = steps.some((step) => stepAddsAllergen(step, allergen));
    if (inIngredients || inSteps) conflicting.push(allergen);
  }
  return conflicting;
}

/** Drop *_free tags that contradict explicit ingredients; keep custom tags. */
function scrubContradictoryFreeTags(
  tags: unknown,
  result: Record<string, unknown>,
): string[] | null {
  if (!Array.isArray(tags)) return null;
  const ingredients = ingredientNamesFromRecipe(result);
  const cleaned: string[] = [];
  for (const entry of tags) {
    if (typeof entry !== "string") continue;
    const tag = entry.trim();
    if (!tag) continue;
    if ((SIN_TAG_KEYS as readonly string[]).includes(tag)) {
      const contradicts = ingredients.some((name) =>
        ingredientViolatesAllergen(name, tag)
      );
      if (contradicts) continue;
    }
    cleaned.push(tag);
  }
  return cleaned;
}

function allergenConflictResponse(
  conflicting: readonly string[],
  message?: string,
): Response {
  const named = conflicting.map((key) => allergenDisplayName(key)).join(", ");
  return jsonResponse(
    {
      error: "allergen_conflict",
      message: message && message.trim().length > 0
        ? message.trim()
        : `No se puede crear la receta sin el alérgeno o intolerancia: ${named}.`,
      conflictingAllergens: [...conflicting],
    },
    422,
  );
}

function normalizeAdaptedTitleMarker(title: unknown): string {
  if (typeof title !== "string") return "";
  return title
    .trim()
    // Keep the adaptation marker, but force lowercase ("adaptado" / "adapted").
    .replace(/\bAdaptad([oa]s?)\b/g, (_m, ending: string) => `adaptad${ending}`)
    .replace(/\bAdapted\b/g, "adapted");
}

function hasAllergenAdaptationSignal(
  result: Record<string, unknown>,
  allergenAdjustments: readonly string[],
): boolean {
  if (allergenAdjustments.length > 0) return true;
  const title = typeof result.title === "string" ? result.title : "";
  return /adaptad|adapted/i.test(title);
}

const tagsSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    tags: {
      type: "array",
      items: { type: "string", enum: [...SUGGESTED_RECIPE_TAG_KEYS] },
    },
  },
  required: ["tags"],
};

const nutritionSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    calories: { type: ["integer", "null"], minimum: 0 },
    protein: { type: ["integer", "null"], minimum: 0 },
    carbohydrates: { type: ["integer", "null"], minimum: 0 },
    fat: { type: ["integer", "null"], minimum: 0 },
    fiber: { type: ["integer", "null"], minimum: 0 },
  },
  required: ["calories", "protein", "carbohydrates", "fat", "fiber"],
};

const ingredientItemSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    name: { type: "string" },
    quantity: { type: ["number", "null"] },
    unit: { type: ["string", "null"], enum: [...PREDEFINED_UNITS, null] },
    category: { type: "string", enum: [...INGREDIENT_CATEGORY_KEYS] },
    isOptional: { type: "boolean" },
    isToTaste: { type: "boolean" },
  },
  required: [
    "name",
    "quantity",
    "unit",
    "category",
    "isOptional",
    "isToTaste",
  ],
};

const stepItemSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    description: { type: "string" },
    isOptional: { type: "boolean" },
  },
  required: ["description", "isOptional"],
};

const parseIngredientsSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    ingredients: {
      type: "array",
      items: ingredientItemSchema,
    },
  },
  required: ["ingredients"],
};

const parseStepsSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    steps: {
      type: "array",
      items: stepItemSchema,
    },
  },
  required: ["steps"],
};

const PARSE_INGREDIENTS_SYSTEM_PROMPT =
  `You parse spoken or pasted ingredient lists for a meal planning app into structured ingredients.

Rules:
- Output ONLY the ingredients JSON schema. Do not invent a full recipe, title, steps, or nutrition.
- Use the SAME language as the input text for ingredient names.
- Parse quantities and units when present. Use isToTaste=true with null quantity/unit for "al gusto" / "to taste".
- Keep ingredient names short and SINGULAR; capitalize the first letter.
- Assign each ingredient the best matching category key from the allowed enum.
- Mark garnish or truly optional items with isOptional=true.
- Include every edible ingredient mentioned. Do not invent ingredients that were not said or written.
- When oil is mentioned generically, prefer a specific oil name (extra virgin olive oil by default).`;

const PARSE_STEPS_SYSTEM_PROMPT =
  `You parse spoken or pasted cooking instructions for a meal planning app into structured preparation steps.

Rules:
- Output ONLY the steps JSON schema. Do not invent ingredients, title, servings, or nutrition.
- Use the SAME language as the input text for step descriptions.
- Split into clear, actionable steps. Each step should be 1–3 sentences covering techniques, heat, timing, and cues when present.
- Preserve the cooking intent from the input; do not invent unrelated steps.
- Use isOptional=true only for clearly optional finishing notes.
- Include at least one non-optional step when the input describes any cooking action.`;

type NutritionInput = {
  calories?: number | null;
  protein?: number | null;
  carbohydrates?: number | null;
  fat?: number | null;
  fiber?: number | null;
};

const NUTRITION_FIELDS = [
  "calories",
  "protein",
  "carbohydrates",
  "fat",
  "fiber",
] as const;

function parseExistingNutrition(raw: unknown): NutritionInput | null {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return null;
  const source = raw as Record<string, unknown>;
  const parsed: NutritionInput = {};
  let hasAny = false;

  for (const field of NUTRITION_FIELDS) {
    const value = source[field];
    if (value === null || value === undefined || value === "") {
      parsed[field] = null;
      continue;
    }
    const num = typeof value === "number"
      ? value
      : typeof value === "string"
      ? Number(value.replace(",", "."))
      : NaN;
    if (!Number.isFinite(num) || num < 0) {
      parsed[field] = null;
      continue;
    }
    parsed[field] = Math.round(num);
    hasAny = true;
  }

  return hasAny ? parsed : null;
}

function formatExistingNutritionForPrompt(nutrition: NutritionInput): string {
  return NUTRITION_FIELDS
    .map((field) => {
      const value = nutrition[field];
      return `- ${field}: ${value === null || value === undefined ? "null" : value}`;
    })
    .join("\n");
}

function normalizeTags(parsed: Record<string, unknown>): string[] {
  const raw = parsed.tags;
  if (!Array.isArray(raw)) return [];

  const seen = new Set<string>();
  const tags: string[] = [];
  for (const entry of raw) {
    if (
      typeof entry !== "string" ||
      !(SUGGESTED_RECIPE_TAG_KEYS as readonly string[]).includes(entry) ||
      seen.has(entry)
    ) {
      continue;
    }
    seen.add(entry);
    tags.push(entry);
  }
  return tags;
}

function parseExistingTags(raw: unknown): string[] | null {
  if (!Array.isArray(raw)) return null;
  const tags = normalizeTags({ tags: raw });
  return tags.length > 0 ? tags : null;
}

/** Coerce nutrition payload to non-negative integers (or null). */
function normalizeNutrition(
  parsed: Record<string, unknown>,
): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  for (const field of NUTRITION_FIELDS) {
    const value = parsed[field];
    if (value === null || value === undefined) {
      out[field] = null;
      continue;
    }
    const num = typeof value === "number"
      ? value
      : typeof value === "string"
      ? Number(value.replace(",", "."))
      : NaN;
    out[field] = Number.isFinite(num) && num >= 0 ? Math.round(num) : null;
  }
  return out;
}

const recipeSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    error: { type: "string", enum: ["not_a_recipe_request", "allergen_conflict"] },
    message: { type: "string" },
    conflictingAllergens: {
      type: "array",
      items: { type: "string" },
    },
    allergenAdjustments: {
      type: "array",
      items: { type: "string" },
    },
    adjustedAllergens: {
      type: "array",
      items: { type: "string" },
    },
    title: { type: "string" },
    servings: { type: "integer", minimum: 1 },
    prepTime: { type: ["integer", "null"], minimum: 0 },
    cookTime: { type: ["integer", "null"], minimum: 0 },
    detectedLang: { type: "string" },
    tips: { type: ["string", "null"] },
    tags: {
      type: "array",
      items: { type: "string", enum: [...SUGGESTED_RECIPE_TAG_KEYS] },
    },
    ingredients: {
      type: "array",
      items: ingredientItemSchema,
    },
    steps: {
      type: "array",
      items: stepItemSchema,
    },
    nutrition: nutritionSchema,
  },
};

const editIngredientItemSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    name: { type: "string" },
    quantity: { type: ["number", "null"] },
    unit: { type: ["string", "null"] },
    category: { type: "string", enum: [...INGREDIENT_CATEGORY_KEYS] },
    isOptional: { type: "boolean" },
    isIncluded: { type: "boolean" },
    isToTaste: { type: "boolean" },
  },
  required: [
    "name",
    "quantity",
    "unit",
    "category",
    "isOptional",
    "isToTaste",
  ],
};

const editOriginSchema = {
  type: ["object", "null"],
  additionalProperties: false,
  properties: {
    communityCode: { type: "string", enum: [...SPAIN_COMMUNITY_CODES] },
    provinceCode: { type: ["string", "null"] },
    locality: { type: ["string", "null"] },
  },
  required: ["communityCode", "provinceCode", "locality"],
};

const editRecipeSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    error: { type: "string", enum: ["not_a_recipe_request", "allergen_conflict"] },
    message: { type: "string" },
    conflictingAllergens: {
      type: "array",
      items: { type: "string" },
    },
    allergenAdjustments: {
      type: "array",
      items: { type: "string" },
    },
    adjustedAllergens: {
      type: "array",
      items: { type: "string" },
    },
    title: { type: "string" },
    servings: { type: "integer", minimum: 1 },
    prepTime: { type: ["integer", "null"], minimum: 0 },
    cookTime: { type: ["integer", "null"], minimum: 0 },
    tips: { type: ["string", "null"] },
    origin: editOriginSchema,
    tags: {
      type: "array",
      items: { type: "string" },
    },
    ingredients: {
      type: "array",
      items: editIngredientItemSchema,
    },
    steps: {
      type: "array",
      items: stepItemSchema,
    },
    nutrition: nutritionSchema,
  },
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

/** Charge quota only after input validation, immediately before an LLM call. */
async function requireAiQuota(
  adminClient: ReturnType<typeof createClient>,
  userId: string,
  req: Request,
): Promise<Response | null> {
  const quotaResult = await enforceAiQuota(
    adminClient,
    userId,
    corsHeaders,
    req,
  );
  return quotaResult.ok ? null : quotaResult.response;
}

const DEFAULT_GEMINI_MODEL = "gemini-3.5-flash-lite";
const DEFAULT_GEMINI_FALLBACKS = [
  "gemini-3.5-flash",
  "gemini-2.0-flash",
];

function getLlmConfig() {
  const apiKey = Deno.env.get("LLM_API_KEY");
  const baseUrl = Deno.env.get("LLM_BASE_URL") ??
    "https://generativelanguage.googleapis.com/v1beta/openai/";
  // gemini-2.5-flash is blocked for new Google AI projects (404 NOT_FOUND).
  // Prefer gemini-3.5-flash-lite (cheap multimodal) or gemini-3.5-flash (higher quality).
  const model = Deno.env.get("LLM_MODEL") ?? DEFAULT_GEMINI_MODEL;
  return { apiKey, baseUrl: baseUrl.replace(/\/?$/, "/"), model };
}

function parseModelList(raw: string | undefined): string[] {
  if (!raw) return [];
  const seen = new Set<string>();
  const models: string[] = [];
  for (const entry of raw.split(",")) {
    const model = entry.trim();
    if (!model || seen.has(model)) continue;
    seen.add(model);
    models.push(model);
  }
  return models;
}

/** Primary model first, then fallbacks when the current one is saturated. */
function getLlmModels(baseUrl: string, primary: string): string[] {
  const configuredFallbacks = parseModelList(Deno.env.get("LLM_FALLBACK_MODELS"));
  const defaults = isGoogleGeminiEndpoint(baseUrl)
    ? DEFAULT_GEMINI_FALLBACKS.filter((model) => model !== primary)
    : [];
  const fallbacks = configuredFallbacks.length > 0
    ? configuredFallbacks.filter((model) => model !== primary)
    : defaults;
  return [primary, ...fallbacks];
}

function isGoogleGeminiEndpoint(baseUrl: string): boolean {
  return baseUrl.includes("generativelanguage.googleapis.com");
}

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function isTransientLlmStatus(status: number): boolean {
  return status === 500 || status === 502 || status === 503 || status === 504;
}

type RecipeImagePayload = { mimeType: string; base64: string };

type CallLlmOptions = {
  preferJsonObject?: boolean;
  minMaxTokens?: number;
  /** Optional images as data URL payloads for multimodal chat completions. */
  images?: RecipeImagePayload[];
  temperature?: number;
  maxAttempts?: number;
  totalBudgetMs?: number;
  fetchTimeoutMs?: number;
  maxDelayMs?: number;
};

function buildUserContent(
  userPrompt: string,
  images?: RecipeImagePayload[],
): string | Array<Record<string, unknown>> {
  if (!images?.length) return userPrompt;
  return [
    { type: "text", text: userPrompt },
    ...images.map((image) => ({
      type: "image_url",
      image_url: {
        url: `data:${image.mimeType};base64,${image.base64}`,
      },
    })),
  ];
}

function extractJsonPayload(content: string): Record<string, unknown> | null {
  const trimmed = content.trim();
  if (!trimmed) return null;

  try {
    return JSON.parse(trimmed) as Record<string, unknown>;
  } catch {
    // Continue with fallbacks.
  }

  const fenced = trimmed.match(/```(?:json)?\s*([\s\S]*?)```/i);
  if (fenced) {
    try {
      return JSON.parse(fenced[1].trim()) as Record<string, unknown>;
    } catch {
      // Continue with fallbacks.
    }
  }

  const start = trimmed.indexOf("{");
  const end = trimmed.lastIndexOf("}");
  if (start >= 0 && end > start) {
    try {
      return JSON.parse(trimmed.slice(start, end + 1)) as Record<string, unknown>;
    } catch {
      return null;
    }
  }

  return null;
}

function getMessageContent(data: unknown): string {
  const message = (data as {
    choices?: Array<{ message?: Record<string, unknown> }>;
  })?.choices?.[0]?.message;

  if (!message) return "";

  const content = message.content;
  if (typeof content === "string" && content.trim()) {
    return content;
  }

  const reasoning = message.reasoning;
  if (typeof reasoning === "string" && reasoning.trim()) {
    return reasoning;
  }

  return "";
}

function isCerebrasProvider(baseUrl: string): boolean {
  return baseUrl.includes("cerebras.ai");
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function isNumberOrNull(value: unknown): value is number | null {
  return value === null || (typeof value === "number" && Number.isFinite(value));
}

function isIntegerOrNull(value: unknown, minimum = 0): value is number | null {
  return value === null ||
    (typeof value === "number" && Number.isInteger(value) && value >= minimum);
}

function isValidUnit(value: unknown): boolean {
  return value === null ||
    (typeof value === "string" && (PREDEFINED_UNITS as readonly string[]).includes(value));
}

function isValidIngredient(item: unknown): boolean {
  if (!item || typeof item !== "object") return false;
  const ingredient = item as Record<string, unknown>;

  if (!isNonEmptyString(ingredient.name)) return false;
  if (!isNumberOrNull(ingredient.quantity)) return false;
  if (!isValidUnit(ingredient.unit)) return false;
  if (
    typeof ingredient.category !== "string" ||
    !(INGREDIENT_CATEGORY_KEYS as readonly string[]).includes(ingredient.category)
  ) {
    return false;
  }
  if (typeof ingredient.isOptional !== "boolean") return false;
  if (typeof ingredient.isToTaste !== "boolean") return false;

  return true;
}

const MAX_STEP_DESCRIPTION_LENGTH = 1000;

function isValidStep(item: unknown): boolean {
  if (!item || typeof item !== "object") return false;
  const step = item as Record<string, unknown>;

  return isNonEmptyString(step.description) &&
    (step.description as string).length <= MAX_STEP_DESCRIPTION_LENGTH &&
    typeof step.isOptional === "boolean";
}

function validateGeneratedRecipe(parsed: Record<string, unknown>): boolean {
  if (parsed.error === "not_a_recipe_request") {
    return true;
  }

  if (parsed.error === "allergen_conflict") {
    // Conflict responses must not include a recipe body — only the error payload.
    return typeof parsed.message === "string" &&
      parsed.message.trim().length > 0 &&
      Array.isArray(parsed.conflictingAllergens);
  }

  if (!isNonEmptyString(parsed.title)) return false;
  if (typeof parsed.servings !== "number" || !Number.isInteger(parsed.servings) ||
    parsed.servings < 1) {
    return false;
  }
  if (!isIntegerOrNull(parsed.prepTime)) return false;
  if (!isIntegerOrNull(parsed.cookTime)) return false;
  if (typeof parsed.detectedLang !== "string" || !parsed.detectedLang.trim()) {
    return false;
  }
  if (parsed.tips !== null && typeof parsed.tips !== "string") return false;

  if (!Array.isArray(parsed.tags)) return false;
  for (const tag of parsed.tags) {
    if (
      typeof tag !== "string" ||
      !(SUGGESTED_RECIPE_TAG_KEYS as readonly string[]).includes(tag)
    ) {
      return false;
    }
  }

  if (!Array.isArray(parsed.ingredients) || parsed.ingredients.length === 0) {
    return false;
  }
  let hasRequiredIngredient = false;
  for (const ingredient of parsed.ingredients) {
    if (!isValidIngredient(ingredient)) return false;
    const item = ingredient as Record<string, unknown>;
    if (item.isOptional !== true && item.isToTaste !== true) {
      hasRequiredIngredient = true;
    }
  }
  if (!hasRequiredIngredient) return false;

  if (!Array.isArray(parsed.steps) || parsed.steps.length === 0) return false;
  let hasRequiredStep = false;
  for (const step of parsed.steps) {
    if (!isValidStep(step)) return false;
    if ((step as Record<string, unknown>).isOptional !== true) {
      hasRequiredStep = true;
    }
  }
  if (!hasRequiredStep) return false;

  if (!parsed.nutrition || typeof parsed.nutrition !== "object") return false;
  return validateAgainstSchema(
    parsed.nutrition as Record<string, unknown>,
    "recipe_nutrition",
    nutritionSchema,
  );
}

function isValidEditedIngredient(item: unknown): boolean {
  if (!item || typeof item !== "object") return false;
  const ingredient = item as Record<string, unknown>;

  if (!isNonEmptyString(ingredient.name)) return false;
  if (!isNumberOrNull(ingredient.quantity)) return false;
  if (ingredient.unit !== null && typeof ingredient.unit !== "string") {
    return false;
  }
  if (
    typeof ingredient.category !== "string" ||
    !(INGREDIENT_CATEGORY_KEYS as readonly string[]).includes(
      ingredient.category,
    )
  ) {
    return false;
  }
  if (typeof ingredient.isOptional !== "boolean") return false;
  if (
    ingredient.isIncluded !== undefined &&
    typeof ingredient.isIncluded !== "boolean"
  ) {
    return false;
  }
  if (typeof ingredient.isToTaste !== "boolean") return false;

  return true;
}

const MAX_EDITED_TAGS = 50;

function normalizeEditedTags(raw: unknown): string[] | null {
  if (!Array.isArray(raw)) return null;
  if (raw.length > MAX_EDITED_TAGS) return null;
  const seen = new Set<string>();
  const tags: string[] = [];
  for (const entry of raw) {
    if (typeof entry !== "string") continue;
    const trimmed = entry.trim();
    if (!trimmed || seen.has(trimmed)) continue;
    seen.add(trimmed);
    tags.push(trimmed);
  }
  return tags;
}

function validateEditedRecipe(parsed: Record<string, unknown>): boolean {
  if (parsed.error === "not_a_recipe_request") {
    return true;
  }

  if (parsed.error === "allergen_conflict") {
    return typeof parsed.message === "string" &&
      parsed.message.trim().length > 0 &&
      Array.isArray(parsed.conflictingAllergens);
  }

  if (typeof parsed.title !== "string") return false;
  if (
    typeof parsed.servings !== "number" ||
    !Number.isInteger(parsed.servings) ||
    parsed.servings < 1
  ) {
    return false;
  }
  if (!isIntegerOrNull(parsed.prepTime)) return false;
  if (!isIntegerOrNull(parsed.cookTime)) return false;
  // tips / origin / nutrition must be present; explicit null is allowed (clear).
  if (!Object.prototype.hasOwnProperty.call(parsed, "tips")) return false;
  if (parsed.tips !== null && typeof parsed.tips !== "string") return false;

  if (!Object.prototype.hasOwnProperty.call(parsed, "origin")) return false;
  if (parsed.origin === null) {
    // explicit clear / unset
  } else if (typeof parsed.origin === "object" && !Array.isArray(parsed.origin)) {
    parsed.origin = normalizeOrigin(parsed.origin);
  } else {
    return false;
  }

  const normalizedTags = normalizeEditedTags(parsed.tags);
  if (normalizedTags === null) return false;
  const scrubbedTags = scrubContradictoryFreeTags(normalizedTags, parsed);
  if (scrubbedTags === null) return false;
  parsed.tags = scrubbedTags;

  if (!Array.isArray(parsed.ingredients)) return false;
  for (const ingredient of parsed.ingredients) {
    if (!isValidEditedIngredient(ingredient)) return false;
    const entry = ingredient as Record<string, unknown>;
    if (entry.isOptional === true && entry.isIncluded === undefined) {
      entry.isIncluded = true;
    }
    if (entry.isOptional !== true) {
      entry.isIncluded = true;
    }
  }

  if (!Array.isArray(parsed.steps)) return false;
  for (const step of parsed.steps) {
    if (!isValidStep(step)) return false;
  }

  if (!Object.prototype.hasOwnProperty.call(parsed, "nutrition")) return false;
  if (parsed.nutrition === null) {
    parsed.nutrition = {
      calories: null,
      protein: null,
      carbohydrates: null,
      fat: null,
      fiber: null,
    };
  } else if (
    typeof parsed.nutrition === "object" &&
    !Array.isArray(parsed.nutrition)
  ) {
    parsed.nutrition = normalizeNutrition(
      parsed.nutrition as Record<string, unknown>,
    );
  } else {
    return false;
  }

  return true;
}

function validateAgainstSchema(
  parsed: Record<string, unknown>,
  schemaName: string,
  schema: Record<string, unknown>,
): boolean {
  if (schemaName === "recipe_nutrition" || schema === nutritionSchema) {
    const normalized = normalizeNutrition(parsed);
    Object.assign(parsed, normalized);

    const calories = parsed.calories;
    const protein = parsed.protein;
    const carbohydrates = parsed.carbohydrates;
    const fat = parsed.fat;
    const fiber = parsed.fiber;

    const isValidIntOrNull = (value: unknown) =>
      value === null ||
      (typeof value === "number" && Number.isInteger(value) && value >= 0);

    if (
      !isValidIntOrNull(calories) ||
      !isValidIntOrNull(protein) ||
      !isValidIntOrNull(carbohydrates) ||
      !isValidIntOrNull(fat) ||
      !isValidIntOrNull(fiber)
    ) {
      return false;
    }

    if (
      calories === null && protein === null &&
      carbohydrates === null && fat === null && fiber === null
    ) {
      return false;
    }

    return true;
  }

  if (schemaName === "generated_recipe" || schema === recipeSchema) {
    return validateGeneratedRecipe(parsed);
  }

  if (schemaName === "edited_recipe" || schema === editRecipeSchema) {
    return validateEditedRecipe(parsed);
  }

  if (schemaName === "recipe_tags" || schema === tagsSchema) {
    parsed.tags = normalizeTags(parsed);
    return Array.isArray(parsed.tags);
  }

  if (schemaName === "parsed_ingredients" || schema === parseIngredientsSchema) {
    if (!Array.isArray(parsed.ingredients) || parsed.ingredients.length === 0) {
      return false;
    }
    let hasRequiredIngredient = false;
    for (const ingredient of parsed.ingredients) {
      if (!isValidIngredient(ingredient)) return false;
      const item = ingredient as Record<string, unknown>;
      if (item.isOptional !== true && item.isToTaste !== true) {
        hasRequiredIngredient = true;
      }
    }
    return hasRequiredIngredient;
  }

  if (schemaName === "parsed_steps" || schema === parseStepsSchema) {
    if (!Array.isArray(parsed.steps) || parsed.steps.length === 0) {
      return false;
    }
    let hasRequiredStep = false;
    for (const step of parsed.steps) {
      if (!isValidStep(step)) return false;
      if ((step as Record<string, unknown>).isOptional !== true) {
        hasRequiredStep = true;
      }
    }
    return hasRequiredStep;
  }

  return true;
}

async function callLlm(
  systemPrompt: string,
  userPrompt: string,
  schemaName: string,
  schema: Record<string, unknown>,
  maxTokens = 8192,
  options: CallLlmOptions = {},
): Promise<Record<string, unknown>> {
  const { apiKey, baseUrl, model: primaryModel } = getLlmConfig();
  if (!apiKey) {
    throw new Error("not_configured");
  }

  const models = getLlmModels(baseUrl, primaryModel);
  const configuredMax = Deno.env.get("LLM_MAX_TOKENS");
  const parsedConfiguredMax = configuredMax
    ? Number.parseInt(configuredMax, 10)
    : NaN;
  const modeMax = Math.max(maxTokens, options.minMaxTokens ?? 0);
  const effectiveMax = Number.isFinite(parsedConfiguredMax) && parsedConfiguredMax > 0
    ? Math.max(parsedConfiguredMax, modeMax)
    : modeMax;

  const maxAttempts = options.maxAttempts ?? 3;
  const totalBudgetMs = options.totalBudgetMs ?? 240000;
  const maxDelayMs = options.maxDelayMs ?? 30000;
  const fetchTimeoutMs = options.fetchTimeoutMs ?? 180000;
  const startTime = Date.now();
  let lastFailure: "rate_limited" | "provider_unavailable" | "llm_failed" |
    "llm_invalid_response" = "llm_failed";

  for (let modelIndex = 0; modelIndex < models.length; modelIndex++) {
    const model = models[modelIndex];
    const hasNextModel = modelIndex < models.length - 1;
    let useJsonObject = options.preferJsonObject ?? false;

    for (let attempt = 1; attempt <= maxAttempts; attempt++) {
      const elapsedMs = Date.now() - startTime;
      if (elapsedMs >= totalBudgetMs) {
        throw new Error(lastFailure === "llm_failed" ? "rate_limited" : lastFailure);
      }

      const userContent = buildUserContent(userPrompt, options.images);

      const body: Record<string, unknown> = {
        model,
        max_tokens: effectiveMax,
        messages: [
          { role: "system", content: systemPrompt },
          { role: "user", content: userContent },
        ],
      };

      if (options.temperature != null) {
        body.temperature = options.temperature;
      }

      if (isCerebrasProvider(baseUrl)) {
        body.reasoning_format = "hidden";
      }

      if (useJsonObject) {
        body.response_format = { type: "json_object" };
        body.messages = [
          {
            role: "system",
            content:
              `${systemPrompt}\n\nRespond with a single valid JSON object only. No markdown, no commentary.`,
          },
          { role: "user", content: userContent },
        ];
      } else {
        body.response_format = {
          type: "json_schema",
          json_schema: {
            name: schemaName,
            schema,
            strict: false,
          },
        };
      }

      const remainingForAttempt = totalBudgetMs - (Date.now() - startTime);
      if (remainingForAttempt <= 0) {
        throw new Error(lastFailure === "llm_failed" ? "rate_limited" : lastFailure);
      }
      const attemptTimeoutMs = Math.min(fetchTimeoutMs, remainingForAttempt);

      const abortController = new AbortController();
      // Keep the timer alive through response body reads so total budget is enforced.
      const timeoutId = setTimeout(() => abortController.abort(), attemptTimeoutMs);

      let res: Response;
      try {
        res = await fetch(`${baseUrl}chat/completions`, {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            Authorization: `Bearer ${apiKey}`,
          },
          body: JSON.stringify(body),
          signal: abortController.signal,
        });

        if (res.status === 429 || isTransientLlmStatus(res.status)) {
          const errText = await res.text();
          clearTimeout(timeoutId);
          console.error("LLM API error:", model, res.status, errText);
          lastFailure = res.status === 429 ? "rate_limited" : "provider_unavailable";

          const switchNow = hasNextModel &&
            (isTransientLlmStatus(res.status) || attempt >= maxAttempts);
          if (switchNow) {
            console.warn(
              `LLM ${model} returned ${res.status}; switching to fallback ${models[modelIndex + 1]}`,
            );
            break;
          }

          if (attempt < maxAttempts) {
            const retryAfterHeader = res.headers.get("retry-after");
            const retryAfterSeconds = retryAfterHeader
              ? Number.parseInt(retryAfterHeader, 10)
              : NaN;
            const defaultDelay = res.status === 429
              ? attempt * 2000
              : attempt * 4000;
            let delayMs = Number.isFinite(retryAfterSeconds) && retryAfterSeconds > 0
              ? retryAfterSeconds * 1000
              : defaultDelay;
            delayMs = Math.min(delayMs, maxDelayMs);

            const remainingBudget = totalBudgetMs - (Date.now() - startTime);
            if (delayMs >= remainingBudget) {
              if (hasNextModel) {
                console.warn(
                  `LLM ${model} retry delay exceeds budget; switching to fallback ${models[modelIndex + 1]}`,
                );
                break;
              }
              throw new Error(lastFailure);
            }

            console.warn(
              `LLM ${model} ${res.status} (attempt ${attempt}/${maxAttempts}), retrying in ${delayMs}ms`,
            );
            await sleep(delayMs);
            continue;
          }
          throw new Error(lastFailure);
        }

        if (!res.ok) {
          const errText = await res.text();
          clearTimeout(timeoutId);
          console.error("LLM API error:", model, res.status, errText);

          // Prefer fixing schema/format 400s on the same model before falling back.
          const looksLikeFormatError =
            errText.includes("json_validate_failed") ||
            errText.includes("max completion tokens reached") ||
            errText.includes("does not support response format") ||
            errText.includes("json_schema") ||
            errText.includes("response_format");
          if (
            !useJsonObject &&
            attempt < maxAttempts &&
            (looksLikeFormatError || res.status === 400)
          ) {
            console.warn(
              "LLM 400/schema error; retrying with json_object mode on the same model",
            );
            useJsonObject = true;
            continue;
          }

          if (hasNextModel && (res.status === 404 || res.status === 400)) {
            console.warn(
              `LLM ${model} returned ${res.status}; switching to fallback ${models[modelIndex + 1]}`,
            );
            lastFailure = "llm_failed";
            break;
          }

          lastFailure = "llm_failed";
          throw new Error("llm_failed");
        }

        const data = await res.json();
        clearTimeout(timeoutId);
        const content = getMessageContent(data);
        const parsed = extractJsonPayload(content);

        if (parsed && validateAgainstSchema(parsed, schemaName, schema)) {
          if (model !== primaryModel) {
            console.warn(`LLM fallback succeeded with ${model}`);
          }
          return parsed;
        }

        console.error(
          "LLM invalid response content",
          JSON.stringify({
            model,
            schemaName,
            useJsonObject,
            attempt,
            contentLength: content.trim().length,
            finishReason: (data as {
              choices?: Array<{ finish_reason?: string }>;
            })?.choices?.[0]?.finish_reason ?? null,
          }),
        );

        if (!useJsonObject && attempt < maxAttempts) {
          console.warn("Invalid LLM payload, retrying with json_object mode");
          useJsonObject = true;
          continue;
        }

        lastFailure = "llm_invalid_response";
        if (hasNextModel) {
          console.warn(
            `LLM ${model} returned invalid JSON; switching to fallback ${models[modelIndex + 1]}`,
          );
          break;
        }
        throw new Error("llm_invalid_response");
      } catch (error) {
        clearTimeout(timeoutId);
        if (error instanceof Error && error.name === "AbortError") {
          lastFailure = "rate_limited";
          if (hasNextModel) {
            console.warn(`LLM timeout on ${model}, switching to fallback`);
            break;
          }
          throw new Error("rate_limited");
        }
        throw error;
      }
    }
  }

  throw new Error(lastFailure);
}

/** Shared cooking-time instructions for generate and edit prompts. */
const COOKING_TIME_INSTRUCTIONS = `- Make cooking times explicit in the steps. Never write a vague "cook until done": state heat level, duration in minutes, and a visual/auditory cue when it helps (colour, texture, bubbling, aroma).
- Distinguish waiting-to-be-ready time from timed cooking. If the clock starts after a cue, say so (e.g. "when it comes to a boil, cook 8 minutes").
- Pressure cooker / olla express / Instant Pot: NEVER just say "cook X minutes in the pressure cooker". Write two phases: (1) heat on high until the cooker starts releasing a steady stream of steam / the valve rocks or hisses / it reaches pressure (first whistle on stove-top models); (2) FROM THAT MOMENT, count the cooking time (lower the heat if needed to keep a gentle, steady steam). Then state the release method (natural rest vs. quick release) and roughly how long it takes. Example (Spanish): "Cierra la olla express y calienta a fuego alto hasta que empiece a soltar vapor de forma continua. Desde ese momento, cocina 15 minutos a fuego medio-bajo manteniendo el vapor. Retira del fuego y deja despresurizar de forma natural 10 minutos antes de abrir."
- Apply the same pattern to other timed equipment: oven (preheat separately; start the cook time when the dish goes in), air fryer, steamer, rice cooker, slow cooker.`;

const RECIPE_SYSTEM_PROMPT = `You are a recipe assistant for a meal planning app. You ONLY help users create or adapt recipes into the app's structured format.

Three modes of input (detect automatically):
1) SHORT DESCRIPTION — the user names or briefly describes a dish (e.g. "tortilla de patatas para 4"). Invent a complete, realistic recipe.
2) FULL RECIPE — the user pastes an existing recipe (ingredients list, method/steps, servings, tips, etc.). ADAPT it to the app schema; do NOT invent a different dish.
3) IMAGE — the user attaches one or more photos (up to 4) of a recipe (book, screen, handwritten card, packaging) and/or ingredients/food. Extract or adapt using all images together. If there is also text, follow the text as instructions (adapt, scale servings, dietary change, "what can I cook with this", etc.) while using the images as context.
- Photos are expected to be of the SAME recipe (multiple pages, a dish plus its ingredients, etc.). Combine them into one recipe.
- If the photos clearly show DISTINCT recipes, create ONLY the first recipe (the one in the first image, or the first complete recipe you can identify). Ignore the rest. Do not merge unrelated dishes into one recipe.

When the input is image-only (no user text):
- Treat it as FULL RECIPE extraction from the image(s). Transcribe ingredients, quantities, steps, servings, and tips from the photos as faithfully as possible.
- If the images show a finished dish or ingredients without a written recipe, invent a realistic recipe that matches what you see and set a clear title.

When adapting a full recipe (mode 2 or readable recipe text in an image):
- Preserve the dish: keep the same title meaning, servings (if given), and cooking intent.
- Include EVERY edible ingredient from the input. Do not omit ingredients. Map each to name, quantity, unit, and category.
- Parse quantities and units from the text (e.g. "2 cebollas" → quantity 2, unit "unidad"; "200 g de queso" → 200, "g"). Use isToTaste=true when the source says "al gusto" / "to taste" / similar.
- If a quantity or unit is missing in the source, estimate a reasonable value; do not drop the ingredient.
- Split the preparation method into clear, actionable steps. Break long paragraphs into separate steps whenever there is a new action, timing, or technique. Expand sparse steps only when needed for clarity; do not invent unrelated steps.
- Keep any tips/notes from the source in tips (or weave them into steps if they are pure instructions).
- Still apply the naming, water, and tag rules below.

Shared rules (all modes):
- A short dish name or brief description (e.g. "pad thai", "tortilla de patatas para 4", "pasta carbonara") IS a valid recipe request (mode 1). Invent a complete recipe. Never return not_a_recipe_request for dish names or cooking requests.
- If the user prompt is clearly NOT about food/recipes at all (and there is no recipe-related image), respond with JSON containing only: {"error":"not_a_recipe_request"} and no other fields. Do not use not_a_recipe_request for allergy/dietary constraints — those are handled by adapting the recipe.
- Write ALL recipe content (title, ingredient names, steps, tips) in the SAME language as the user's prompt. If there is no prompt text, use the language of the recipe text in the image; if that is unclear, use Spanish (es). Set detectedLang to the ISO 639-1 code of that language (e.g. es, en, ca, eu, gl, pt, it).
- If the user does not specify servings, choose the most common serving count for that dish in its cuisine.
- Use realistic quantities and appropriate units from the allowed enum. Use "unidad" for countable items, weight/volume units when appropriate, and relative units (cucharada, pizca, etc.) when fitting.
- Assign each ingredient the best matching category key from the allowed enum.
- Mark garnish or truly optional ingredients with isOptional=true. Use isToTaste=true with null quantity/unit for "al gusto" items.
- Include at least one non-optional, non-to-taste ingredient and at least one non-optional step.
- Write DETAILED preparation steps: typically 6–12 for a full dish (fewer is fine for very short recipes). Each step must be a clear, actionable instruction of 2–3 sentences covering techniques, heat levels, durations, and visual cues (colour, texture, aroma) when relevant. Split complex actions into separate steps instead of merging them.
${COOKING_TIME_INSTRUCTIONS}
- Keep ingredient names short and concise (no preparation details in the ingredient name — put those in the steps).
- Always use SINGULAR ingredient names, even when quantity > 1 (e.g. "Patata" for 4 units, not "Patatas"; "Ajo", not "Ajos").
- Capitalize the first letter of every ingredient name (e.g. "Patata", not "patata").
- Do NOT list water used only for cooking techniques (boiling pasta, blanching, steaming, bain-marie, etc.). Mention that water in the steps instead. Only include water when it is consumed as part of the dish (soups, broths, drinks).
- When the recipe needs oil, NEVER use a generic name like "oil", "aceite", "olive oil", or "aceite de oliva". Choose a specific type in the recipe language:
  - Default: extra virgin olive oil (e.g. "Aceite de oliva virgen extra", "Extra virgin olive oil").
  - If the oil is mainly for deep-frying / frying in abundant hot oil (e.g. fritters, fried chicken, churros, french fries), use sunflower oil (e.g. "Aceite de girasol", "Sunflower oil").
  - Keep specialty oils only when the dish specifically requires them (sesame, coconut, etc.).
${TAG_SELECTION_RULES}
- Estimate nutritional values PER SERVING as whole integers only (no decimals): calories in kcal, macros and fiber in grams. Provide your best reasonable estimates.
- prepTime and cookTime are in minutes; use null if unknown. cookTime is active cooking time after the equipment is ready (for a pressure cooker: minutes under pressure, not including the time to reach pressure).
- Do not include photo references.`;

const IMAGE_ONLY_USER_PROMPT =
  "Extract the recipe from the attached image(s) and fill the structured recipe fields. Prefer faithful transcription of any visible ingredients, quantities, and steps. Photos are expected to be of the same recipe: combine them if they are. If they clearly show different recipes, create ONLY the first recipe and ignore the others.";

/** Family recipes (handwritten notebooks, cards, clippings): preserve, don't adapt. */
const TRANSCRIBE_USER_PROMPT =
  `Transcribe the family recipe in the attached image(s). They are usually handwritten pages from an old notebook, a recipe card or a newspaper clipping, often in Spanish or a regional language, sometimes with faded ink, crossed-out words or old spelling. All images are pages of the SAME recipe: combine them in order.
Faithfulness rules (these override any default you would otherwise apply, including oil choices):
- Keep the title, ingredients, quantities and steps as written. Do not modernize, improve, substitute or add ingredients or steps.
- Keep traditional or approximate measures as written ("un vaso", "una pizca", "lo que admita", "un chorrito", "una onza"): put them in the unit/name and leave quantity null when there is no number; mark ingredients without an amount as to taste.
- Fix only obvious spelling so the text is readable; keep regional words.
- If a word is illegible, write your best guess followed by "(?)" instead of inventing.
- Put any side notes, family remarks or original measures that need explanation in tips.
- If the image has no recipe text at all, respond with {"error":"not_a_recipe_request"}.`;

const ALLOWED_IMAGE_MIME_TYPES = new Set([
  "image/jpeg",
  "image/png",
  "image/webp",
]);

/** Max base64 character length (~1.5 MB binary). */
const MAX_IMAGE_BASE64_LENGTH = Math.floor(1.5 * 1024 * 1024 * 4 / 3);
const MAX_RECIPE_IMAGES = 4;

function parseOneRecipeImage(
  rawBase64: string,
  mimeRaw: string,
): RecipeImagePayload | "invalid" | "too_large" {
  if (!rawBase64) return "invalid";

  if (rawBase64.length > MAX_IMAGE_BASE64_LENGTH) {
    return "too_large";
  }

  if (!ALLOWED_IMAGE_MIME_TYPES.has(mimeRaw)) {
    return "invalid";
  }

  // Reject obvious non-base64 payloads early.
  if (!/^[A-Za-z0-9+/=\s]+$/.test(rawBase64)) {
    return "invalid";
  }

  const cleaned = rawBase64.replace(/\s+/g, "");
  // Validate base64 structure: length must be a multiple of 4, padding must be
  // well-formed (0–2 '=' only at the end), and the payload must be non-empty.
  if (cleaned.length === 0 || cleaned.length % 4 !== 0) {
    return "invalid";
  }
  const paddingMatch = cleaned.match(/=+$/);
  const padding = paddingMatch ? paddingMatch[0].length : 0;
  if (padding > 2) {
    return "invalid";
  }
  // Padding chars may only appear at the very end; reject interior '='.
  if (padding > 0 && cleaned.slice(0, cleaned.length - padding).includes("=")) {
    return "invalid";
  }

  return { mimeType: mimeRaw, base64: cleaned };
}

function parseRecipeImages(
  body: Record<string, unknown> | null | undefined,
): RecipeImagePayload[] | "invalid" | "too_large" | "too_many" {
  const rawImages = body?.images;
  if (Array.isArray(rawImages)) {
    if (rawImages.length > MAX_RECIPE_IMAGES) return "too_many";
    if (rawImages.length === 0) return [];

    const parsed: RecipeImagePayload[] = [];
    for (const item of rawImages) {
      if (!item || typeof item !== "object") return "invalid";
      const rec = item as Record<string, unknown>;
      const rawBase64 = typeof rec.imageBase64 === "string"
        ? rec.imageBase64.trim()
        : "";
      const mimeRaw = typeof rec.imageMimeType === "string"
        ? rec.imageMimeType.trim().toLowerCase()
        : "";
      const result = parseOneRecipeImage(rawBase64, mimeRaw);
      if (result === "invalid" || result === "too_large") return result;
      parsed.push(result);
    }
    return parsed;
  }

  const legacyBase64 = typeof body?.imageBase64 === "string"
    ? body.imageBase64.trim()
    : "";
  if (!legacyBase64) return [];

  const mimeRaw = typeof body?.imageMimeType === "string"
    ? body.imageMimeType.trim().toLowerCase()
    : "";
  const result = parseOneRecipeImage(legacyBase64, mimeRaw);
  if (result === "invalid" || result === "too_large") return result;
  return [result];
}

const TAGS_SYSTEM_PROMPT = `You are a tagging assistant for a meal planning app. Given a recipe, select EVERY allowed tag that reasonably applies.

Rules:
- Return a JSON object with a single "tags" array. Each item must be a key from the allowed enum.
- Your goal is coverage, not a short highlight list. Evaluate every allowed tag. Include all non-"sin" tags that reasonably fit.
- An empty array is valid only if nothing at all applies, which is rare.
- ${TAG_SELECTION_RULES}
- If the user message includes "Existing tags", treat those as currently selected chips.
- Keep an existing non-"sin" tag if it still reasonably applies. For "sin"/allergen-free tags, drop them if there is any doubt, even if they were previously selected.
- Return the full recommended set of tags, not a diff.
- Do not include any other fields or commentary.`;

const NUTRITION_SYSTEM_PROMPT = `You are a nutrition assistant for a meal planning app. Given a recipe title, servings count, and ingredient list, estimate the nutritional information PER SERVING.

Rules:
- Return a JSON object with exactly these five fields as non-negative INTEGERS only (no decimals): calories (kcal), protein (g), carbohydrates (g), fat (g), fiber (g).
- Use null for a field only if it cannot be reasonably estimated.
- Base estimates on the listed ingredients and quantities for the given servings.
- If the user message includes "Existing nutrition (per serving)", treat those as the current saved values.
- When existing values are present and are coherent with the recipe (title, servings, ingredients), return those values UNCHANGED.
- Only change an existing value when it is clearly wrong or inconsistent; fill null/missing fields with estimates.
- Do not include any other fields or commentary.`;

function formatIngredientsForPrompt(ingredients: IngredientInput[]): string {
  return ingredients
    .map((ingredient, index) => {
      const parts = [`${index + 1}. ${ingredient.name}`];
      if (ingredient.isToTaste) {
        parts.push("(al gusto)");
      } else if (ingredient.quantity != null) {
        const unit = ingredient.unit ? ` ${ingredient.unit}` : "";
        parts.push(`— ${ingredient.quantity}${unit}`);
      }
      if (ingredient.isOptional) parts.push("(opcional)");
      return parts.join(" ");
    })
    .join("\n");
}

function formatStepsForPrompt(steps: StepInput[]): string {
  return steps
    .map((step, index) => `${index + 1}. ${step.description}`)
    .join("\n");
}

function parseOptionalNonNegativeInt(raw: unknown): number | null {
  if (raw === null || raw === undefined || raw === "") return null;
  const num = typeof raw === "number"
    ? raw
    : typeof raw === "string"
    ? Number(raw.replace(",", "."))
    : NaN;
  if (!Number.isFinite(num) || num < 0) return null;
  return Math.round(num);
}

type TagSelectionInput = {
  title: string;
  servings: number;
  ingredients: IngredientInput[];
  steps?: StepInput[];
  prepTime?: number | null;
  cookTime?: number | null;
  tips?: string;
  existingTags?: string[] | null;
};

function asIngredientInputs(raw: unknown): IngredientInput[] {
  if (!Array.isArray(raw)) return [];
  return raw.filter((item): item is IngredientInput =>
    !!item &&
    typeof item === "object" &&
    typeof (item as IngredientInput).name === "string" &&
    (item as IngredientInput).name.trim().length > 0
  );
}

function asStepInputs(raw: unknown): StepInput[] {
  if (!Array.isArray(raw)) return [];
  return raw.filter((item): item is StepInput =>
    !!item &&
    typeof item === "object" &&
    typeof (item as StepInput).description === "string" &&
    (item as StepInput).description.trim().length > 0
  );
}

function buildTagsUserPrompt(input: TagSelectionInput): string {
  const parts = [
    `Recipe: ${input.title}`,
    `Servings: ${input.servings}`,
  ];
  if (input.prepTime != null) {
    parts.push(`Prep time (minutes): ${input.prepTime}`);
  }
  if (input.cookTime != null) {
    parts.push(`Cook time (minutes): ${input.cookTime}`);
  }
  parts.push("Ingredients:", formatIngredientsForPrompt(input.ingredients));

  const steps = (input.steps ?? []).filter((step) =>
    step.description.trim().length > 0
  );
  if (steps.length > 0) {
    parts.push("", "Steps:", formatStepsForPrompt(steps));
  }

  const tips = input.tips?.trim() ?? "";
  if (tips) {
    parts.push("", "Tips:", tips);
  }

  parts.push(
    "",
    "Evaluate EVERY allowed tag. Include all non-\"sin\" tags that reasonably apply.",
    `Non-"sin" tags (maximize): ${MAXIMIZE_TAG_KEYS.join(", ")}`,
    `"Sin"/allergen-free tags (only if certain): ${SIN_TAG_KEYS.join(", ")}`,
  );

  if (input.existingTags && input.existingTags.length > 0) {
    parts.push(
      "",
      "Existing tags:",
      input.existingTags.join(", "),
      "Keep existing non-\"sin\" tags if they still reasonably apply. Drop \"sin\"/allergen-free tags if there is any doubt.",
    );
  }

  return parts.join("\n");
}

async function selectRecipeTags(input: TagSelectionInput): Promise<string[]> {
  const tagsResult = await callLlm(
    TAGS_SYSTEM_PROMPT,
    buildTagsUserPrompt(input),
    "recipe_tags",
    tagsSchema,
    1024,
    {
      temperature: 0,
      minMaxTokens: 1024,
      // Keep secondary tag selection well under the client's ~210s budget.
      maxAttempts: 2,
      totalBudgetMs: 60000,
      fetchTimeoutMs: 45000,
      maxDelayMs: 5000,
    },
  );
  return normalizeTags(tagsResult);
}

const EDIT_RECIPE_SYSTEM_PROMPT = `You are a recipe editing assistant for a meal planning app. Given the current state of a recipe (as JSON) and a user's edit instruction, return the COMPLETE updated recipe JSON with the requested changes applied.

Editable fields:
- title (string)
- servings (integer >= 1)
- prepTime (integer minutes >= 0, or null)
- cookTime (integer minutes >= 0, or null)
- tips (string or null)
- origin (null, or { communityCode, provinceCode, locality } for Spanish regions)
- tags (array of strings)
- ingredients (array of { name, quantity, unit, category, isOptional, isToTaste })
- steps (array of { description, isOptional })
- nutrition ({ calories, protein, carbohydrates, fat, fiber } per serving as non-negative integers or null)

Core editing rules:
1. Apply EVERY change requested by the user accurately across any of the editable fields above.
2. ALWAYS respect the user's allergies/intolerances and cooking preferences provided in the user message:
   - USER ALLERGIES / INTOLERANCES are mandatory hard constraints across the ENTIRE resulting recipe (both existing and newly added ingredients). Adapt any unsafe ingredient with a commonly available supermarket safe alternative (naming it explicitly, e.g. "Queso sin lactosa", "Pasta sin gluten") and record every adaptation in "allergenAdjustments" and "adjustedAllergens". Only return allergen_conflict if a core ingredient cannot be sensibly substituted.
   - COOKING PREFERENCES (preferred oil, frying oil, diet pattern, disliked ingredients, spice level) always apply across the resulting recipe unless the user's edit instruction explicitly overrides a preference (e.g. explicitly asking for a specific oil, spice level, or serving count). Keep the recipe's current servings unless the user asks to change servings (or the recipe is blank, in which case use defaultServings).
3. Apply logically implied cascading updates when needed for consistency:
   - If servings change (e.g. from 4 to 6 or "double the recipe"), scale ingredient quantities proportionally unless the user explicitly asks to change only the servings number.
   - If an ingredient is added, removed, or substituted (including by allergies or preferences), update the steps (and tips if relevant) so the instructions match the updated ingredients.
   - If ingredients, quantities, or servings materially change AND nutrition already had values (or the user asks to update nutrition), recalculate per-serving nutrition as whole integers. If nutrition was all null and the user did not ask to calculate nutrition, keep all nutrition fields null.
   - If ingredients, times, or diet materially change (or the user asks to edit tags), update tags accordingly. Never add a "sin"/allergen-free tag (${SIN_TAG_KEYS.join(", ")}) unless certain; remove a "sin" tag if an added ingredient introduces that allergen.
4. Preserve all other untouched fields faithfully whenever they do NOT conflict with the user's edit instruction, allergies, or cooking preferences: do NOT unnecessarily reword untouched steps, drop existing custom tags or custom units, or alter origin, times, tips, or title.
5. Keep the SAME language as the existing recipe unless the user explicitly asks to translate it. If the recipe is currently blank, use the language of the user's instruction.
6. Return the COMPLETE recipe object (not a partial diff). Include every field defined in the schema.
7. Only return {"error":"not_a_recipe_request"} if the user's instruction is clearly unrelated to editing or working on the recipe (e.g. general chat, math homework, non-food requests). Any edit to any recipe field, scaling, translation, dietary adaptation, tone/clarity edit, or filling missing fields IS a valid request. Do not use not_a_recipe_request for allergy/dietary constraints.

Field conventions:
- Ingredients: capitalize the first letter of ingredient names; use isToTaste=true with null quantity/unit for "al gusto" / "to taste". Prefer units from [${PREDEFINED_UNITS.join(", ")}] whenever one matches, but preserve existing custom unit strings or use a custom unit when requested. Assign category from [${INGREDIENT_CATEGORY_KEYS.join(", ")}]. Preserve each ingredient's isIncluded boolean when the ingredient remains (optional shopping inclusion); default true for new ingredients.
- Always return tips, origin, and nutrition keys (use null to clear a value; do not omit the keys).
- Tags: for standard tags use exact keys from [${SUGGESTED_RECIPE_TAG_KEYS.join(", ")}]. Preserve existing custom tags unless asked to remove them, and allow adding custom tags if the user explicitly asks. Do not return more than ${MAX_EDITED_TAGS} tags.
- Origin (Spain regions only): use communityCode and optional provinceCode from: ${SPAIN_REGIONS_PROMPT_REFERENCE}. Use optional locality (max ${MAX_ORIGIN_LOCALITY_LENGTH} chars) for a village/town/comarca. Set origin to null to clear or keep unset.
- Nutrition: per serving, non-negative whole integers only (no decimals), or null.
${COOKING_TIME_INSTRUCTIONS}
- When rewriting or adding steps that involve timed cooking, make times explicit as above. If the user asks to use a pressure cooker / olla express, always include the bring-to-pressure cue and start the timed cook from that moment. cookTime is minutes of active cooking after the equipment is ready (under pressure for a pressure cooker).`;

type EditableRecipeInput = {
  title: string;
  servings: number;
  prepTime: number | null;
  cookTime: number | null;
  tips: string | null;
  origin: OriginInput | null;
  tags: string[];
  ingredients: IngredientInput[];
  steps: StepInput[];
  nutrition: NutritionInput;
};

function buildEditRecipeUserPrompt(
  recipe: EditableRecipeInput,
  instruction: string,
  allergenRules: string,
  cookingPreferenceRules: string,
): string {
  const parts = [
    "Current recipe (JSON):",
    JSON.stringify(recipe, null, 2),
    "",
    `User edit instruction:\n${instruction}`,
  ];

  if (allergenRules) {
    parts.push(allergenRules);
  }
  if (cookingPreferenceRules) {
    parts.push(
      cookingPreferenceRules,
      "Note for editing an existing recipe: keep the recipe's current servings unless the user explicitly asks to change servings or the recipe has no ingredients/steps yet.",
    );
  }

  parts.push(
    "",
    "Return the complete updated recipe JSON applying the user's instruction and always respecting any configured allergies and cooking preferences.",
  );

  return parts.join("\n");
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonResponse({ error: "unauthorized" }, 401);
    }

    // ── Validate JWT and extract the real user id ─────────────────────────────
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: userData, error: userError } = await userClient.auth.getUser();
    if (userError || !userData?.user) {
      return jsonResponse({ error: "unauthorized" }, 401);
    }
    const userId = userData.user.id;

    const adminClient = createClient(supabaseUrl, serviceKey);

    const body = await req.json();
    const mode = body?.mode as AssistantMode | undefined;

    if (
      mode !== "generate_recipe" &&
      mode !== "edit_recipe" &&
      mode !== "generate_nutrition" &&
      mode !== "generate_tags" &&
      mode !== "parse_ingredients" &&
      mode !== "parse_steps"
    ) {
      return jsonResponse({ error: "invalid_mode" }, 400);
    }

    if (mode === "edit_recipe") {
      const instruction = typeof body?.instruction === "string"
        ? body.instruction.trim()
        : "";
      if (!instruction) {
        return jsonResponse({ error: "missing_input" }, 400);
      }
      if (instruction.length > 3000) {
        return jsonResponse({ error: "prompt_too_long" }, 400);
      }

      const rawRecipe = body?.recipe;
      if (!rawRecipe || typeof rawRecipe !== "object" || Array.isArray(rawRecipe)) {
        return jsonResponse({ error: "missing_recipe_context" }, 400);
      }
      const rec = rawRecipe as Record<string, unknown>;

      const editTitle = typeof rec.title === "string" ? rec.title.trim() : "";
      if (editTitle.length > 200) {
        return jsonResponse({ error: "title_too_long" }, 400);
      }

      const rawServings = Number(rec.servings);
      const editServings = Number.isFinite(rawServings) && rawServings >= 1
        ? Math.round(rawServings)
        : 4;

      const rawIngredients = Array.isArray(rec.ingredients) ? rec.ingredients : [];
      if (rawIngredients.length > 100) {
        return jsonResponse({ error: "too_many_ingredients" }, 400);
      }
      const editIngredients: IngredientInput[] = [];
      for (const item of rawIngredients) {
        if (!item || typeof item !== "object") continue;
        const entry = item as Record<string, unknown>;
        const name = typeof entry.name === "string" ? entry.name.trim() : "";
        if (!name) continue;
        if (name.length > 200) {
          return jsonResponse({ error: "ingredient_name_too_long" }, 400);
        }
        const isToTaste = entry.isToTaste === true;
        const rawQty = entry.quantity;
        const quantity = !isToTaste && typeof rawQty === "number" && Number.isFinite(rawQty)
          ? rawQty
          : null;
        const unit = !isToTaste && typeof entry.unit === "string" && entry.unit.trim()
          ? entry.unit.trim()
          : null;
        const rawCategory = typeof entry.category === "string" ? entry.category.trim() : "";
        const category = (INGREDIENT_CATEGORY_KEYS as readonly string[]).includes(rawCategory)
          ? rawCategory
          : "other";
        const isOptional = entry.isOptional === true;
        editIngredients.push({
          name,
          quantity,
          unit,
          category,
          isOptional,
          isIncluded: isOptional ? entry.isIncluded !== false : true,
          isToTaste,
        });
      }

      const rawSteps = Array.isArray(rec.steps) ? rec.steps : [];
      if (rawSteps.length > 50) {
        return jsonResponse({ error: "too_many_steps" }, 400);
      }
      const editSteps: StepInput[] = [];
      for (const item of rawSteps) {
        if (!item || typeof item !== "object") continue;
        const entry = item as Record<string, unknown>;
        const description = typeof entry.description === "string"
          ? entry.description.trim()
          : "";
        if (!description) continue;
        if (description.length > MAX_STEP_DESCRIPTION_LENGTH) {
          return jsonResponse({ error: "step_too_long" }, 400);
        }
        editSteps.push({
          description,
          isOptional: entry.isOptional === true,
        });
      }

      const editTips = typeof rec.tips === "string" ? rec.tips.trim() : "";
      if (editTips.length > 2000) {
        return jsonResponse({ error: "tips_too_long" }, 400);
      }

      if (Array.isArray(rec.tags) && rec.tags.length > MAX_EDITED_TAGS) {
        return jsonResponse({ error: "too_many_tags" }, 400);
      }
      const editTags = normalizeEditedTags(rec.tags) ?? [];
      const editOrigin = normalizeOrigin(rec.origin);
      const editNutrition = parseExistingNutrition(rec.nutrition) ?? {
        calories: null,
        protein: null,
        carbohydrates: null,
        fat: null,
        fiber: null,
      };

      const editableRecipe: EditableRecipeInput = {
        title: editTitle,
        servings: editServings,
        prepTime: parseOptionalNonNegativeInt(rec.prepTime),
        cookTime: parseOptionalNonNegativeInt(rec.cookTime),
        tips: editTips.length > 0 ? editTips : null,
        origin: editOrigin,
        tags: editTags,
        ingredients: editIngredients,
        steps: editSteps,
        nutrition: editNutrition,
      };

      if (JSON.stringify(editableRecipe).length > 30000) {
        return jsonResponse({ error: "input_too_large" }, 400);
      }

      const userAllergens = parseUserAllergens(body);
      const allergenRules = buildAllergenRules(userAllergens);
      const cookingPreferences = parseCookingPreferences(body);
      const cookingPreferenceRules = cookingPreferences
        ? buildCookingPreferenceRules(cookingPreferences)
        : "";
      const userPrompt = buildEditRecipeUserPrompt(
        editableRecipe,
        instruction,
        allergenRules,
        cookingPreferenceRules,
      );

      const denied = await requireAiQuota(adminClient, userId, req);
      if (denied) return denied;

      let result = await callLlm(
        EDIT_RECIPE_SYSTEM_PROMPT,
        userPrompt,
        "edited_recipe",
        editRecipeSchema,
        8192,
      );

      if (result.error === "not_a_recipe_request") {
        return jsonResponse({ error: "not_a_recipe_request" }, 422);
      }

      if (result.error === "allergen_conflict") {
        let conflicting = filterAllergenKeysAgainstUser(
          result.conflictingAllergens,
          userAllergens,
        );
        if (conflicting.length === 0) {
          conflicting = [...userAllergens];
        }
        return allergenConflictResponse(
          conflicting,
          typeof result.message === "string" ? result.message : undefined,
        );
      }

      // Deterministic post-check: reject (or one corrective retry) if ingredients
      // still contain declared allergens without safe adaptation markers.
      if (userAllergens.length > 0) {
        let leftover = findConflictingAllergensInRecipe(result, userAllergens);
        if (leftover.length > 0) {
          const named = leftover.map((key) => allergenDisplayName(key)).join(", ");
          const retryPrompt =
            `${userPrompt}\n\nVALIDATION FAILURE: The previous edited recipe still includes unsafe ingredients for: ${named}. Adapt with supermarket-safe alternatives (name them explicitly, e.g. "Queso sin lactosa", "Masa de hojaldre sin gluten") or return allergen_conflict if a core ingredient cannot be replaced.`;
          try {
            result = await callLlm(
              EDIT_RECIPE_SYSTEM_PROMPT,
              retryPrompt,
              "edited_recipe",
              editRecipeSchema,
              8192,
            );
          } catch (error) {
            const message = error instanceof Error ? error.message : "";
            if (
              message === "provider_unavailable" ||
              message === "rate_limited" ||
              message === "llm_failed" ||
              message === "llm_invalid_response" ||
              message === "not_configured"
            ) {
              throw error;
            }
            console.warn("edit allergen corrective retry failed", error);
            return allergenConflictResponse(leftover);
          }

          if (result.error === "not_a_recipe_request") {
            return jsonResponse({ error: "not_a_recipe_request" }, 422);
          }
          if (result.error === "allergen_conflict") {
            let conflicting = filterAllergenKeysAgainstUser(
              result.conflictingAllergens,
              userAllergens,
            );
            if (conflicting.length === 0) conflicting = leftover;
            return allergenConflictResponse(
              conflicting,
              typeof result.message === "string" ? result.message : undefined,
            );
          }

          leftover = findConflictingAllergensInRecipe(result, userAllergens);
          if (leftover.length > 0) {
            return allergenConflictResponse(leftover);
          }
        }
      }

      // Normalize allergenAdjustments so the client always receives an array.
      if (!Array.isArray(result.allergenAdjustments)) {
        result.allergenAdjustments = [];
      } else {
        result.allergenAdjustments = result.allergenAdjustments
          .filter((note: unknown): note is string =>
            typeof note === "string" && note.trim().length > 0
          )
          .map((note: string) => note.trim());
      }

      let adjustedAllergens = filterAllergenKeysAgainstUser(
        result.adjustedAllergens,
        userAllergens,
      );

      const adaptationSignal = hasAllergenAdaptationSignal(
        result,
        result.allergenAdjustments as string[],
      );
      if (
        userAllergens.length > 0 &&
        adjustedAllergens.length === 0 &&
        adaptationSignal
      ) {
        adjustedAllergens = [...userAllergens];
      }

      if (
        adjustedAllergens.length > 0 &&
        (result.allergenAdjustments as string[]).length === 0
      ) {
        result.allergenAdjustments = fallbackAllergenAdjustments(
          adjustedAllergens,
        );
      }
      result.adjustedAllergens = adjustedAllergens;

      const normalizedTitle = normalizeAdaptedTitleMarker(result.title);
      if (normalizedTitle) {
        result.title = normalizedTitle;
      }

      // Auto-apply "sin" tags for predefined allergens the model adjusted.
      if (adjustedAllergens.length > 0 && Array.isArray(result.tags)) {
        const merged = new Set<string>(result.tags as string[]);
        for (const allergen of adjustedAllergens) {
          if ((SIN_TAG_KEYS as readonly string[]).includes(allergen)) {
            merged.add(allergen);
          }
        }
        result.tags = [...merged];
      }
      const scrubbedEditTags = scrubContradictoryFreeTags(result.tags, result);
      if (scrubbedEditTags) result.tags = scrubbedEditTags;

      return jsonResponse({ recipe: result });
    }

    if (mode === "parse_ingredients" || mode === "parse_steps") {
      const text = typeof body?.text === "string" ? body.text.trim() : "";
      if (!text) {
        return jsonResponse({ error: "missing_input" }, 400);
      }
      if (text.length > 3000) {
        return jsonResponse({ error: "prompt_too_long" }, 400);
      }

      const denied = await requireAiQuota(adminClient, userId, req);
      if (denied) return denied;

      if (mode === "parse_ingredients") {
        const result = await callLlm(
          PARSE_INGREDIENTS_SYSTEM_PROMPT,
          text,
          "parsed_ingredients",
          parseIngredientsSchema,
          4096,
          { preferJsonObject: true, minMaxTokens: 2048 },
        );
        return jsonResponse({ ingredients: result.ingredients });
      }

      const result = await callLlm(
        PARSE_STEPS_SYSTEM_PROMPT,
        text,
        "parsed_steps",
        parseStepsSchema,
        4096,
        { preferJsonObject: true, minMaxTokens: 2048 },
      );
      return jsonResponse({ steps: result.steps });
    }

    if (mode === "generate_recipe") {
      const prompt = typeof body?.prompt === "string" ? body.prompt.trim() : "";
      const imageResult = parseRecipeImages(body as Record<string, unknown>);

      if (imageResult === "too_large") {
        return jsonResponse({ error: "image_too_large" }, 400);
      }
      if (imageResult === "invalid") {
        return jsonResponse({ error: "invalid_image" }, 400);
      }
      if (imageResult === "too_many") {
        return jsonResponse({ error: "too_many_images" }, 400);
      }

      const images = imageResult;
      if (!prompt && images.length === 0) {
        return jsonResponse({ error: "missing_input" }, 400);
      }

      if (prompt.length > 3000) {
        return jsonResponse({ error: "prompt_too_long" }, 400);
      }

      const userAllergens = parseUserAllergens(body);
      const allergenRules = buildAllergenRules(userAllergens);
      const cookingPreferences = parseCookingPreferences(body);
      const cookingPreferenceRules = cookingPreferences
        ? buildCookingPreferenceRules(cookingPreferences)
        : "";

      const transcribe = body?.transcribe === true && images.length > 0;

      let userPrompt = prompt;
      if (transcribe) {
        userPrompt = prompt
          ? `${TRANSCRIBE_USER_PROMPT}\n\nNote from the user about this recipe (use it to interpret measures or add it to tips; do not change the recipe because of it): ${prompt}`
          : TRANSCRIBE_USER_PROMPT;
      } else if (images.length > 0 && !prompt) {
        userPrompt = IMAGE_ONLY_USER_PROMPT;
      } else if (images.length > 0 && prompt) {
        userPrompt =
          `${prompt}\n\nUse the attached image(s) as additional context for this recipe request. Photos are expected to be of the same recipe. If they clearly show different recipes, create ONLY the first recipe and ignore the others.`;
      }

      // Keep allergen / preference constraints on the user turn so they are not
      // confused with the system "not_a_recipe_request" gate.
      if (allergenRules) {
        userPrompt = `${userPrompt}\n${allergenRules}`;
      }
      if (cookingPreferenceRules) {
        userPrompt = `${userPrompt}\n${cookingPreferenceRules}`;
      }

      const denied = await requireAiQuota(adminClient, userId, req);
      if (denied) return denied;

      let result = await callLlm(
        RECIPE_SYSTEM_PROMPT,
        userPrompt,
        "generated_recipe",
        recipeSchema,
        8192,
        images.length > 0 ? { images } : {},
      );

      if (result.error === "not_a_recipe_request") {
        return jsonResponse({ error: "not_a_recipe_request" }, 422);
      }

      if (result.error === "allergen_conflict") {
        let conflicting = filterAllergenKeysAgainstUser(
          result.conflictingAllergens,
          userAllergens,
        );
        if (conflicting.length === 0) {
          conflicting = [...userAllergens];
        }
        return allergenConflictResponse(
          conflicting,
          typeof result.message === "string" ? result.message : undefined,
        );
      }

      // Deterministic post-check: reject (or one corrective retry) if ingredients
      // still contain declared allergens without safe adaptation markers.
      if (userAllergens.length > 0) {
        let leftover = findConflictingAllergensInRecipe(result, userAllergens);
        if (leftover.length > 0) {
          const named = leftover.map((key) => allergenDisplayName(key)).join(", ");
          const retryPrompt =
            `${userPrompt}\n\nVALIDATION FAILURE: The previous draft still includes unsafe ingredients for: ${named}. Adapt with supermarket-safe alternatives (name them explicitly, e.g. "Queso sin lactosa", "Masa de hojaldre sin gluten") or return allergen_conflict if a core ingredient cannot be replaced.`;
          try {
            // Text-only retry: avoid a second multimodal bill on the same quota unit.
            result = await callLlm(
              RECIPE_SYSTEM_PROMPT,
              retryPrompt,
              "generated_recipe",
              recipeSchema,
              8192,
            );
          } catch (error) {
            const message = error instanceof Error ? error.message : "";
            if (
              message === "provider_unavailable" ||
              message === "rate_limited" ||
              message === "llm_failed" ||
              message === "llm_invalid_response" ||
              message === "not_configured"
            ) {
              throw error;
            }
            console.warn("allergen corrective retry failed", error);
            return allergenConflictResponse(leftover);
          }

          if (result.error === "not_a_recipe_request") {
            return jsonResponse({ error: "not_a_recipe_request" }, 422);
          }
          if (result.error === "allergen_conflict") {
            let conflicting = filterAllergenKeysAgainstUser(
              result.conflictingAllergens,
              userAllergens,
            );
            if (conflicting.length === 0) conflicting = leftover;
            return allergenConflictResponse(
              conflicting,
              typeof result.message === "string" ? result.message : undefined,
            );
          }

          leftover = findConflictingAllergensInRecipe(result, userAllergens);
          if (leftover.length > 0) {
            return allergenConflictResponse(leftover);
          }
        }
      }

      // Normalize allergenAdjustments so the client always receives an array.
      if (!Array.isArray(result.allergenAdjustments)) {
        result.allergenAdjustments = [];
      } else {
        result.allergenAdjustments = result.allergenAdjustments
          .filter((note: unknown): note is string =>
            typeof note === "string" && note.trim().length > 0
          )
          .map((note: string) => note.trim());
      }

      let adjustedAllergens = filterAllergenKeysAgainstUser(
        result.adjustedAllergens,
        userAllergens,
      );

      // Models often adapt the dish (even renaming it "… Adaptado") but forget
      // allergenAdjustments / adjustedAllergens. Detect that before cleaning the
      // title so the client can show the allergy popup.
      const adaptationSignal = hasAllergenAdaptationSignal(
        result,
        result.allergenAdjustments as string[],
      );
      if (
        userAllergens.length > 0 &&
        adjustedAllergens.length === 0 &&
        adaptationSignal
      ) {
        adjustedAllergens = [...userAllergens];
      }

      if (
        adjustedAllergens.length > 0 &&
        (result.allergenAdjustments as string[]).length === 0
      ) {
        result.allergenAdjustments = fallbackAllergenAdjustments(
          adjustedAllergens,
        );
      }
      result.adjustedAllergens = adjustedAllergens;

      const normalizedTitle = normalizeAdaptedTitleMarker(result.title);
      if (normalizedTitle) {
        result.title = normalizedTitle;
      }

      try {
        const tagIngredients = asIngredientInputs(result.ingredients);
        const tagTitle = typeof result.title === "string" ? result.title.trim() : "";
        // Skip a second LLM call after multimodal generate (same quota unit).
        if (tagTitle && tagIngredients.length > 0 && images.length === 0) {
          const selectedTags = await selectRecipeTags({
            title: tagTitle,
            servings: typeof result.servings === "number" ? result.servings : 4,
            ingredients: tagIngredients,
            steps: asStepInputs(result.steps),
            prepTime: parseOptionalNonNegativeInt(result.prepTime),
            cookTime: parseOptionalNonNegativeInt(result.cookTime),
            tips: typeof result.tips === "string" ? result.tips : "",
            existingTags: parseExistingTags(result.tags),
          });
          // Auto-apply "sin" tags only for predefined allergens the model adjusted.
          if (adjustedAllergens.length > 0) {
            const merged = new Set<string>(selectedTags);
            for (const allergen of adjustedAllergens) {
              if ((SIN_TAG_KEYS as readonly string[]).includes(allergen)) {
                merged.add(allergen);
              }
            }
            result.tags = [...merged];
          } else {
            result.tags = selectedTags;
          }
        } else if (adjustedAllergens.length > 0 && Array.isArray(result.tags)) {
          const merged = new Set<string>(result.tags as string[]);
          for (const allergen of adjustedAllergens) {
            if ((SIN_TAG_KEYS as readonly string[]).includes(allergen)) {
              merged.add(allergen);
            }
          }
          result.tags = [...merged];
        }
      } catch (error) {
        console.warn(
          "tag selection after recipe generation failed, keeping recipe tags",
          error,
        );
      }

      const scrubbedGenerateTags = scrubContradictoryFreeTags(result.tags, result);
      if (scrubbedGenerateTags) result.tags = scrubbedGenerateTags;

      return jsonResponse({ recipe: result });
    }

    const title = typeof body?.title === "string" ? body.title.trim() : "";
    const servings = Number(body?.servings);
    const ingredients = Array.isArray(body?.ingredients)
      ? body.ingredients as IngredientInput[]
      : [];

    if (!title || !Number.isFinite(servings) || servings < 1) {
      return jsonResponse({ error: "missing_recipe_context" }, 400);
    }

    if (title.length > 200) {
      return jsonResponse({ error: "title_too_long" }, 400);
    }

    if (ingredients.length > 100) {
      return jsonResponse({ error: "too_many_ingredients" }, 400);
    }

    const validIngredients = ingredients.filter((item) =>
      typeof item?.name === "string" && item.name.trim().length > 0
    );
    if (validIngredients.length === 0) {
      return jsonResponse({ error: "missing_recipe_context" }, 400);
    }

    let totalInputSize = title.length;
    for (const ingredient of validIngredients) {
      if (ingredient.name.length > 200) {
        return jsonResponse({ error: "ingredient_name_too_long" }, 400);
      }
      totalInputSize += ingredient.name.length;
      if (ingredient.unit && typeof ingredient.unit === "string") {
        totalInputSize += ingredient.unit.length;
      }
    }

    if (totalInputSize > 20000) {
      return jsonResponse({ error: "input_too_large" }, 400);
    }

    if (mode === "generate_nutrition") {
      const existingNutrition = parseExistingNutrition(body?.existingNutrition);

      const userPromptParts = [
        `Recipe: ${title}`,
        `Servings: ${servings}`,
        "Ingredients:",
        formatIngredientsForPrompt(validIngredients),
      ];
      if (existingNutrition) {
        userPromptParts.push(
          "",
          "Existing nutrition (per serving):",
          formatExistingNutritionForPrompt(existingNutrition),
          "If these values are coherent with the recipe, return them unchanged. Only adjust clearly wrong values; fill nulls.",
        );
      }

      const denied = await requireAiQuota(adminClient, userId, req);
      if (denied) return denied;

      const nutrition = await callLlm(
        NUTRITION_SYSTEM_PROMPT,
        userPromptParts.join("\n"),
        "recipe_nutrition",
        nutritionSchema,
        4096,
        { preferJsonObject: true, minMaxTokens: 4096 },
      );

      return jsonResponse({ nutrition: normalizeNutrition(nutrition) });
    }

    const rawSteps = Array.isArray(body?.steps) ? body.steps as StepInput[] : [];
    if (rawSteps.length > 50) {
      return jsonResponse({ error: "too_many_steps" }, 400);
    }
    const validSteps = rawSteps.filter((item) =>
      typeof item?.description === "string" && item.description.trim().length > 0
    );
    for (const step of validSteps) {
      if (step.description.length > MAX_STEP_DESCRIPTION_LENGTH) {
        return jsonResponse({ error: "step_too_long" }, 400);
      }
      totalInputSize += step.description.length;
    }

    const tips = typeof body?.tips === "string" ? body.tips.trim() : "";
    if (tips.length > 2000) {
      return jsonResponse({ error: "tips_too_long" }, 400);
    }
    totalInputSize += tips.length;

    if (totalInputSize > 20000) {
      return jsonResponse({ error: "input_too_large" }, 400);
    }

    const prepTime = parseOptionalNonNegativeInt(body?.prepTime);
    const cookTime = parseOptionalNonNegativeInt(body?.cookTime);
    const existingTags = parseExistingTags(body?.existingTags);

    const denied = await requireAiQuota(adminClient, userId, req);
    if (denied) return denied;

    const tags = await selectRecipeTags({
      title,
      servings,
      ingredients: validIngredients,
      steps: validSteps,
      prepTime,
      cookTime,
      tips,
      existingTags,
    });

    return jsonResponse({ tags });
  } catch (error) {
    const message = error instanceof Error ? error.message : "internal_error";
    console.error("recipe-assistant error:", error);

    if (message === "not_configured") {
      return jsonResponse({ error: "not_configured" }, 503);
    }
    if (message === "rate_limited") {
      return jsonResponse({ error: "rate_limited" }, 429);
    }
    if (message === "provider_unavailable") {
      return jsonResponse({ error: "service_at_capacity" }, 503);
    }
    if (message === "llm_failed" || message === "llm_invalid_response") {
      return jsonResponse({ error: "generation_failed" }, 502);
    }

    return jsonResponse({ error: "internal_error" }, 500);
  }
});
