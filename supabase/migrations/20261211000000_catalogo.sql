-- PERFUMÉDIA — catálogo + coleção (Fase 1)
-- Fonte inicial de notas: Scento Perfume API (gratuita, sem chave).
-- Os perfumes entram no banco SOB DEMANDA (quando alguém busca ou abre),
-- nunca por cópia em massa: os termos da Scento proíbem copiar o catálogo inteiro.

create extension if not exists pg_trgm;

-- CACHE BRUTO DAS RESPOSTAS DA API ---------------------------------------
create table if not exists api_cache (
  key        text primary key,          -- caminho + query da chamada
  body       jsonb not null,
  fetched_at timestamptz not null default now()
);

-- CATÁLOGO -----------------------------------------------------------------
create table if not exists brands (
  id      uuid primary key default gen_random_uuid(),
  name    text not null,
  slug    text not null unique,
  country text,
  segment text check (segment in ('designer','niche','arabic','national','indie'))
);

create table if not exists notes (
  id      serial primary key,
  name_en text not null unique,
  name_pt text,                          -- tradução feita por você depois
  family  text
);

create table if not exists perfumes (
  id            uuid primary key default gen_random_uuid(),
  brand_id      uuid references brands(id),
  name          text not null,
  slug          text not null unique,
  concentration text,
  launch_year   smallint,
  perfumers     text[] default '{}',
  family        text,
  subfamily     text,
  seasons       text[] default '{}',
  day_night     text[] default '{}',
  character     text[] default '{}',
  lede          text,                    -- frase-resumo da fonte
  bottle_url    text,                    -- foto: preencher depois com fonte autorizada
  source        text not null default 'scento',
  source_id     text not null,
  source_url    text,
  source_cite   text,
  raw           jsonb,                   -- resposta original, para remapear campos
  fetched_at    timestamptz default now(),
  popularity    real default 0,
  unique (source, source_id)
);
create index if not exists perfumes_name_trgm on perfumes using gin (name gin_trgm_ops);

create table if not exists perfume_notes (
  perfume_id uuid references perfumes(id) on delete cascade,
  note_id    int  references notes(id),
  layer      text check (layer in ('top','heart','base','single')),
  position   smallint default 0,
  primary key (perfume_id, note_id, layer)
);

-- USUÁRIOS ----------------------------------------------------------------
create table if not exists profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  username    text unique,
  display_name text,
  bio         text,
  avatar_url  text,
  collection_visibility text not null default 'friends'
    check (collection_visibility in ('public','friends','private')),
  quiz_answers jsonb
);

create table if not exists friendships (
  requester uuid references profiles(id) on delete cascade,
  addressee uuid references profiles(id) on delete cascade,
  status    text not null default 'pending' check (status in ('pending','accepted','blocked')),
  primary key (requester, addressee)
);

create table if not exists collection_items (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references profiles(id) on delete cascade,
  perfume_id uuid not null references perfumes(id),
  status     text not null check (status in ('owned','wishlist','had')),
  format     text check (format in ('full','decant','sample')),
  size_ml    numeric,
  acquired_on date,
  price_paid_brl numeric,
  personal_rating smallint check (personal_rating between 1 and 10),
  is_favorite boolean not null default false,
  user_photo_path text,                  -- foto do próprio frasco (Storage)
  notes      text,
  created_at timestamptz not null default now(),
  unique (user_id, perfume_id, format)
);

create table if not exists reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  perfume_id uuid not null references perfumes(id) on delete cascade,
  scent smallint, longevity smallint, projection smallint,
  versatility smallint, value smallint, overall smallint,
  body text,
  created_at timestamptz not null default now(),
  unique (user_id, perfume_id)
);

-- Cria o perfil quando alguém se cadastra
create or replace function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, display_name) values (new.id, coalesce(new.raw_user_meta_data->>'name', 'Colecionador'))
  on conflict do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function handle_new_user();

-- Quem pode ver a coleção de quem
create or replace function can_view_collection(owner uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select owner = auth.uid()
    or exists (select 1 from profiles p where p.id = owner and p.collection_visibility = 'public')
    or exists (
      select 1 from profiles p
      join friendships f on f.status = 'accepted'
        and ((f.requester = owner and f.addressee = auth.uid()) or (f.addressee = owner and f.requester = auth.uid()))
      where p.id = owner and p.collection_visibility = 'friends');
$$;

-- RLS ------------------------------------------------------------------------
alter table api_cache        enable row level security;  -- só a Edge Function (service role) usa
alter table brands           enable row level security;
alter table notes            enable row level security;
alter table perfumes         enable row level security;
alter table perfume_notes    enable row level security;
alter table profiles         enable row level security;
alter table friendships      enable row level security;
alter table collection_items enable row level security;
alter table reviews          enable row level security;

create policy "catalogo leitura" on brands        for select using (true);
create policy "catalogo leitura" on notes         for select using (true);
create policy "catalogo leitura" on perfumes      for select using (true);
create policy "catalogo leitura" on perfume_notes for select using (true);

create policy "perfis leitura"  on profiles for select using (auth.role() = 'authenticated');
create policy "perfil proprio"  on profiles for update using (id = auth.uid());

create policy "amizade ver"     on friendships for select using (auth.uid() in (requester, addressee));
create policy "amizade pedir"   on friendships for insert with check (requester = auth.uid());
create policy "amizade responder" on friendships for update using (addressee = auth.uid());
create policy "amizade desfazer"  on friendships for delete using (auth.uid() in (requester, addressee));

create policy "colecao ver"     on collection_items for select using (can_view_collection(user_id));
create policy "colecao criar"   on collection_items for insert with check (user_id = auth.uid());
create policy "colecao editar"  on collection_items for update using (user_id = auth.uid());
create policy "colecao apagar"  on collection_items for delete using (user_id = auth.uid());

create policy "reviews ver"     on reviews for select using (true);
create policy "reviews criar"   on reviews for insert with check (user_id = auth.uid());
create policy "reviews editar"  on reviews for update using (user_id = auth.uid());
create policy "reviews apagar"  on reviews for delete using (user_id = auth.uid());

-- Comparar coleções (respeita a privacidade do amigo)
create or replace function compare_collections(other uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  with me as (select perfume_id from collection_items where user_id = auth.uid() and status = 'owned'),
       them as (select perfume_id from collection_items
                where user_id = other and status = 'owned' and can_view_collection(other))
  select jsonb_build_object(
    'both',       coalesce((select jsonb_agg(perfume_id) from me where perfume_id in (select perfume_id from them)), '[]'),
    'only_me',    coalesce((select jsonb_agg(perfume_id) from me where perfume_id not in (select perfume_id from them)), '[]'),
    'only_them',  coalesce((select jsonb_agg(perfume_id) from them where perfume_id not in (select perfume_id from me)), '[]'),
    'count_me',   (select count(*) from me),
    'count_them', (select count(*) from them));
$$;
