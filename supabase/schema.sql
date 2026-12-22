-- Garage: database setup for Supabase.
-- Run the whole file in the Supabase dashboard under SQL Editor. It is safe to run more than once.
--
-- What the app stores:
--   public.garages      one row per signed-in user, with the whole garage as JSON
--   storage "images"    the user's pictures, each in a folder named after the user's id
--
-- The publishable key in the browser is public, so these rules are the only protection:
-- a signed-in user can read and change only their own row and their own folder, and a visitor
-- who is not signed in can do nothing.

-- MARK: The garage

create table if not exists public.garages (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  data       jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.garages enable row level security;

-- New Supabase projects do not open new tables to the API by default, so say it explicitly:
-- signed-in users get access (limited by the policies below), visitors get none.
revoke all on public.garages from anon;
grant select, insert, update, delete on public.garages to authenticated;

drop policy if exists "own garage: read" on public.garages;
create policy "own garage: read" on public.garages
  for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "own garage: insert" on public.garages;
create policy "own garage: insert" on public.garages
  for insert to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists "own garage: update" on public.garages;
create policy "own garage: update" on public.garages
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "own garage: delete" on public.garages;
create policy "own garage: delete" on public.garages
  for delete to authenticated
  using (user_id = (select auth.uid()));

-- MARK: Pictures

-- A public bucket: anyone who has a picture's address can see it, which is what the app relies on
-- (pictures are shown with plain image links). Pictures are resized by the app before upload.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('images', 'images', true, 5242880, array['image/png', 'image/jpeg', 'image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- The first folder in a picture's path must be the user's id. Uploading needs "insert".
-- Removing a picture needs "select" and "delete" (listed in Supabase's storage permissions table).
drop policy if exists "own pictures: upload" on storage.objects;
create policy "own pictures: upload" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'images' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "own pictures: read" on storage.objects;
create policy "own pictures: read" on storage.objects
  for select to authenticated
  using (bucket_id = 'images' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "own pictures: delete" on storage.objects;
create policy "own pictures: delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'images' and (storage.foldername(name))[1] = (select auth.uid())::text);
