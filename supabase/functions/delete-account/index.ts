// PERFUMÉDIA — Edge Function "delete-account"
// Exclui a conta de quem está logado (LGPD, art. 18, VI).
// Apagar o usuário do Auth apaga em cascata: perfil, coleção, avaliações e amizades.
// As fotos do bucket "bottle-photos" são removidas antes.

import { createClient } from "jsr:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "use POST" }, 405);

  const url = Deno.env.get("SUPABASE_URL")!;
  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  const { data: { user }, error } = await admin.auth.getUser(jwt);
  if (error || !user) return json({ error: "não autenticado" }, 401);

  const body = await req.json().catch(() => ({}));
  if (body?.confirm !== "EXCLUIR") return json({ error: "confirmação ausente" }, 400);

  // Fotos do usuário (o bucket pode ainda não existir; nesse caso, segue)
  const { data: files } = await admin.storage.from("bottle-photos").list(user.id, { limit: 1000 });
  if (files?.length) await admin.storage.from("bottle-photos").remove(files.map((f) => `${user.id}/${f.name}`));

  const { error: delErr } = await admin.auth.admin.deleteUser(user.id);
  if (delErr) return json({ error: "não foi possível excluir agora" }, 500);
  return json({ ok: true });
});
