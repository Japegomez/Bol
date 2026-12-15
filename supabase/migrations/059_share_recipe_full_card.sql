-- 059_share_recipe_full_card: the share landing mirrors the recipe screen of
-- the app, so it now gets the steps, categories and origin too.
--
-- Tips and nutrition stay in the app: only flags saying whether they exist.
-- Access rules do not change (public recipe, or valid unexpired share token).

CREATE OR REPLACE FUNCTION public.share_recipe_preview(p_recipe_id uuid)
RETURNS json
LANGUAGE sql
STABLE
SET search_path = public
AS $$
  SELECT json_build_object(
    'is_public', r.is_public,
    'servings', r.servings,
    'prep_time', r.prep_time,
    'cook_time', r.cook_time,
    'tags', r.tags,
    'origin_community', r.origin_community,
    'origin_province', r.origin_province,
    'origin_locality', r.origin_locality,
    'has_tips', coalesce(trim(r.tips), '') <> '',
    'has_nutrition', EXISTS (
      SELECT 1 FROM public.nutrition_info n WHERE n.recipe_id = r.id
    ),
    'ingredients', coalesce((
      SELECT json_agg(
        json_build_object(
          'name', i.name,
          'quantity', i.quantity,
          'unit', i.unit,
          'is_optional', i.is_optional,
          'is_included', i.is_included,
          'is_to_taste', i.is_to_taste
        )
        ORDER BY i.position
      )
      FROM public.ingredients i
      WHERE i.recipe_id = r.id
    ), '[]'::json),
    'steps', coalesce((
      SELECT json_agg(
        json_build_object(
          'description', s.description,
          'is_optional', s.is_optional
        )
        ORDER BY s.position
      )
      FROM public.recipe_steps s
      WHERE s.recipe_id = r.id
    ), '[]'::json)
  )
  FROM public.recipes r
  WHERE r.id = p_recipe_id;
$$;

REVOKE ALL ON FUNCTION public.share_recipe_preview(uuid) FROM PUBLIC, anon, authenticated;
