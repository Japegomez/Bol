import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient, type SupabaseClient } from "jsr:@supabase/supabase-js@2";
import { Image } from "https://deno.land/x/imagescript@1.3.0/mod.ts";

// Data source for the share landing. The HTML itself is rendered by the
// Cloudflare Worker (cloudflare/share-worker), because Supabase forces
// `text/plain` on HTML from both Edge Functions and Storage.
//
//   /{p|r|h}/<id>?format=json  -> { title, hasPhoto, recipe } (recipe: card
//                                 without tips/nutrition; null for households)
//   /{p|r}/<id>/image.jpg      -> 1200x630 JPEG of the recipe photo
//   /{p|r|h}/<id>              -> 302 to the Worker page. Not to the public
//                                 share URL: a Hosting version that still
//                                 redirects here would loop.
const SHARE_PAGE_HOST = "https://bol-share.japego.workers.dev";
const PHOTO_BUCKET = "recipe-photos";
const OG_WIDTH = 1200;
const OG_HEIGHT = 630;
const CORS = { "Access-Control-Allow-Origin": "*" };

type Kind = "r" | "p" | "h";
type ShareInfo = { title: string; photoPath: string | null; recipe: unknown };

const RPC: Record<Kind, { name: string; param: string }> = {
  r: { name: "get_private_share_og", param: "p_token" },
  p: { name: "get_public_recipe_og", param: "p_recipe_id" },
  h: { name: "get_household_invite_og", param: "p_code" },
};

function parsePath(
  pathname: string,
): { kind: Kind; id: string; image: boolean } | null {
  const parts = pathname.split("/").filter(Boolean);
  const idx = parts.indexOf("share-landing");
  const [kind, id, file] = idx >= 0 ? parts.slice(idx + 1) : parts;
  if (!id || (kind !== "r" && kind !== "p" && kind !== "h")) return null;
  return { kind, id, image: file === "image.jpg" };
}

async function getShareInfo(
  supabase: SupabaseClient,
  kind: Kind,
  id: string,
): Promise<ShareInfo | null> {
  const { name, param } = RPC[kind];
  const { data, error } = await supabase.rpc(name, { [param]: id });
  if (error || !data?.valid) return null;
  return {
    title: data.title,
    photoPath: data.photo_path ?? null,
    recipe: data.preview ?? null,
  };
}

/** Cover-crop to the 1200x630 JPEG that link previews expect. */
async function toOgJpeg(bytes: Uint8Array): Promise<Uint8Array> {
  const image = await Image.decode(bytes);
  // Crop before resizing, so a very tall or wide photo is never enlarged whole.
  const scale = Math.min(image.width / OG_WIDTH, image.height / OG_HEIGHT);
  const width = Math.max(1, Math.round(OG_WIDTH * scale));
  const height = Math.max(1, Math.round(OG_HEIGHT * scale));
  image.crop(
    Math.floor((image.width - width) / 2),
    Math.floor((image.height - height) / 2),
    width,
    height,
  );
  image.resize(OG_WIDTH, OG_HEIGHT);
  return await image.encodeJPEG(80);
}

async function photoResponse(
  supabase: SupabaseClient,
  photoPath: string | null,
): Promise<Response> {
  if (!photoPath) return new Response("Not found", { status: 404 });
  const { data, error } = await supabase.storage
    .from(PHOTO_BUCKET)
    .download(photoPath);
  if (error || !data) return new Response("Not found", { status: 404 });

  const original = new Uint8Array(await data.arrayBuffer());
  let body = original;
  let contentType = "image/jpeg";
  try {
    body = new Uint8Array(await toOgJpeg(original));
  } catch (error) {
    // E.g. WebP, which the decoder does not support: serve it untouched.
    console.error("share-landing resize failed, serving original", error);
    if (photoPath.endsWith(".png")) contentType = "image/png";
    if (photoPath.endsWith(".webp")) contentType = "image/webp";
  }

  return new Response(body, {
    headers: {
      ...CORS,
      "Content-Type": contentType,
      "Cache-Control": "public, max-age=3600",
    },
  });
}

Deno.serve(async (req) => {
  if (req.method !== "GET" && req.method !== "HEAD") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  const url = new URL(req.url);
  const parsed = parsePath(url.pathname);
  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!supabaseUrl || !serviceKey || !parsed) {
    return new Response("Not found", { status: 404 });
  }

  if (!parsed.image && url.searchParams.get("format") !== "json") {
    return new Response(null, {
      status: 302,
      headers: { Location: `${SHARE_PAGE_HOST}/${parsed.kind}/${parsed.id}` },
    });
  }

  try {
    const supabase = createClient(supabaseUrl, serviceKey);
    const info = await getShareInfo(supabase, parsed.kind, parsed.id);

    if (parsed.image) {
      return await photoResponse(supabase, info?.photoPath ?? null);
    }
    if (!info) {
      return Response.json({ error: "not_found" }, {
        status: 404,
        headers: CORS,
      });
    }
    return Response.json(
      {
        title: info.title,
        hasPhoto: info.photoPath !== null,
        recipe: info.recipe,
      },
      { headers: { ...CORS, "Cache-Control": "public, max-age=60" } },
    );
  } catch (error) {
    console.error("share-landing error", error);
    return new Response("Error", { status: 500 });
  }
});
