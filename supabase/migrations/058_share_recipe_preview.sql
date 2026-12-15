-- 058_share_recipe_preview: partial recipe card for people without the app.
--
-- The share landing is readable without an account, so it only gets servings,
-- times, ingredients and the number of steps. Step texts, tips and nutrition
-- stay in the app. Private recipes expose it only through a valid, unexpired
-- share token.

CREATE OR REPLACE FUNCTION public.share_recipe_preview(p_recipe_id uuid)
RETURNS json
LANGUAGE sql
STABLE
SET search_path = public
AS $$
  SELECT json_build_object(
    'servings', r.servings,
    'prep_time', r.prep_time,
    'cook_time', r.cook_time,
    'step_count', (
      SELECT count(*) FROM public.recipe_steps s WHERE s.recipe_id = r.id
    ),
    'ingredients', coalesce((
      SELECT json_agg(
        json_build_object(
          'name', i.name,
          'quantity', i.quantity,
          'unit', i.unit,
          'is_optional', i.is_optional,
          'is_to_taste', i.is_to_taste
        )
        ORDER BY i.position
      )
      FROM public.ingredients i
      WHERE i.recipe_id = r.id
    ), '[]'::json)
  )
  FROM public.recipes r
  WHERE r.id = p_recipe_id;
$$;

CREATE OR REPLACE FUNCTION public.get_private_share_og(p_token text)
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  result json;
BEGIN
  IF p_token IS NULL OR trim(p_token) = '' THEN
    RETURN json_build_object('valid', false);
  END IF;

  SELECT json_build_object(
    'valid', true,
    'title', r.title,
    'photo_path', public.share_photo_path(r.user_id, r.photo_url),
    'preview', public.share_recipe_preview(r.id)
  )
  INTO result
  FROM public.recipe_share_links s
  JOIN public.recipes r ON r.id = s.recipe_id
  WHERE s.token = trim(p_token)
    AND s.expires_at > now()
  LIMIT 1;

  RETURN coalesce(result, json_build_object('valid', false));
END;
$$;

CREATE OR REPLACE FUNCTION public.get_public_recipe_og(p_recipe_id uuid)
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  result json;
BEGIN
  IF p_recipe_id IS NULL THEN
    RETURN json_build_object('valid', false);
  END IF;

  SELECT json_build_object(
    'valid', true,
    'title', r.title,
    'photo_path', public.share_photo_path(r.user_id, r.photo_url),
    'preview', public.share_recipe_preview(r.id)
  )
  INTO result
  FROM public.recipes r
  WHERE r.id = p_recipe_id
    AND r.is_public = true
  LIMIT 1;

  RETURN coalesce(result, json_build_object('valid', false));
END;
$$;

REVOKE ALL ON FUNCTION public.share_recipe_preview(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_private_share_og(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_public_recipe_og(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_private_share_og(text) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_public_recipe_og(uuid) TO service_role;
