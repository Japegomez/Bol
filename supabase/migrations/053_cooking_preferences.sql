-- 053: Cooking preferences for assistant personalization + first-run quiz flag.
--
-- Private to the owning user (column grants + SECURITY DEFINER RPC), same
-- pattern as profiles.allergens (049).

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS preferred_oil text NOT NULL DEFAULT 'evoo',
  ADD COLUMN IF NOT EXISTS frying_oil text NOT NULL DEFAULT 'same_as_default',
  ADD COLUMN IF NOT EXISTS diet_pattern text NOT NULL DEFAULT 'omnivore',
  ADD COLUMN IF NOT EXISTS disliked_ingredients text[] NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS spice_level text NOT NULL DEFAULT 'mild',
  ADD COLUMN IF NOT EXISTS default_servings integer NOT NULL DEFAULT 4,
  ADD COLUMN IF NOT EXISTS preferences_onboarding_completed_at timestamptz;

CREATE OR REPLACE FUNCTION public.oil_preference_is_valid(value text)
RETURNS boolean
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT
    value IS NOT NULL
    AND (
      value = ANY (
        ARRAY[
          'evoo',
          'olive',
          'sunflower',
          'coconut',
          'seed',
          'same_as_default'
        ]::text[]
      )
      OR value ~ '^other:[a-z0-9][a-z0-9 _-]{0,39}$'
    );
$$;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_preferred_oil_valid;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_preferred_oil_valid
  CHECK (
    preferred_oil <> 'same_as_default'
    AND public.oil_preference_is_valid(preferred_oil)
  ) NOT VALID;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_frying_oil_valid;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_frying_oil_valid
  CHECK (public.oil_preference_is_valid(frying_oil)) NOT VALID;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_diet_pattern_valid;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_diet_pattern_valid
  CHECK (
    diet_pattern = ANY (
      ARRAY['omnivore', 'vegetarian', 'vegan', 'pescatarian']::text[]
    )
  ) NOT VALID;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_spice_level_valid;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_spice_level_valid
  CHECK (
    spice_level = ANY (ARRAY['none', 'mild', 'medium', 'hot']::text[])
  ) NOT VALID;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_default_servings_valid;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_default_servings_valid
  CHECK (default_servings BETWEEN 1 AND 12) NOT VALID;

CREATE OR REPLACE FUNCTION public.disliked_ingredients_are_valid(value text[])
RETURNS boolean
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT
    value IS NOT NULL
    AND coalesce(cardinality(value), 0) <= 20
    AND (
      SELECT coalesce(
        bool_and(
          ingredient IS NOT NULL
          AND length(ingredient) BETWEEN 1 AND 40
          AND ingredient = lower(ingredient)
        ),
        true
      )
      FROM unnest(value) AS ingredient
    );
$$;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_disliked_ingredients_valid;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_disliked_ingredients_valid
  CHECK (public.disliked_ingredients_are_valid(disliked_ingredients)) NOT VALID;

ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_preferred_oil_valid;
ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_frying_oil_valid;
ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_diet_pattern_valid;
ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_spice_level_valid;
ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_default_servings_valid;
ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_disliked_ingredients_valid;

-- Existing accounts skip the first-run preferences quiz.
UPDATE public.profiles
SET preferences_onboarding_completed_at = COALESCE(
  preferences_onboarding_completed_at,
  created_at,
  now()
)
WHERE preferences_onboarding_completed_at IS NULL;

GRANT UPDATE (
  preferred_oil,
  frying_oil,
  diet_pattern,
  disliked_ingredients,
  spice_level,
  default_servings,
  preferences_onboarding_completed_at
) ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.get_own_cooking_preferences()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT jsonb_build_object(
    'preferredOil', preferred_oil,
    'fryingOil', frying_oil,
    'dietPattern', diet_pattern,
    'dislikedIngredients', to_jsonb(disliked_ingredients),
    'spiceLevel', spice_level,
    'defaultServings', default_servings,
    'preferencesOnboardingCompletedAt', preferences_onboarding_completed_at
  )
  FROM public.profiles
  WHERE id = auth.uid();
$$;

REVOKE ALL ON FUNCTION public.get_own_cooking_preferences() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_own_cooking_preferences() TO authenticated;

REVOKE ALL ON FUNCTION public.oil_preference_is_valid(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.oil_preference_is_valid(text) TO authenticated;

REVOKE ALL ON FUNCTION public.disliked_ingredients_are_valid(text[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.disliked_ingredients_are_valid(text[]) TO authenticated;
