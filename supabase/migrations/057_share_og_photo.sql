-- 057_share_og_photo: expose the recipe photo to share previews again.
--
-- `share-landing` downloads this path with the service role, and
-- recipes.photo_url is writable by the recipe owner. Only return it when it is
-- a plain `<owner id>/<file>.<ext>` path, so nobody can point their recipe at
-- another user's photo or use dot segments to leave their folder.

CREATE OR REPLACE FUNCTION public.share_photo_path(p_user_id uuid, p_photo_url text)
RETURNS text
LANGUAGE sql
IMMUTABLE
SET search_path = public
AS $$
  SELECT CASE
    WHEN p_photo_url ~ ('^' || p_user_id::text || '/[A-Za-z0-9_-]+\.(jpg|jpeg|png|webp)$')
    THEN p_photo_url
  END;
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
    'photo_path', public.share_photo_path(r.user_id, r.photo_url)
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
    'photo_path', public.share_photo_path(r.user_id, r.photo_url)
  )
  INTO result
  FROM public.recipes r
  WHERE r.id = p_recipe_id
    AND r.is_public = true
  LIMIT 1;

  RETURN coalesce(result, json_build_object('valid', false));
END;
$$;

REVOKE ALL ON FUNCTION public.share_photo_path(uuid, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_private_share_og(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_public_recipe_og(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_private_share_og(text) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_public_recipe_og(uuid) TO service_role;
