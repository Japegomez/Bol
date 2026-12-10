-- 054_recipe_origin: where a recipe comes from (Spanish community / province)
--
-- Codes are the suffix of ISO 3166-2:ES (community 'AN', province 'SE').
-- Keep in sync with meal_planner/lib/features/regions/domain/spain_regions.dart.

ALTER TABLE public.recipes
  ADD COLUMN IF NOT EXISTS origin_community text,
  ADD COLUMN IF NOT EXISTS origin_province text;

ALTER TABLE public.recipes
  DROP CONSTRAINT IF EXISTS recipes_origin_community_check,
  DROP CONSTRAINT IF EXISTS recipes_origin_province_check;

ALTER TABLE public.recipes
  ADD CONSTRAINT recipes_origin_community_check CHECK (
    origin_community IS NULL
    OR origin_community IN (
      'AN', 'AR', 'AS', 'IB', 'CN', 'CB', 'CL', 'CM', 'CT', 'CE',
      'EX', 'GA', 'RI', 'MD', 'ML', 'MC', 'NC', 'PV', 'VC'
    )
  ),
  ADD CONSTRAINT recipes_origin_province_check CHECK (
    origin_province IS NULL
    OR (origin_community, origin_province) IN (
      ('AN', 'AL'), ('AN', 'CA'), ('AN', 'CO'), ('AN', 'GR'),
      ('AN', 'H'), ('AN', 'J'), ('AN', 'MA'), ('AN', 'SE'),
      ('AR', 'HU'), ('AR', 'TE'), ('AR', 'Z'),
      ('AS', 'O'),
      ('IB', 'PM'),
      ('CN', 'GC'), ('CN', 'TF'),
      ('CB', 'S'),
      ('CL', 'AV'), ('CL', 'BU'), ('CL', 'LE'), ('CL', 'P'), ('CL', 'SA'),
      ('CL', 'SG'), ('CL', 'SO'), ('CL', 'VA'), ('CL', 'ZA'),
      ('CM', 'AB'), ('CM', 'CR'), ('CM', 'CU'), ('CM', 'GU'), ('CM', 'TO'),
      ('CT', 'B'), ('CT', 'GI'), ('CT', 'L'), ('CT', 'T'),
      ('CE', 'CE'),
      ('EX', 'BA'), ('EX', 'CC'),
      ('GA', 'C'), ('GA', 'LU'), ('GA', 'OR'), ('GA', 'PO'),
      ('RI', 'LO'),
      ('MD', 'M'),
      ('ML', 'ML'),
      ('MC', 'MU'),
      ('NC', 'NA'),
      ('PV', 'VI'), ('PV', 'SS'), ('PV', 'BI'),
      ('VC', 'A'), ('VC', 'CS'), ('VC', 'V')
    )
  );

CREATE INDEX IF NOT EXISTS recipes_public_origin_idx
  ON public.recipes (origin_community, origin_province)
  WHERE is_public = true AND origin_community IS NOT NULL;

-- ── list_public_recipes: optional community filter + origin columns ─────────

DROP FUNCTION IF EXISTS public.list_public_recipes(text, text[], text, int, int);

CREATE FUNCTION public.list_public_recipes(
  p_search    text DEFAULT NULL,
  p_tags      text[] DEFAULT NULL,
  p_sort      text DEFAULT 'recent',
  p_limit     int DEFAULT 20,
  p_offset    int DEFAULT 0,
  p_community text DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  user_id uuid,
  title text,
  photo_url text,
  servings int,
  tags text[],
  created_at timestamptz,
  author_name text,
  avg_score numeric,
  rating_count bigint,
  origin_community text,
  origin_province text
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  SELECT
    r.id,
    r.user_id,
    r.title,
    r.photo_url,
    r.servings,
    r.tags,
    r.created_at,
    p.username AS author_name,
    COALESCE(stats.avg_score, 0) AS avg_score,
    COALESCE(stats.rating_count, 0)::bigint AS rating_count,
    r.origin_community,
    r.origin_province
  FROM public.recipes r
  JOIN public.profiles p ON p.id = r.user_id
  LEFT JOIN LATERAL (
    SELECT
      AVG(rr.score)::numeric AS avg_score,
      COUNT(rr.id) AS rating_count
    FROM public.recipe_ratings rr
    WHERE rr.recipe_id = r.id
  ) stats ON true
  WHERE r.is_public = true
    AND (p_search IS NULL OR btrim(p_search) = '' OR r.title ILIKE '%' || p_search || '%')
    AND (
      p_tags IS NULL
      OR cardinality(p_tags) = 0
      OR r.tags @> p_tags
    )
    AND (p_community IS NULL OR r.origin_community = p_community)
  ORDER BY
    CASE WHEN p_sort = 'top' THEN COALESCE(stats.avg_score, 0) END DESC NULLS LAST,
    r.created_at DESC
  LIMIT LEAST(GREATEST(p_limit, 1), 100)
  OFFSET LEAST(GREATEST(p_offset, 0), 10000);
$$;

REVOKE ALL ON FUNCTION public.list_public_recipes(text, text[], text, int, int, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_public_recipes(text, text[], text, int, int, text) TO authenticated;

-- ── Public recipe counts per origin (Explore map) ───────────────────────────

CREATE OR REPLACE FUNCTION public.public_recipe_origin_counts()
RETURNS TABLE (
  origin_community text,
  origin_province text,
  recipe_count bigint
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  SELECT r.origin_community, r.origin_province, COUNT(*)::bigint
  FROM public.recipes r
  WHERE r.is_public = true
    AND r.origin_community IS NOT NULL
  GROUP BY r.origin_community, r.origin_province;
$$;

REVOKE ALL ON FUNCTION public.public_recipe_origin_counts() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.public_recipe_origin_counts() TO authenticated;

-- ── Forks keep the recipe's origin ──────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.fork_recipe_into_my_book(
  p_source_recipe_id uuid,
  p_share_token text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  current_user_id uuid := auth.uid();
  source public.recipes;
  new_id uuid;
BEGIN
  IF current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT *
  INTO source
  FROM public.recipes r
  WHERE r.id = p_source_recipe_id;

  IF source.id IS NULL THEN
    RAISE EXCEPTION 'Recipe not found';
  END IF;

  IF source.user_id = current_user_id THEN
    RAISE EXCEPTION 'Cannot fork own recipe';
  END IF;

  IF NOT (
    source.is_public = true
    OR public.shares_household_with(source.user_id)
    OR EXISTS (
      SELECT 1
      FROM public.recipe_share_links s
      WHERE s.recipe_id = source.id
        AND s.expires_at > now()
        AND (
          p_share_token IS NOT NULL
          AND s.token = trim(p_share_token)
        )
    )
  ) THEN
    RAISE EXCEPTION 'Recipe not accessible';
  END IF;

  INSERT INTO public.recipes (
    user_id,
    title,
    servings,
    prep_time,
    cook_time,
    tags,
    is_public,
    tips,
    forked_from_id,
    source_lang,
    origin_community,
    origin_province
  )
  VALUES (
    current_user_id,
    source.title,
    source.servings,
    source.prep_time,
    source.cook_time,
    source.tags,
    false,
    source.tips,
    source.id,
    COALESCE(source.source_lang, 'es'),
    source.origin_community,
    source.origin_province
  )
  RETURNING id INTO new_id;

  INSERT INTO public.ingredients (
    recipe_id,
    name,
    quantity,
    unit,
    category,
    position,
    is_optional,
    is_included,
    is_to_taste
  )
  SELECT
    new_id,
    i.name,
    i.quantity,
    i.unit,
    i.category,
    i.position,
    COALESCE(i.is_optional, false),
    COALESCE(i.is_included, true),
    COALESCE(i.is_to_taste, false)
  FROM public.ingredients i
  WHERE i.recipe_id = source.id
  ORDER BY i.position;

  INSERT INTO public.recipe_steps (
    recipe_id,
    position,
    description,
    is_optional
  )
  SELECT
    new_id,
    s.position,
    s.description,
    COALESCE(s.is_optional, false)
  FROM public.recipe_steps s
  WHERE s.recipe_id = source.id
  ORDER BY s.position;

  INSERT INTO public.nutrition_info (
    recipe_id,
    calories,
    protein,
    carbohydrates,
    fat,
    fiber
  )
  SELECT
    new_id,
    n.calories,
    n.protein,
    n.carbohydrates,
    n.fat,
    n.fiber
  FROM public.nutrition_info n
  WHERE n.recipe_id = source.id;

  RETURN new_id;
END;
$$;

REVOKE ALL ON FUNCTION public.fork_recipe_into_my_book(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fork_recipe_into_my_book(uuid, text) TO authenticated;
