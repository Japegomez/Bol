// Run with: node --test cloudflare/share-worker/
import assert from "node:assert/strict";
import { afterEach, test } from "node:test";

import worker from "./index.mjs";
import { ingredientLabel, originLabel, tagLabels } from "./labels.mjs";

const realFetch = globalThis.fetch;
afterEach(() => {
  globalThis.fetch = realFetch;
});

function get(path, apiResponse) {
  const calls = [];
  globalThis.fetch = async (url) => {
    calls.push(String(url));
    if (apiResponse instanceof Error) throw apiResponse;
    return apiResponse;
  };
  return worker
    .fetch(new Request(`https://bol-share.example.workers.dev${path}`))
    .then(async (res) => ({ res, body: await res.text(), calls }));
}

test("recipe with photo: HTML with its image and an escaped title", async () => {
  const { res, body, calls } = await get(
    "/p/abc-123",
    Response.json({ title: 'Lentejas "<b>"', hasPhoto: true }),
  );
  assert.equal(res.status, 200);
  assert.match(res.headers.get("content-type"), /^text\/html/);
  assert.match(calls[0], /share-landing\/p\/abc-123\?format=json$/);
  assert.match(
    body,
    /og:image" content="https:\/\/[^"]+\/share-landing\/p\/abc-123\/image\.jpg"/,
  );
  assert.match(body, /<h1>Lentejas &quot;&lt;b&gt;&quot;<\/h1>/);
});

test("recipe page: same sections as the app, escaped", async () => {
  const { body } = await get(
    "/p/abc",
    Response.json({
      title: "Lentejas",
      hasPhoto: true,
      recipe: {
        is_public: true,
        servings: 4,
        prep_time: 10,
        cook_time: null,
        tags: ["healthy", "de la abuela", "main_course"],
        origin_community: "CL",
        origin_province: "SA",
        has_tips: true,
        has_nutrition: true,
        ingredients: [
          { name: "Lentejas", quantity: 400, unit: "g" },
          {
            name: "<b>Chorizo</b>",
            quantity: 1,
            unit: null,
            is_optional: true,
            is_included: false,
          },
        ],
        steps: [
          { description: "Cocer <i>todo</i>" },
          { description: "Servir", is_optional: true },
        ],
      },
    }),
  );
  assert.match(body, /<img class="hero"/);
  assert.match(body, /4 raciones/);
  assert.match(body, /Pública/);
  assert.match(body, /Prep: 10 min/);
  assert.doesNotMatch(body, /Cocción/);
  assert.match(body, /Salamanca, Castilla y León/);
  assert.match(body, /<li>400g de lentejas<\/li>/);
  assert.match(
    body,
    /<li class="off">1 &lt;b&gt;chorizo&lt;\/b&gt; \(opcional\)<\/li>/,
  );
  assert.match(body, /<span>Cocer &lt;i&gt;todo&lt;\/i&gt;<\/span>/);
  assert.match(body, /<b>Opcional:<\/b> Servir/);
  assert.match(body, /Los consejos y los valores nutricionales/);
  assert.match(
    body,
    /¡Guarda esta receta y muchas más en la app!<\/p>\s*<div class="stores">/,
  );
  assert.equal(body.match(/class="stores"/g).length, 1);
});

test("data from before migration 059 still renders", async () => {
  const { res } = await get(
    "/p/abc",
    Response.json({
      title: "X",
      hasPhoto: false,
      recipe: { servings: 1, step_count: 2, ingredients: [] },
    }),
  );
  assert.equal(res.headers.get("cache-control"), "public, max-age=60");
});

test("tags and origin match the app", () => {
  assert.deepEqual(tagLabels(["mi tag", "healthy", "postre", "dessert"]), [
    "postre",
    "saludable",
    "mi tag",
  ]);
  const origin = (c, p, l) =>
    originLabel({
      origin_community: c,
      origin_province: p,
      origin_locality: l,
    });
  assert.equal(origin("CL", "SA", "La Alberca"), "La Alberca · Salamanca, Castilla y León");
  assert.equal(origin("AS", "O"), "Asturias");
  assert.equal(origin(null), null);
});

test("ingredient labels match the app", () => {
  const label = (name, quantity, unit, is_to_taste) =>
    ingredientLabel({ name, quantity, unit, is_to_taste });
  assert.equal(label("Ajo", 2, "diente"), "2 dientes de ajo");
  assert.equal(label("Ajo", 1, "dientes"), "1 diente de ajo");
  assert.equal(label("Huevo", 3, "unidad"), "3 unidades de huevo");
  assert.equal(label("Leche", 0.5, "l"), "0.5l de leche");
  assert.equal(label("Sal", null, null, true), "sal al gusto");
  assert.equal(label("Perejil", null, "rama"), "perejil");
});

test("units and tags named like Object.prototype members stay as typed", () => {
  for (const word of ["constructor", "toString", "__proto__"]) {
    assert.equal(
      ingredientLabel({ name: "Ajo", quantity: 2, unit: word }),
      `2 ${word} de ajo`,
    );
    assert.deepEqual(tagLabels([word]), [word]);
  }
});

test("without a photo it uses the logo", async () => {
  const { body } = await get(
    "/h/ABC123",
    Response.json({ title: "Casa", hasPhoto: false }),
  );
  assert.match(body, /og:image" content="[^"]+\/share-logo\.png"/);
  assert.match(body, /Invitación a un hogar/);
});

test("expired or revoked link: 404 page", async () => {
  const { res, body } = await get("/r/x", new Response("", { status: 404 }));
  assert.equal(res.status, 404);
  assert.match(body, /Enlace no disponible/);
});

test("backend failure: generic page, not cached", async () => {
  const { res, body } = await get("/r/x", new Error("down"));
  assert.equal(res.status, 200);
  assert.equal(res.headers.get("cache-control"), "no-store");
  assert.match(body, /<h1>Böl<\/h1>/);
});

test("unknown paths go to Hosting without calling the backend", async () => {
  const { res, calls } = await get("/otra", Response.json({}));
  assert.equal(res.status, 302);
  assert.equal(calls.length, 0);
});
