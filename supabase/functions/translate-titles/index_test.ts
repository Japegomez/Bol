// Behavioural tests for translate-titles with a fake Supabase client and a
// stubbed Google Translation API. Run: deno test --allow-env --allow-read \
//   --import-map=<map mapping jsr:@supabase/supabase-js@2 to a stub> (see below)
// The fake client is injected by stubbing globalThis.fetch for the Supabase
// REST/auth endpoints, so no network is used.
import { clientIpFromRequest } from "../_shared/ai_quota.ts";

function assertEq<T>(a: T, b: T, msg: string) {
  if (a !== b) throw new Error(`${msg}: expected ${b}, got ${a}`);
}

Deno.test("clientIpFromRequest ignores spoofed left-most XFF hop", () => {
  const spoof = new Request("http://x", {
    headers: { "x-forwarded-for": "1.2.3.4, 203.0.113.9" },
  });
  assertEq(clientIpFromRequest(spoof), "203.0.113.9", "right-most hop");
  const cf = new Request("http://x", {
    headers: { "cf-connecting-ip": "198.51.100.7", "x-forwarded-for": "1.1.1.1" },
  });
  assertEq(clientIpFromRequest(cf), "198.51.100.7", "cf header wins");
  assertEq(clientIpFromRequest(new Request("http://x")), null, "none");

  const spoofRealIp = new Request("http://x", {
    headers: {
      "x-real-ip": "1.2.3.4",
      "x-forwarded-for": "1.2.3.4, 203.0.113.9",
    },
  });
  assertEq(
    clientIpFromRequest(spoofRealIp),
    "203.0.113.9",
    "ignore x-real-ip when XFF present",
  );

  const onlyRealIp = new Request("http://x", {
    headers: { "x-real-ip": "1.2.3.4" },
  });
  assertEq(clientIpFromRequest(onlyRealIp), null, "x-real-ip alone ignored");
});

type Handler = (req: Request) => Promise<Response>;

let cachedHandler: Handler | undefined;
async function loadHandler(): Promise<Handler> {
  if (cachedHandler) return cachedHandler;
  Deno.env.set("GOOGLE_API_KEY", "dummy");
  Deno.env.set("SUPABASE_URL", "http://supabase.test");
  Deno.env.set("SUPABASE_ANON_KEY", "anon");
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "service");
  let handler: Handler | undefined;
  // deno-lint-ignore no-explicit-any
  (Deno as any).serve = (h: Handler) => {
    handler = h;
    return {};
  };
  await import("./index.ts");
  cachedHandler = handler!;
  return cachedHandler;
}

const calls: string[] = [];
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), {
    status: s,
    headers: { "Content-Type": "application/json" },
  });

function stubFetch(
  opts: { authed: boolean; titles: string[]; quotaOk?: boolean },
) {
  calls.length = 0;
  globalThis.fetch = ((input: Request | URL | string, init?: RequestInit) => {
    const url = typeof input === "string" ? input : input instanceof URL ? input.href : input.url;
    calls.push(url);
    if (url.includes("/auth/v1/user")) {
      return Promise.resolve(
        opts.authed ? json({ id: "u1", aud: "authenticated", email: "a@b.c" }) : json({ msg: "bad jwt" }, 401),
      );
    }
    if (url.includes("/rest/v1/recipes")) {
      return Promise.resolve(
        json(opts.titles.map((t, i) => ({ id: `r${i}`, title: t, source_lang: "es" }))),
      );
    }
    if (url.includes("recipe_title_translations")) return Promise.resolve(json([]));
    if (url.includes("translation.googleapis.com")) {
      const q = JSON.parse(String(init?.body)).q as string[];
      return Promise.resolve(json({ data: { translations: q.map((t) => ({ translatedText: `T:${t}` })) } }));
    }
    if (url.includes("check_and_increment_ai_usage")) {
      return Promise.resolve(
        json([opts.quotaOk === false
          ? { allowed: false, reason: "daily_limit_reached" }
          : { allowed: true, reason: null }]),
      );
    }
    return Promise.resolve(json([]));
  }) as typeof fetch;
}

const body = (ids: string[]) =>
  JSON.stringify({ recipe_ids: ids, target_lang: "en" });
const req = (b: string) =>
  new Request("http://fn", {
    method: "POST",
    headers: { Authorization: "Bearer fake.jwt.token" },
    body: b,
  });

Deno.test("translate-titles: invalid JWT -> 401, Google never called", async () => {
  const h = await loadHandler();
  stubFetch({ authed: false, titles: ["a"] });
  const res = await h(req(body(["r0"])));
  assertEq(res.status, 401, "status");
  assertEq(calls.some((u) => u.includes("googleapis")), false, "no google call");
});

Deno.test("translate-titles: oversized titles -> 413, Google never called", async () => {
  const h = await loadHandler();
  stubFetch({ authed: true, titles: ["x".repeat(10_001)] });
  const res = await h(req(body(["r0"])));
  assertEq(res.status, 413, "status");
  assertEq(calls.some((u) => u.includes("googleapis")), false, "no google call");
});

Deno.test("translate-titles: authed normal request reaches Google", async () => {
  const h = await loadHandler();
  stubFetch({ authed: true, titles: ["hola"] });
  const res = await h(req(body(["r0"])));
  const text = await res.text();
  if (res.status !== 200) throw new Error(`status ${res.status}: ${text}`);
  assertEq(calls.some((u) => u.includes("googleapis")), true, "google called");
});

Deno.test("translate-titles: quota denied -> 429, Google never called", async () => {
  const h = await loadHandler();
  stubFetch({ authed: true, titles: ["hola"], quotaOk: false });
  const res = await h(req(body(["r0"])));
  assertEq(res.status, 429, "status");
  assertEq(calls.some((u) => u.includes("googleapis")), false, "no google call");
});
