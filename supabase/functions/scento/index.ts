// PERFUMÉDIA — Edge Function "scento"
// Intermediário entre o app e a Scento Perfume API (https://www.scento.com/developers/perfume-api).
// - O app nunca chama a Scento direto: tudo passa por aqui, com cache no Postgres.
// - Cada perfume aberto é salvo no catálogo próprio (sob demanda, não em massa).
// - A documentação da Scento não descreve os campos de "detail"; os leitores abaixo
//   aceitam vários formatos e a resposta original fica em perfumes.raw para remapear.

import { createClient } from "jsr:@supabase/supabase-js@2";

const BASE = "https://www.scento.com/api/perfume/v1";
const TTL_HOURS = 24 * 7; // respostas valem 7 dias no cache
const MIN_GAP_MS = 250;   // no máximo ~4 chamadas/s à Scento por instância
const OCCASIONS = new Set(["office","date-night","night-out","everyday","summer-days","cold-weather","workout","wedding","weekend","first-impressions","long-lasting","under-the-radar","gym","sport"]);

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

type Req = {
  action: "search" | "perfume" | "neighbours" | "occasion" | "match";
  q?: string; perfume?: string; occasion?: string; materials?: string[];
  gender_lean?: "feminine" | "masculine" | "shared"; same_house?: boolean; continuation?: string;
};

function buildPath(r: Req): string {
  const p = new URLSearchParams();
  const clean = (s = "") => s.trim().slice(0, 120);
  switch (r.action) {
    case "search":
      if (!clean(r.q)) throw new Error("q obrigatório");
      p.set("q", clean(r.q)); p.set("kind", "perfume");
      if (r.continuation) p.set("continuation", r.continuation);
      return `/search?${p}`;
    case "perfume":
      if (!clean(r.perfume)) throw new Error("perfume obrigatório");
      return `/perfumes/${encodeURIComponent(clean(r.perfume))}`;
    case "neighbours":
      if (!clean(r.perfume)) throw new Error("perfume obrigatório");
      if (r.same_house) p.set("same_house", "true");
      if (r.continuation) p.set("continuation", r.continuation);
      return `/perfumes/${encodeURIComponent(clean(r.perfume))}/neighbours${p.size ? "?" + p : ""}`;
    case "occasion":
      if (!r.occasion || !OCCASIONS.has(r.occasion)) throw new Error("ocasião inválida");
      if (r.gender_lean) p.set("gender_lean", r.gender_lean);
      return `/edits/${r.occasion}${p.size ? "?" + p : ""}`;
    case "match": {
      const m = (r.materials ?? []).map((x) => clean(x)).filter(Boolean).slice(0, 4);
      if (!m.length) throw new Error("materials obrigatório");
      p.set("materials", m.join(","));
      if (r.continuation) p.set("continuation", r.continuation);
      return `/materials/match?${p}`;
    }
    default:
      throw new Error("ação desconhecida");
  }
}

let lastCall = 0;
async function scento(path: string) {
  const { data: hit } = await db.from("api_cache").select("body, fetched_at").eq("key", path).maybeSingle();
  if (hit && Date.now() - new Date(hit.fetched_at).getTime() < TTL_HOURS * 3600e3) return { body: hit.body, cached: true };

  const wait = lastCall + MIN_GAP_MS - Date.now();
  if (wait > 0) await new Promise((r) => setTimeout(r, wait));
  lastCall = Date.now();

  const res = await fetch(BASE + path, { headers: { Accept: "application/json", "User-Agent": "PERFUMEDIA/0.1 (app de coleção de perfumes)" } });
  const body = await res.json().catch(() => null);
  if (!res.ok || !body) {
    if (hit) return { body: hit.body, cached: true, stale: true }; // Scento fora do ar: usa o cache vencido
    throw new Error(body?.error?.message ?? `Scento respondeu ${res.status}`);
  }
  await db.from("api_cache").upsert({ key: path, body, fetched_at: new Date().toISOString() });
  return { body, cached: false };
}

// ---------- leitores tolerantes ----------
// deno-lint-ignore no-explicit-any
type Any = any;
const str = (v: Any): string | null =>
  typeof v === "string" ? v : typeof v?.name === "string" ? v.name : typeof v?.label === "string" ? v.label : null;
const list = (v: Any): string[] =>
  Array.isArray(v) ? v.map(str).filter((x): x is string => !!x)
  : typeof v === "string" ? v.split(/,\s*/).filter(Boolean) : [];
const first = (o: Any, keys: string[]) => { for (const k of keys) if (o?.[k] != null) return o[k]; return null; };
const slugify = (s: string) => s.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
const slugFromUrl = (u?: string | null) => (u ? u.split("?")[0].split("/").filter(Boolean).pop() ?? null : null);

function readPyramid(d: Any) {
  const pyr = first(d, ["pyramid", "notes", "note_pyramid"]) ?? {};
  if (Array.isArray(pyr)) {
    const out = { top: [] as string[], heart: [] as string[], base: [] as string[] };
    for (const t of pyr) {
      const tier = String(first(t, ["tier", "layer", "level"]) ?? "").toLowerCase();
      const names = list(first(t, ["materials", "notes", "items"]) ?? t);
      if (tier.startsWith("top")) out.top.push(...names);
      else if (tier.startsWith("heart") || tier.startsWith("middle")) out.heart.push(...names);
      else if (tier.startsWith("base")) out.base.push(...names);
    }
    return out;
  }
  return {
    top: list(first(pyr, ["top", "top_notes", "head"])),
    heart: list(first(pyr, ["heart", "middle", "heart_notes", "middle_notes"])),
    base: list(first(pyr, ["base", "base_notes"])),
  };
}

function readPerfume(body: Any, requested: string) {
  const d = body?.detail ?? {};
  const p = d.perfume ?? d;
  const name = str(first(p, ["name", "title", "perfume"])) ?? requested;
  const house = str(first(p, ["house", "brand", "maker"]));
  const url = body?.scento_page?.url ?? null;
  return {
    name, house,
    slug: str(first(p, ["slug", "id"])) ?? slugFromUrl(url) ?? slugify(`${house ?? ""} ${name}`),
    concentration: str(first(p, ["concentration", "strength", "type"])),
    year: Number(first(p, ["year", "launch_year", "released", "release_year"])) || null,
    perfumers: list(first(p, ["perfumers", "perfumer", "noses", "nose"])),
    family: str(first(p, ["family", "scent_family"])),
    subfamily: str(first(p, ["subfamily", "sub_family"])),
    seasons: list(first(p, ["seasons", "season"])),
    dayNight: list(first(p, ["occasions_time", "time", "day_night", "wear"])),
    character: list(first(p, ["character", "facets", "accords"])),
    pyramid: readPyramid(p),
    lede: body?.lede ?? null, url, cite: body?.cite ?? "Scento Perfume API, scento.com",
  };
}

function readMatches(body: Any) {
  const d = body?.detail ?? {};
  const arr = first(d, ["matches", "neighbours", "neighbors", "perfumes", "results", "picks", "items"]) ?? [];
  return (Array.isArray(arr) ? arr : []).map((m: Any) => {
    const url = first(m, ["url", "scento_url", "link"]);
    return {
      name: str(first(m, ["name", "title", "perfume"])),
      house: str(first(m, ["house", "brand"])),
      slug: str(first(m, ["slug", "id"])) ?? slugFromUrl(url),
      shared: list(first(m, ["shared", "shared_materials", "common", "materials"])),
      why: str(first(m, ["why", "reason", "note", "lede"])),
      url,
    };
  }).filter((m: Any) => m.name);
}

// ---------- grava no catálogo próprio ----------
async function savePerfume(p: ReturnType<typeof readPerfume>, raw: Any) {
  let brandId: string | null = null;
  if (p.house) {
    const { data: b } = await db.from("brands")
      .upsert({ name: p.house, slug: slugify(p.house) }, { onConflict: "slug" }).select("id").single();
    brandId = b?.id ?? null;
  }
  const { data: row, error } = await db.from("perfumes").upsert({
    brand_id: brandId, name: p.name, slug: slugify(`${p.house ?? ""}-${p.slug}`),
    concentration: p.concentration, launch_year: p.year, perfumers: p.perfumers,
    family: p.family, subfamily: p.subfamily, seasons: p.seasons, day_night: p.dayNight,
    character: p.character, lede: p.lede, source: "scento", source_id: p.slug,
    source_url: p.url, source_cite: p.cite, raw, fetched_at: new Date().toISOString(),
  }, { onConflict: "source,source_id" }).select("id").single();
  if (error || !row) throw error ?? new Error("falha ao salvar perfume");

  await db.from("perfume_notes").delete().eq("perfume_id", row.id);
  const layers: [keyof typeof p.pyramid, string][] = [["top", "top"], ["heart", "heart"], ["base", "base"]];
  for (const [k, layer] of layers) {
    for (const [i, n] of p.pyramid[k].entries()) {
      const { data: note } = await db.from("notes").upsert({ name_en: n }, { onConflict: "name_en" }).select("id").single();
      if (note) await db.from("perfume_notes").upsert({ perfume_id: row.id, note_id: note.id, layer, position: i });
    }
  }
  return row.id as string;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "use POST" }, 405);
  try {
    const r = (await req.json()) as Req;
    const path = buildPath(r);
    const { body, cached, stale } = await scento(path);
    const meta = { cached: !!cached, stale: !!stale, cite: body?.cite ?? "Scento Perfume API, scento.com", source_url: body?.scento_page?.url ?? null };

    if (r.action === "perfume") {
      const p = readPerfume(body, r.perfume!);
      const id = await savePerfume(p, body);
      return json({ ...meta, perfume: { id, ...p } });
    }
    return json({ ...meta, lede: body?.lede ?? null, continuation: body?.continuation ?? null, items: readMatches(body) });
  } catch (e) {
    return json({ error: e instanceof Error ? e.message : String(e) }, 400);
  }
});
