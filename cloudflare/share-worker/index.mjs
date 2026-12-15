// Landing page for shared recipes (/p, /r) and household invites (/h).
//
// Firebase Hosting redirects here when the app is not installed, and link
// crawlers (WhatsApp, Telegram...) follow the same redirect to read the Open
// Graph tags. Data comes from the `share-landing` Supabase Edge Function.
//
// The recipe page mirrors the app's recipe screen
// (meal_planner/lib/features/recipes/presentation/recipe_detail_screen.dart).

import { ingredientLabel, originLabel, tagLabels } from "./labels.mjs";

const SHARE_API =
  "https://hxtynisikjpwlvpdgdbt.supabase.co/functions/v1/share-landing";
const HOSTING = "https://mealplanner-a818e.web.app";
const LOGO_URL = `${HOSTING}/share-logo.png`;
const PLAY_STORE_URL =
  "https://play.google.com/store/apps/details?id=com.japegomez.meal_planner";
const APP_STORE_URL = "https://apps.apple.com/es/app/b%C3%B6l/id6785110375";
const INSTALL_HINT =
  "Si no tienes la app, instálala y vuelve a abrir este enlace.";

const ESCAPES = {
  "&": "&amp;",
  '"': "&quot;",
  "'": "&#39;",
  "<": "&lt;",
  ">": "&gt;",
};
const escapeHtml = (s) => String(s).replace(/[&"'<>]/g, (c) => ESCAPES[c]);

// Material Icons (outlined), the same ones the app uses.
const ICONS = {
  people:
    "M9 13.75c-2.34 0-7 1.17-7 3.5V19h14v-1.75c0-2.33-4.66-3.5-7-3.5zM4.34 17c.84-.58 2.87-1.25 4.66-1.25s3.82.67 4.66 1.25H4.34zM9 12c1.93 0 3.5-1.57 3.5-3.5S10.93 5 9 5 5.5 6.57 5.5 8.5 7.07 12 9 12zm0-5c.83 0 1.5.67 1.5 1.5S9.83 10 9 10s-1.5-.67-1.5-1.5S8.17 7 9 7zm7.04 6.81c1.16.84 1.96 1.96 1.96 3.44V19h4v-1.75c0-2.02-3.5-3.17-5.96-3.44zM15 12c1.93 0 3.5-1.57 3.5-3.5S16.93 5 15 5c-.54 0-1.04.13-1.5.35.63.89 1 1.98 1 3.15s-.37 2.26-1 3.15c.46.22.96.35 1.5.35z",
  timer:
    "M15 1H9v2h6V1zm-4 13h2V8h-2v6zm8.03-6.61 1.42-1.42c-.43-.51-.9-.99-1.41-1.41l-1.42 1.42A8.962 8.962 0 0 0 12 4c-4.97 0-9 4.03-9 9s4.02 9 9 9a8.994 8.994 0 0 0 7.03-14.61zM12 20c-3.87 0-7-3.13-7-7s3.13-7 7-7 7 3.13 7 7-3.13 7-7 7z",
  fire: "m16 6-.44.55c-.42.52-.98.75-1.54.75C13 7.3 12 6.52 12 5.3V2S4 6 4 13c0 4.42 3.58 8 8 8s8-3.58 8-8c0-2.96-1.61-5.62-4-7zm-4 13c-1.1 0-2-.87-2-1.94 0-.51.2-.99.58-1.36L12 14.3l1.43 1.4c.37.37.57.85.57 1.36 0 1.07-.9 1.94-2 1.94zm3.96-1.5c.04-.36.22-1.89-1.13-3.22L12 11.5l-2.83 2.78C7.81 15.62 8 17.16 8.04 17.5A5.982 5.982 0 0 1 6 13c0-3.16 2.13-5.65 4.03-7.25a4.024 4.024 0 0 0 3.99 3.55c.78 0 1.54-.23 2.18-.66A6.175 6.175 0 0 1 18 13c0 1.79-.79 3.4-2.04 4.5z",
  place:
    "M12 12c-1.1 0-2-.9-2-2s.9-2 2-2 2 .9 2 2-.9 2-2 2zm6-1.8C18 6.57 15.35 4 12 4s-6 2.57-6 6.2c0 2.34 1.95 5.44 6 9.14 4.05-3.7 6-6.8 6-9.14zM12 2c4.2 0 8 3.22 8 8.2 0 3.32-2.67 7.25-8 11.8-5.33-4.55-8-8.48-8-11.8C4 5.22 7.8 2 12 2z",
  public:
    "M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zM4 12c0-.61.08-1.21.21-1.78L8.99 15v1c0 1.1.9 2 2 2v1.93C7.06 19.43 4 16.07 4 12zm13.89 5.4c-.26-.81-1-1.4-1.9-1.4h-1v-3c0-.55-.45-1-1-1h-6v-2h2c.55 0 1-.45 1-1V7h2c1.1 0 2-.9 2-2v-.41C17.92 5.77 20 8.65 20 12c0 2.08-.81 3.98-2.11 5.4z",
  label:
    "M17.63 5.84C17.27 5.33 16.67 5 16 5L5 5.01C3.9 5.01 3 5.9 3 7v10c0 1.1.9 1.99 2 1.99L16 19c.67 0 1.27-.33 1.63-.84L22 12l-4.37-6.16zM16 17H5V7h11l3.55 5L16 17z",
  expand: "M16.59 8.59 12 13.17 7.41 8.59 6 10l6 6 6-6-1.41-1.41z",
};
const icon = (name) =>
  `<svg class="i-${name}" viewBox="0 0 24 24" aria-hidden="true"><path d="${ICONS[name]}"/></svg>`;

// Colors: ColorScheme.fromSeed(0xFF4CAF50), light and dark, as in app_theme.dart.
const STYLE = `
*{box-sizing:border-box}
:root{color-scheme:light dark;--surface:#f7fbf1;--on-surface:#191d17;--muted:#424940;--primary:#3b6939;--on-primary:#fff;--primary-c:#bcf0b4;--on-primary-c:#235024;--secondary-c:#d5e8cf;--on-secondary-c:#3b4b38;--card:#f1f5ec;--outline:#c2c9bd}
@media(prefers-color-scheme:dark){:root{--surface:#10140f;--on-surface:#e0e4db;--muted:#c2c9bd;--primary:#a1d39a;--on-primary:#0a390f;--primary-c:#235024;--on-primary-c:#bcf0b4;--secondary-c:#3b4b38;--on-secondary-c:#d5e8cf;--card:#191d17;--outline:#424940}}
body{margin:0;background:var(--surface);color:var(--on-surface);font:14px/1.43 Roboto,system-ui,-apple-system,"Segoe UI",sans-serif;letter-spacing:.25px;overflow-wrap:anywhere}
svg{width:18px;height:18px;fill:currentColor;flex:none}
h1{margin:0 0 16px;font-size:24px;line-height:32px;font-weight:400;letter-spacing:0}
h2{margin:24px 0 8px;font-size:22px;line-height:28px;font-weight:400;letter-spacing:0}
ul,ol{list-style:none;margin:0;padding:0}
.hero{display:block;width:100%;height:clamp(240px,40vw,520px);object-fit:cover}
main{padding:16px 16px 32px}
.cta{margin:0 0 12px;font-size:16px;line-height:24px;font-weight:500}
.stores{display:flex;gap:8px}
.stores a{flex:1;display:flex;align-items:center;justify-content:center;min-height:40px;padding:8px 16px;border-radius:20px;background:var(--primary);color:var(--on-primary);text-decoration:none;font-weight:500;letter-spacing:.1px}
.meta{display:flex;flex-wrap:wrap;align-items:center;gap:8px 16px;margin-top:16px}
.meta span,.origin{display:inline-flex;align-items:center;gap:4px}
.meta .times{flex-direction:column;align-items:flex-start;gap:6px}
.origin{margin-top:8px}
.meta .badge{gap:6px;padding:6px 10px 6px 8px;border-radius:16px;background:var(--secondary-c);color:var(--on-secondary-c);font-weight:500;letter-spacing:.1px}
.badge svg{width:16px;height:16px;fill:var(--primary)}
.card{margin-top:16px;border-radius:12px;background:var(--card);box-shadow:0 1px 3px rgba(0,0,0,.2)}
summary{display:flex;align-items:center;gap:8px;min-height:56px;padding:8px 16px;font-size:16px;cursor:pointer;list-style:none}
summary::-webkit-details-marker{display:none}
summary svg{width:24px;height:24px;color:var(--muted)}
summary .i-label{margin-right:8px}
summary .i-expand{margin-left:auto;transition:transform .2s}
details[open] .i-expand{transform:rotate(180deg)}
.n{padding:2px 8px;border-radius:12px;background:var(--secondary-c);color:var(--on-secondary-c);font-size:11px;font-weight:700}
.chips{display:flex;flex-wrap:wrap;gap:8px;padding:0 16px 16px}
.chips li{padding:6px 16px;border:1px solid var(--outline);border-radius:8px;color:var(--muted);font-weight:500}
.ingredients li{position:relative;padding:8px 0 4px 40px}
.ingredients li::before{content:"";position:absolute;left:0;top:15px;width:7px;height:7px;border-radius:50%;background:var(--primary)}
.ingredients .off{opacity:.5;text-decoration:line-through}
.steps li{display:flex;gap:12px;padding:8px 0}
.steps b.num{flex:none;display:grid;place-items:center;width:28px;height:28px;border-radius:50%;background:var(--primary-c);color:var(--on-primary-c);font-size:14px;font-weight:500}
.steps span{white-space:pre-line;padding-top:4px}
.more{margin:24px 0 0;padding:16px}
.simple{min-height:100vh;display:grid;place-content:center;justify-items:center;text-align:center;padding:24px}
.simple img{width:96px;height:96px;border-radius:22px;margin-bottom:20px}
.simple h1{margin-bottom:8px}
.simple p{margin:0 0 20px;color:var(--muted)}
.simple .stores{width:min(360px,100%);margin-bottom:20px}
`;

const STORES = `<div class="stores">
        <a href="${escapeHtml(APP_STORE_URL)}">App Store</a>
        <a href="${escapeHtml(PLAY_STORE_URL)}">Google Play</a>
      </div>`;

function hiddenSectionsText({ has_tips, has_nutrition }) {
  if (has_tips && has_nutrition) {
    return "Los consejos y los valores nutricionales de esta receta están en la app.";
  }
  if (has_tips) return "Los consejos de esta receta están en la app.";
  if (has_nutrition) {
    return "Los valores nutricionales de esta receta están en la app.";
  }
  return null;
}

function recipeBody({ title, photoUrl, recipe }) {
  const { servings, prep_time, cook_time, is_public } = recipe;
  const ingredients = recipe.ingredients ?? [];
  const steps = recipe.steps ?? [];
  const tags = tagLabels(recipe.tags);
  const origin = originLabel(recipe);
  const hiddenSections = hiddenSectionsText(recipe);

  const times = [
    prep_time != null && `<span>${icon("timer")}Prep: ${prep_time} min</span>`,
    cook_time != null && `<span>${icon("fire")}Cocción: ${cook_time} min</span>`,
  ].filter(Boolean);

  return `
    ${photoUrl ? `<img class="hero" src="${escapeHtml(photoUrl)}" alt="" />` : ""}
    <main>
      <h1>${escapeHtml(title)}</h1>
      <p class="cta">¡Guarda esta receta y muchas más en la app!</p>
      ${STORES}
      <div class="meta">
        <span>${icon("people")}${servings} ${servings === 1 ? "ración" : "raciones"}</span>
        ${is_public ? `<span class="badge">${icon("public")}Pública</span>` : ""}
        ${times.length ? `<span class="times">${times.join("")}</span>` : ""}
      </div>
      ${origin ? `<div class="origin">${icon("place")}${escapeHtml(origin)}</div>` : ""}
      ${
        tags.length
          ? `<details class="card">
        <summary>${icon("label")}Categorías<span class="n">${tags.length}</span>${icon("expand")}</summary>
        <ul class="chips">${tags.map((tag) => `<li>${escapeHtml(tag)}</li>`).join("")}</ul>
      </details>`
          : ""
      }
      <h2>Ingredientes</h2>
      ${
        ingredients.length
          ? `<ul class="ingredients">${ingredients
              .map(
                (i) =>
                  `<li${i.is_optional && i.is_included === false ? ' class="off"' : ""}>${escapeHtml(ingredientLabel(i))}${i.is_optional ? " (opcional)" : ""}</li>`,
              )
              .join("")}</ul>`
          : "Sin ingredientes"
      }
      <h2>Elaboración</h2>
      ${
        steps.length
          ? `<ol class="steps">${steps
              .map(
                (step, n) =>
                  `<li><b class="num">${n + 1}</b><span>${step.is_optional ? "<b>Opcional:</b> " : ""}${escapeHtml(step.description)}</span></li>`,
              )
              .join("")}</ol>`
          : "Sin pasos"
      }
      ${hiddenSections ? `<p class="card more">${hiddenSections}</p>` : ""}
    </main>`;
}

const simpleBody = ({ title, description, hint, photoUrl }) => `
    <main class="simple">
      <img src="${escapeHtml(photoUrl ?? LOGO_URL)}" alt="" />
      <h1>${escapeHtml(title)}</h1>
      <p>${escapeHtml(description)}</p>
      ${STORES}
      <p>${escapeHtml(hint)}</p>
    </main>`;

function page(content) {
  const { title, description, photoUrl, recipe } = content;
  const t = escapeHtml(title);
  const d = escapeHtml(description);
  const size = photoUrl ? [1200, 630] : [512, 512];

  // No og:url on purpose: the public URL redirects here, and crawlers that
  // treat og:url as canonical would report a redirect loop.
  return `<!DOCTYPE html>
<html lang="es" prefix="og: https://ogp.me/ns#">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>${t}</title>
    <meta name="robots" content="noindex" />
    <meta name="description" content="${d}" />
    <meta property="og:locale" content="es_ES" />
    <meta property="og:type" content="website" />
    <meta property="og:site_name" content="Böl" />
    <meta property="og:title" content="${t}" />
    <meta property="og:description" content="${d}" />
    <meta property="og:image" content="${escapeHtml(photoUrl ?? LOGO_URL)}" />
    <meta property="og:image:width" content="${size[0]}" />
    <meta property="og:image:height" content="${size[1]}" />
    <meta property="og:image:alt" content="${t}" />
    <meta name="twitter:card" content="${photoUrl ? "summary_large_image" : "summary"}" />
    <style>${STYLE}</style>
  </head>
  <body>${recipe ? recipeBody(content) : simpleBody(content)}
  </body>
</html>`;
}

function htmlResponse(content, { status = 200, maxAge } = {}) {
  return new Response(page(content), {
    status,
    headers: {
      "Content-Type": "text/html; charset=utf-8",
      "Cache-Control": maxAge ? `public, max-age=${maxAge}` : "no-store",
      "Content-Security-Policy":
        "default-src 'none'; img-src https:; style-src 'unsafe-inline'; base-uri 'none'; frame-ancestors 'none'",
      // The URL carries the private share token.
      "Referrer-Policy": "no-referrer",
      "X-Content-Type-Options": "nosniff",
    },
  });
}

export default {
  async fetch(request) {
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("Method Not Allowed", { status: 405 });
    }

    const match = new URL(request.url).pathname.match(
      /^\/([prh])\/([A-Za-z0-9_-]{1,128})\/?$/,
    );
    if (!match) return Response.redirect(HOSTING, 302);

    const [, kind, id] = match;
    const description =
      kind === "h" ? "Invitación a un hogar en Böl" : "Receta en Böl";
    const apiUrl = `${SHARE_API}/${kind}/${id}`;

    try {
      const res = await fetch(`${apiUrl}?format=json`, {
        signal: AbortSignal.timeout(8000),
      });
      if (res.status === 404) {
        return htmlResponse(
          {
            title: "Enlace no disponible",
            description: "Este enlace ha caducado o ya no se comparte.",
            hint: "Pide a quien te lo envió que lo comparta de nuevo.",
          },
          { status: 404 },
        );
      }
      if (!res.ok) throw new Error(`share-landing ${res.status}`);
      const { title, hasPhoto, recipe } = await res.json();
      return htmlResponse(
        {
          title,
          description,
          hint: INSTALL_HINT,
          recipe,
          photoUrl: hasPhoto ? `${apiUrl}/image.jpg` : undefined,
        },
        { maxAge: 60 },
      );
    } catch (error) {
      // Never log the URL: it carries the private share token.
      console.error("share page fallback", error?.message);
      return htmlResponse({ title: "Böl", description, hint: INSTALL_HINT });
    }
  },
};
