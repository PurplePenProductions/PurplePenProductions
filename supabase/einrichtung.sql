-- PurplePenProductions: Einrichtung (darf mehrmals ausgeführt werden)

-- Wer ist Autor?
create table if not exists public.autoren (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.autoren enable row level security;

insert into public.autoren (user_id)
select id from auth.users
where email in ('lila@example.com', 'tuerkis@example.com')
on conflict do nothing;

create or replace function public.ist_autor() returns boolean
language sql security definer set search_path = '' stable
as $$ select exists (select 1 from public.autoren where user_id = auth.uid()) $$;

-- Charaktere
create table if not exists public.charaktere (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  welt text not null default '',
  geschichte text not null default '',
  status text not null default '',
  bild text,
  dokument_link text,
  erstellt_am timestamptz not null default now()
);
alter table public.charaktere enable row level security;
grant select on public.charaktere to anon, authenticated;
grant insert, update, delete on public.charaktere to authenticated;

drop policy if exists "alle lesen" on public.charaktere;
create policy "alle lesen" on public.charaktere
  for select to anon, authenticated using (true);
drop policy if exists "autoren schreiben" on public.charaktere;
create policy "autoren schreiben" on public.charaktere
  for all to authenticated using (public.ist_autor()) with check (public.ist_autor());

-- Speicherplatz für Bilder
insert into storage.buckets (id, name, public) values ('bilder', 'bilder', true)
on conflict (id) do nothing;

drop policy if exists "autoren verwalten bilder" on storage.objects;
create policy "autoren verwalten bilder" on storage.objects
  for all to authenticated
  using (bucket_id = 'bilder' and public.ist_autor())
  with check (bucket_id = 'bilder' and public.ist_autor());

-- Kontrolle: Hier sollte 2 stehen
select count(*) as anzahl_autoren from public.autoren;
