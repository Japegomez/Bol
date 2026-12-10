-- 053_security_audit_fixes: database-side fixes for the 2026-12 security audit.
--
-- 1. share-og: stop anonymous listing of object names (names embed share tokens and invite codes).
-- 2. plan_slots: a slot may only reference a recipe the writer can read; DEFINER helpers also
--    skip recipes the plan owner / household cannot see (covers rows written before this fix).
-- 3. Household kick rotates the invite code atomically; direct DELETE on household_members is
--    limited to leaving yourself.
-- 4. recipe-photos public read policy is bound to the owner's folder.
-- 5. photo_url / avatar_url may not be arbitrary absolute URLs (Google avatar host allowed).
-- 6. recipe_ratings UPDATE re-checks the rating target.
-- 7. recipes.forked_from_id is immutable for direct client updates.
-- 8. Translation caches are purged whenever the recipe content changes.
-- 9. user_feedback.message has an upper bound.
--
-- Constraints are added NOT VALID so existing rows never block the migration; they are enforced
-- for every new INSERT/UPDATE. Run VALIDATE CONSTRAINT after cleaning legacy rows.

-- ── 1. share-og: no anonymous listing ───────────────────────────────────────
-- The bucket stays public, so objects are still served by exact URL
-- (/storage/v1/object/public/share-og/...) without any storage.objects policy.
DROP POLICY IF EXISTS "Public read share-og" ON storage.objects;

-- ── 2. plan_slots may only reference recipes the writer can read ────────────
CREATE OR REPLACE FUNCTION public.plan_slots_check_recipe_visible()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  -- SECURITY INVOKER on purpose: the SELECT below is subject to the caller's RLS on recipes
  -- (own, public, household member). Definer helpers run as the owner and are not affected.
  IF NEW.recipe_id IS NOT NULL
     AND (TG_OP = 'INSERT' OR NEW.recipe_id IS DISTINCT FROM OLD.recipe_id)
     AND NOT EXISTS (SELECT 1 FROM public.recipes r WHERE r.id = NEW.recipe_id)
  THEN
    RAISE EXCEPTION 'recipe is not accessible' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_plan_slots_check_recipe_visible ON public.plan_slots;
CREATE TRIGGER trg_plan_slots_check_recipe_visible
  BEFORE INSERT OR UPDATE OF recipe_id ON public.plan_slots
  FOR EACH ROW EXECUTE FUNCTION public.plan_slots_check_recipe_visible();

-- Defense in depth for rows written before the trigger existed: only copy titles and
-- ingredients of recipes that are public, owned by the plan owner, or owned by a household member.
CREATE OR REPLACE FUNCTION public.snapshot_household_plans_to_user(
  p_user_id uuid,
  p_household_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  week_from date := public.current_week_monday();
BEGIN
  -- Clear existing individual slots for current + future weeks.
  DELETE FROM public.plan_slots ps
  USING public.weekly_plans wp
  WHERE ps.plan_id = wp.id
    AND wp.user_id = p_user_id
    AND wp.week_start >= week_from;

  -- Ensure individual weekly_plans for household weeks.
  INSERT INTO public.weekly_plans (user_id, week_start)
  SELECT p_user_id, hp.week_start
  FROM public.weekly_plans hp
  WHERE hp.household_id = p_household_id
    AND hp.week_start >= week_from
  ON CONFLICT ON CONSTRAINT weekly_plans_user_id_week_start_key DO NOTHING;

  -- Copy slots; foreign recipes become free-text notes with the title.
  INSERT INTO public.plan_slots (
    plan_id,
    day_of_week,
    meal_type,
    recipe_id,
    servings,
    position,
    is_leftover,
    notes
  )
  SELECT
    up.id,
    ps.day_of_week,
    ps.meal_type,
    CASE
      WHEN r.id IS NOT NULL AND r.user_id = p_user_id THEN ps.recipe_id
      ELSE NULL
    END,
    ps.servings,
    ps.position,
    ps.is_leftover,
    CASE
      WHEN ps.recipe_id IS NOT NULL
        AND (r.id IS NULL OR r.user_id <> p_user_id)
      THEN COALESCE(NULLIF(BTRIM(r.title), ''), NULLIF(BTRIM(ps.notes), ''), 'Recipe')
      ELSE ps.notes
    END
  FROM public.weekly_plans hp
  JOIN public.plan_slots ps ON ps.plan_id = hp.id
  JOIN public.weekly_plans up
    ON up.user_id = p_user_id
   AND up.week_start = hp.week_start
  LEFT JOIN public.recipes r
    ON r.id = ps.recipe_id
   AND (
        r.is_public = true
        OR r.user_id = p_user_id
        OR EXISTS (
          SELECT 1
          FROM public.household_members hm
          WHERE hm.household_id = p_household_id
            AND hm.user_id = r.user_id
        )
   )
  WHERE hp.household_id = p_household_id
    AND hp.week_start >= week_from;
END;
$$;

CREATE OR REPLACE FUNCTION public.rebuild_shopping_from_plans(
  p_household_id uuid DEFAULT NULL,
  p_user_id uuid DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  week_from date := public.current_week_monday();
  list_id uuid;
BEGIN
  IF (p_household_id IS NULL) = (p_user_id IS NULL) THEN
    RAISE EXCEPTION 'Provide exactly one of p_household_id or p_user_id';
  END IF;

  IF p_household_id IS NOT NULL THEN
    SELECT sl.id
    INTO list_id
    FROM public.shopping_lists sl
    WHERE sl.household_id = p_household_id
    ORDER BY sl.created_at
    LIMIT 1;

    IF list_id IS NULL THEN
      INSERT INTO public.shopping_lists (household_id)
      VALUES (p_household_id)
      RETURNING id INTO list_id;
    END IF;
  ELSE
    SELECT sl.id
    INTO list_id
    FROM public.shopping_lists sl
    WHERE sl.user_id = p_user_id
    ORDER BY sl.created_at
    LIMIT 1;

    IF list_id IS NULL THEN
      INSERT INTO public.shopping_lists (user_id)
      VALUES (p_user_id)
      RETURNING id INTO list_id;
    END IF;
  END IF;

  CREATE TEMP TABLE _prev_auto_checked (
    plan_slot_id uuid,
    ingredient_id uuid,
    is_checked boolean NOT NULL
  ) ON COMMIT DROP;

  INSERT INTO _prev_auto_checked (plan_slot_id, ingredient_id, is_checked)
  SELECT si.plan_slot_id, si.ingredient_id, si.is_checked
  FROM public.shopping_items si
  WHERE si.shopping_list_id = list_id
    AND si.is_manual = false
    AND si.plan_slot_id IS NOT NULL
    AND si.ingredient_id IS NOT NULL;

  DELETE FROM public.shopping_items si
  WHERE si.shopping_list_id = list_id
    AND si.is_manual = false;

  INSERT INTO public.shopping_items (
    shopping_list_id,
    name,
    quantity,
    unit,
    category,
    is_checked,
    is_manual,
    plan_slot_id,
    ingredient_id
  )
  SELECT
    list_id,
    i.name,
    CASE
      WHEN i.quantity IS NULL THEN NULL
      WHEN r.servings <= 0 THEN ROUND(i.quantity)
      ELSE ROUND(i.quantity * ps.servings::numeric / r.servings::numeric)
    END,
    i.unit,
    i.category,
    COALESCE(prev.is_checked, false),
    false,
    ps.id,
    i.id
  FROM public.weekly_plans wp
  JOIN public.plan_slots ps ON ps.plan_id = wp.id
  JOIN public.recipes r
    ON r.id = ps.recipe_id
   AND (
        r.is_public = true
        OR (p_user_id IS NOT NULL AND r.user_id = p_user_id)
        OR (
          p_household_id IS NOT NULL
          AND EXISTS (
            SELECT 1
            FROM public.household_members hm
            WHERE hm.household_id = p_household_id
              AND hm.user_id = r.user_id
          )
        )
   )
  JOIN public.ingredients i ON i.recipe_id = r.id
  LEFT JOIN _prev_auto_checked prev
    ON prev.plan_slot_id = ps.id
   AND prev.ingredient_id = i.id
  WHERE (
      (p_household_id IS NOT NULL AND wp.household_id = p_household_id)
      OR (p_user_id IS NOT NULL AND wp.user_id = p_user_id)
    )
    AND wp.week_start >= week_from
    AND COALESCE(ps.is_leftover, false) = false
    AND COALESCE(i.is_included, true) = true
    AND COALESCE(i.is_to_taste, false) = false;
END;
$$;

-- ── 3. Kick rotates the invite code ─────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.kick_household_member(
  p_household_id uuid,
  p_user_id uuid
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  current_user_id uuid := auth.uid();
  new_invite_code text;
BEGIN
  IF current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.household_members hm
    WHERE hm.household_id = p_household_id
      AND hm.user_id = current_user_id
      AND hm.role = 'admin'
  ) THEN
    RAISE EXCEPTION 'Only household admins can remove members';
  END IF;

  IF p_user_id = current_user_id THEN
    RAISE EXCEPTION 'Use leave_household to leave a household';
  END IF;

  DELETE FROM public.household_members hm
  WHERE hm.household_id = p_household_id
    AND hm.user_id = p_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Member not found';
  END IF;

  -- The removed user saw the old code while a member: rotate it in the same transaction.
  LOOP
    new_invite_code := public.generate_invite_code();
    EXIT WHEN NOT EXISTS (
      SELECT 1
      FROM public.households h
      WHERE h.invite_code = new_invite_code
        AND h.id <> p_household_id
    );
  END LOOP;

  UPDATE public.households
  SET invite_code = new_invite_code
  WHERE id = p_household_id;

  RETURN new_invite_code;
END;
$$;

REVOKE ALL ON FUNCTION public.kick_household_member(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.kick_household_member(uuid, uuid) TO authenticated;

DROP POLICY IF EXISTS "household_members_delete_admin_or_self" ON public.household_members;
DROP POLICY IF EXISTS "household_members_delete_self" ON public.household_members;
CREATE POLICY "household_members_delete_self"
  ON public.household_members FOR DELETE
  USING (auth.uid() = user_id);

-- ── 4. recipe-photos public read bound to the owner's folder ────────────────
DROP POLICY IF EXISTS "recipe_photos_select_public" ON storage.objects;
CREATE POLICY "recipe_photos_select_public"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'recipe-photos'
    AND EXISTS (
      SELECT 1
      FROM public.recipes r
      WHERE r.is_public = true
        AND r.photo_url = name
        AND r.user_id::text = (storage.foldername(name))[1]
    )
  );

-- ── 5. photo_url / avatar_url are storage paths (avatar: or a Google https URL) ──
ALTER TABLE public.recipes
  DROP CONSTRAINT IF EXISTS recipes_photo_url_not_absolute;
ALTER TABLE public.recipes
  ADD CONSTRAINT recipes_photo_url_not_absolute
  CHECK (photo_url IS NULL OR photo_url !~* '^[a-z][a-z0-9+.-]*:') NOT VALID;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_avatar_url_allowed_host;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_avatar_url_allowed_host
  CHECK (
    avatar_url IS NULL
    OR avatar_url !~* '^[a-z][a-z0-9+.-]*:'
    OR avatar_url ~* '^https://[a-z0-9-]+\.googleusercontent\.com/'
  ) NOT VALID;

-- ── 6. recipe_ratings UPDATE re-checks the target recipe ────────────────────
DROP POLICY IF EXISTS "recipe_ratings_update_own" ON public.recipe_ratings;
CREATE POLICY "recipe_ratings_update_own"
  ON public.recipe_ratings FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (
    auth.uid() = user_id
    AND EXISTS (
      SELECT 1
      FROM public.recipes r
      WHERE r.id = recipe_id
        AND r.is_public = true
        AND r.user_id <> auth.uid()
    )
  );

-- ── 7. forked_from_id is immutable for direct client updates ────────────────
-- The FK ON DELETE SET NULL cascade runs at trigger depth > 1 and stays allowed.
CREATE OR REPLACE FUNCTION public.recipes_forked_from_immutable()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF OLD.forked_from_id IS NOT NULL
     AND NEW.forked_from_id IS DISTINCT FROM OLD.forked_from_id
     AND pg_trigger_depth() = 1
  THEN
    RAISE EXCEPTION 'forked_from_id cannot be changed' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_recipes_forked_from_immutable ON public.recipes;
CREATE TRIGGER trg_recipes_forked_from_immutable
  BEFORE UPDATE OF forked_from_id ON public.recipes
  FOR EACH ROW EXECUTE FUNCTION public.recipes_forked_from_immutable();

-- ── 8. Translation caches follow the recipe content ─────────────────────────
CREATE OR REPLACE FUNCTION public.invalidate_recipe_translations()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  rid uuid;
BEGIN
  IF TG_TABLE_NAME = 'recipes' THEN
    rid := COALESCE(NEW.id, OLD.id);
  ELSE
    rid := COALESCE(NEW.recipe_id, OLD.recipe_id);
  END IF;

  DELETE FROM public.recipe_translations WHERE recipe_id = rid;
  DELETE FROM public.recipe_title_translations WHERE recipe_id = rid;
  RETURN COALESCE(NEW, OLD);
END;
$$;

REVOKE ALL ON FUNCTION public.invalidate_recipe_translations() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_recipes_invalidate_translations ON public.recipes;
CREATE TRIGGER trg_recipes_invalidate_translations
  AFTER UPDATE ON public.recipes
  FOR EACH ROW
  WHEN ((to_jsonb(OLD) - 'updated_at') IS DISTINCT FROM (to_jsonb(NEW) - 'updated_at'))
  EXECUTE FUNCTION public.invalidate_recipe_translations();

DROP TRIGGER IF EXISTS trg_ingredients_invalidate_translations ON public.ingredients;
CREATE TRIGGER trg_ingredients_invalidate_translations
  AFTER INSERT OR UPDATE OR DELETE ON public.ingredients
  FOR EACH ROW EXECUTE FUNCTION public.invalidate_recipe_translations();

DROP TRIGGER IF EXISTS trg_recipe_steps_invalidate_translations ON public.recipe_steps;
CREATE TRIGGER trg_recipe_steps_invalidate_translations
  AFTER INSERT OR UPDATE OR DELETE ON public.recipe_steps
  FOR EACH ROW EXECUTE FUNCTION public.invalidate_recipe_translations();

-- ── 9. Feedback size bound ──────────────────────────────────────────────────
ALTER TABLE public.user_feedback
  DROP CONSTRAINT IF EXISTS user_feedback_message_max_length;
ALTER TABLE public.user_feedback
  ADD CONSTRAINT user_feedback_message_max_length
  CHECK (char_length(message) <= 4000) NOT VALID;
