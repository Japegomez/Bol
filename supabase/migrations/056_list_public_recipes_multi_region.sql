-- 056_list_public_recipes_multi_region:
--   Multi-select region filter for Explore. A recipe matches when its
--   community is in `p_communities` OR its province is in `p_provinces`.
--   The client sends a community only when none of its provinces is picked,
--   so picking provinces narrows that community down.
--   `p_community` / `p_province` are kept for older app builds.

DROP FUNCTION IF EXISTS public.list_public_recipes(text, text[], text, int, int, text, text);

CREATE FUNCTION public.list_public_recipes(
  p_search      text DEFAULT NULL,
  p_tags        text[] DEFAULT NULL,
  p_sort        text DEFAULT 'recent',
  p_limit       int DEFAULT 20,
  p_offset      int DEFAULT 0,
  p_community   text DEFAULT NULL,
  p_province    text DEFAULT NULL,
  p_communities text[] DEFAULT NULL,
  p_provinces   text[] DEFAULT NULL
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
  origin_province text,
  origin_locality text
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
    r.origin_province,
    r.origin_locality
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
    AND (
      p_search IS NULL
      OR btrim(p_search) = ''
      OR r.title ILIKE '%' || p_search || '%'
      OR COALESCE(r.origin_locality, '') ILIKE '%' || p_search || '%'
    )
    AND (
      p_tags IS NULL
      OR cardinality(p_tags) = 0
      OR r.tags @> p_tags
    )
    AND (p_community IS NULL OR r.origin_community = p_community)
    AND (p_province IS NULL OR r.origin_province = p_province)
    AND (
      COALESCE(cardinality(p_communities), 0) + COALESCE(cardinality(p_provinces), 0) = 0
      OR r.origin_community = ANY (COALESCE(p_communities, '{}'))
      OR r.origin_province = ANY (COALESCE(p_provinces, '{}'))
    )
  ORDER BY
    CASE WHEN p_sort = 'top' THEN COALESCE(stats.avg_score, 0) END DESC NULLS LAST,
    r.created_at DESC
  LIMIT LEAST(GREATEST(p_limit, 1), 100)
  OFFSET LEAST(GREATEST(p_offset, 0), 10000);
$$;

REVOKE ALL ON FUNCTION public.list_public_recipes(text, text[], text, int, int, text, text, text[], text[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_public_recipes(text, text[], text, int, int, text, text, text[], text[]) TO authenticated;
