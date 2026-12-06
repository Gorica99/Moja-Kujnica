-- Moja kujnica: baza za naloge, recepte i sačuvane recepte.
-- Pokreni ceo fajl jednom u Supabase: SQL Editor → New query → Run.

-- Profili: ime koje drugi vide uz recepte.
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  created_at timestamptz not null default now()
);

-- Profil se pravi sam kad se neko registruje.
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, name)
  values (new.id, left(coalesce(nullif(trim(new.raw_user_meta_data->>'name'), ''), 'Kuvar'), 40));
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Pomoćna funkcija za pretragu (mala slova, bez kvačica).
create function public.mk_search(n text, i text[]) returns text
language sql immutable as $$
  select translate(lower(n || ' ' || array_to_string(i, ' ')), 'čćžšđ', 'cczsd')
$$;

create table public.recipes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references public.profiles on delete cascade,
  chapter text not null check (chapter in ('dorucak', 'rucak', 'vecera', 'slatko')),
  name text not null check (char_length(name) between 1 and 80),
  time text not null default '' check (char_length(time) <= 20),
  level text not null default '' check (char_length(level) <= 20),
  servings int not null default 4 check (servings between 1 and 99),
  intro text not null default '' check (char_length(intro) <= 300),
  ingredients text[] not null check (cardinality(ingredients) between 1 and 40),
  steps text[] not null check (cardinality(steps) between 1 and 40),
  tip text not null default '' check (char_length(tip) <= 200),
  image_path text check (image_path is null or image_path like (user_id::text || '/%')),
  search text generated always as (public.mk_search(name, ingredients)) stored,
  created_at timestamptz not null default now()
);
create index recipes_user_idx on public.recipes (user_id);

-- Sačuvani recepti: ključ je id recepta.
create table public.saved (
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  recipe_key text not null check (recipe_key ~ '^[a-z0-9-]{1,64}$'),
  created_at timestamptz not null default now(),
  primary key (user_id, recipe_key)
);

-- Pravila pristupa.
alter table public.profiles enable row level security;
alter table public.recipes enable row level security;
alter table public.saved enable row level security;

create policy "profili su javni" on public.profiles for select using (true);
create policy "svoj profil menjam" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "recepti su javni" on public.recipes for select using (true);
create policy "dodajem svoje recepte" on public.recipes for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "menjam svoje recepte" on public.recipes for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "brišem svoje recepte" on public.recipes for delete to authenticated
  using (user_id = (select auth.uid()));

create policy "vidim svoje sačuvane" on public.saved for select to authenticated
  using (user_id = (select auth.uid()));
create policy "čuvam za sebe" on public.saved for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "uklanjam svoje sačuvane" on public.saved for delete to authenticated
  using (user_id = (select auth.uid()));

-- Slike recepata: javne za čitanje, svako upisuje samo u svoj folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('slike', 'slike', true, 2097152, array['image/jpeg']);

create policy "otpremam svoje slike" on storage.objects for insert to authenticated
  with check (bucket_id = 'slike' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "vidim svoje slike" on storage.objects for select to authenticated
  using (bucket_id = 'slike' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "brišem svoje slike" on storage.objects for delete to authenticated
  using (bucket_id = 'slike' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Fotografije poglavlja: svaki korisnik može da postavi svoju za svako poglavlje.
create table public.book_photos (
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  slot text not null check (slot in ('dorucak', 'rucak', 'vecera', 'slatko')),
  value text not null check (value like (user_id::text || '/book-%')),
  primary key (user_id, slot)
);
alter table public.book_photos enable row level security;
create policy "vidim svoje fotografije" on public.book_photos for select to authenticated
  using (user_id = (select auth.uid()));
create policy "dodajem svoje fotografije" on public.book_photos for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "menjam svoje fotografije" on public.book_photos for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "uklanjam svoje fotografije" on public.book_photos for delete to authenticated
  using (user_id = (select auth.uid()));

-- Naslovna strana: naziv knjige, boja korica i slika (ilustracija, avatar ili fotografija).
create table public.book_settings (
  user_id uuid primary key default auth.uid() references auth.users on delete cascade,
  title text not null default '' check (char_length(title) <= 30),
  theme int not null default 0 check (theme between 0 and 5),
  cover text not null default 'default'
    check (cover in ('default', 'avatar') or cover like (user_id::text || '/book-cover-%')),
  avatar text not null default '' check (avatar ~ '^([a-z][0-9]{1,2}){0,12}$')
);
alter table public.book_settings enable row level security;
create policy "vidim svoju naslovnu" on public.book_settings for select to authenticated
  using (user_id = (select auth.uid()));
create policy "pravim svoju naslovnu" on public.book_settings for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "menjam svoju naslovnu" on public.book_settings for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "brišem svoju naslovnu" on public.book_settings for delete to authenticated
  using (user_id = (select auth.uid()));

-- Pristup za aplikaciju (novi Supabase projekti ga ne daju sami).
-- Ko sme da vidi i menja koje redove i dalje određuju pravila iznad.
grant usage on schema public to anon, authenticated;
grant execute on function public.mk_search(text, text[]) to anon, authenticated;
grant select on public.profiles, public.recipes to anon, authenticated;
grant update on public.profiles to authenticated;
grant insert, update, delete on public.recipes to authenticated;
grant select, insert, delete on public.saved to authenticated;
grant select, insert, update, delete on public.book_photos, public.book_settings to authenticated;
