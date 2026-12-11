-- PERFUMÉDIA — LGPD: registro de consentimento e exportação dos dados do titular

alter table profiles add column if not exists terms_version      text;
alter table profiles add column if not exists terms_accepted_at  timestamptz;
alter table profiles add column if not exists created_at         timestamptz not null default now();

-- O consentimento é enviado no cadastro (metadados do usuário) e gravado no perfil.
create or replace function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, display_name, terms_version, terms_accepted_at)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'name', 'Colecionador'),
    new.raw_user_meta_data->>'terms_version',
    case when new.raw_user_meta_data ? 'terms_version' then now() end
  )
  on conflict (id) do nothing;
  return new;
end $$;

-- Art. 18 da LGPD: o titular pode pedir uma cópia dos seus dados.
create or replace function export_my_data() returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'gerado_em', now(),
    'conta', (select jsonb_build_object('id', u.id, 'email', u.email, 'criada_em', u.created_at, 'ultimo_login', u.last_sign_in_at)
              from auth.users u where u.id = auth.uid()),
    'perfil', (select to_jsonb(p) from profiles p where p.id = auth.uid()),
    'colecao', coalesce((select jsonb_agg(jsonb_build_object(
                  'perfume', pf.name, 'status', c.status, 'formato', c.format, 'ml', c.size_ml,
                  'data_aquisicao', c.acquired_on, 'preco_pago', c.price_paid_brl, 'nota', c.personal_rating,
                  'favorito', c.is_favorite, 'observacoes', c.notes, 'criado_em', c.created_at))
                from collection_items c join perfumes pf on pf.id = c.perfume_id where c.user_id = auth.uid()), '[]'),
    'avaliacoes', coalesce((select jsonb_agg(to_jsonb(r) - 'user_id') from reviews r where r.user_id = auth.uid()), '[]'),
    'amizades', coalesce((select jsonb_agg(to_jsonb(f)) from friendships f where auth.uid() in (f.requester, f.addressee)), '[]')
  )
  where auth.uid() is not null;
$$;
revoke all on function export_my_data() from public, anon;
grant execute on function export_my_data() to authenticated;
