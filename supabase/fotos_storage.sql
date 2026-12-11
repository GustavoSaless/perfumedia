-- Rode UMA vez no Supabase: SQL Editor → New query → cole e execute.
-- (Fica fora das migrations porque o banco não deixa a migration alterar o schema storage.)

-- Bucket privado para as fotos dos frascos dos usuários
insert into storage.buckets (id, name, public) values ('bottle-photos', 'bottle-photos', false)
on conflict (id) do nothing;
create policy "fotos proprias ler" on storage.objects for select
  using (bucket_id = 'bottle-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "fotos proprias enviar" on storage.objects for insert
  with check (bucket_id = 'bottle-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "fotos proprias apagar" on storage.objects for delete
  using (bucket_id = 'bottle-photos' and (storage.foldername(name))[1] = auth.uid()::text);
