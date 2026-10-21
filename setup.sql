-- Whose Feet Are The-Zheees?!  ·  database setup
-- Paste this whole file into Supabase > SQL Editor > New query, then press Run.
-- Safe to run more than once.

-- 1. Tables ---------------------------------------------------------------

create table if not exists public.people (
  id text primary key,
  name text not null check (char_length(name) between 1 and 40),
  sort integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.feet (
  id text primary key,
  owner text references public.people(id) on delete set null,
  kind text not null default 'test' check (kind in ('test', 'photo')),
  seed bigint not null default 1,
  caption text not null default '' check (char_length(caption) <= 90),
  photo_path text,
  sort integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.votes (
  player_id uuid not null,
  player_name text not null check (char_length(player_name) between 1 and 40),
  player_person text,
  foot_id text not null references public.feet(id) on delete cascade,
  score integer not null check (score between 1 and 10),
  guess text not null check (char_length(guess) <= 40),
  created_at timestamptz not null default now(),
  primary key (player_id, foot_id)
);

create table if not exists public.hosts (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

-- 2. Host helpers (the first account to log in on the site becomes the host)

create or replace function public.is_host() returns boolean
language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.hosts where user_id = auth.uid()) $$;

create or replace function public.claim_host() returns boolean
language plpgsql security definer set search_path = public
as $$
begin
  if auth.uid() is null then return false; end if;
  if exists (select 1 from public.hosts where user_id = auth.uid()) then return true; end if;
  if exists (select 1 from public.hosts) then return false; end if;
  insert into public.hosts (user_id) values (auth.uid());
  return true;
end $$;

revoke all on function public.claim_host() from public, anon;
grant execute on function public.claim_host() to authenticated;
grant execute on function public.is_host() to anon, authenticated;

-- 3. Who can read and write what -------------------------------------------

alter table public.people enable row level security;
alter table public.feet enable row level security;
alter table public.votes enable row level security;
alter table public.hosts enable row level security;

grant usage on schema public to anon, authenticated;
grant select on public.people, public.feet, public.votes to anon, authenticated;
grant insert on public.votes to anon, authenticated;
grant insert, update, delete on public.people, public.feet to authenticated;
grant delete on public.votes to authenticated;
revoke all on public.hosts from anon, authenticated;

drop policy if exists "Everyone can see people" on public.people;
create policy "Everyone can see people" on public.people for select using (true);
drop policy if exists "Host manages people" on public.people;
create policy "Host manages people" on public.people for all to authenticated
  using (public.is_host()) with check (public.is_host());

drop policy if exists "Everyone can see feet" on public.feet;
create policy "Everyone can see feet" on public.feet for select using (true);
drop policy if exists "Host manages feet" on public.feet;
create policy "Host manages feet" on public.feet for all to authenticated
  using (public.is_host()) with check (public.is_host());

drop policy if exists "Everyone can see votes" on public.votes;
create policy "Everyone can see votes" on public.votes for select using (true);
drop policy if exists "Anyone can vote" on public.votes;
create policy "Anyone can vote" on public.votes for insert to anon, authenticated with check (true);
drop policy if exists "Host can clear votes" on public.votes;
create policy "Host can clear votes" on public.votes for delete to authenticated using (public.is_host());

-- 4. Photo storage (public to view, only the host can upload) ---------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('feet', 'feet', true, 3145728, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = true;

drop policy if exists "Host lists feet photos" on storage.objects;
create policy "Host lists feet photos" on storage.objects for select to authenticated
  using (bucket_id = 'feet' and public.is_host());
drop policy if exists "Host uploads feet photos" on storage.objects;
create policy "Host uploads feet photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'feet' and public.is_host());
drop policy if exists "Host updates feet photos" on storage.objects;
create policy "Host updates feet photos" on storage.objects for update to authenticated
  using (bucket_id = 'feet' and public.is_host());
drop policy if exists "Host deletes feet photos" on storage.objects;
create policy "Host deletes feet photos" on storage.objects for delete to authenticated
  using (bucket_id = 'feet' and public.is_host());

-- 5. Live leaderboard updates ----------------------------------------------

do $$
begin
  alter publication supabase_realtime add table public.votes;
exception
  when duplicate_object then null;
  when undefined_object then null;
end $$;

-- 6. Test data (remove it later from FOOT CONTROL > Settings) ---------------

insert into public.people (id, name, sort) values
  ('p1', 'Test Tina', 1), ('p2', 'Test Terry', 2), ('p3', 'Test Trev', 3),
  ('p4', 'Test Tash', 4), ('p5', 'Test Tom', 5), ('p6', 'Test Tilly', 6)
on conflict (id) do nothing;

insert into public.feet (id, owner, kind, seed, caption, sort) values
  ('f01', 'p3', 'test', 9000,   'Spotted at Glastonbury ''97', 1),
  ('f02', 'p1', 'test', 20485,  'Fresh from a Spice Girls concert', 2),
  ('f03', 'p5', 'test', 33308,  'Allegedly walked 500 miles', 3),
  ('f04', 'p2', 'test', 41997,  'Survived the Macarena, barely', 4),
  ('f05', 'p6', 'test', 57226,  'Pedicure by a Tamagotchi', 5),
  ('f06', 'p4', 'test', 60017,  'Kicked off at a sleepover, 1998', 6),
  ('f07', 'p1', 'test', 71172,  'Rollerblade veteran', 7),
  ('f08', 'p3', 'test', 84421,  'Stepped on a Lego in 1996, still healing', 8),
  ('f09', 'p2', 'test', 90902,  'Wore Heelys to a wedding', 9),
  ('f10', 'p6', 'test', 102549, 'Smells like teen spirit', 10),
  ('f11', 'p4', 'test', 118216, 'Has never worn socks with sandals (lies)', 11),
  ('f12', 'p5', 'test', 127781, 'Dial-up speed, broadband toes', 12)
on conflict (id) do nothing;
