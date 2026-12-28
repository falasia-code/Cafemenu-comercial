-- CafeMenu commercial MVP database schema
create extension if not exists pgcrypto;

create table if not exists public.cafes (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text default '',
  address text default '',
  phone text default '',
  hours text default '',
  logo_url text,
  primary_color text not null default '#315b4d',
  accent_color text not null default '#c99b55',
  background_color text not null default '#f7f6f1',
  font_family text not null default 'DM Sans',
  layout text not null default 'grid',
  published boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.cafe_members (
  cafe_id uuid not null references public.cafes(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'owner' check (role in ('owner','manager')),
  created_at timestamptz not null default now(),
  primary key (cafe_id,user_id)
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  cafe_id uuid not null references public.cafes(id) on delete cascade,
  name text not null,
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  unique(cafe_id,name)
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  cafe_id uuid not null references public.cafes(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  description text default '',
  price numeric(12,2) not null check (price >= 0),
  photo_url text,
  available boolean not null default true,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists products_cafe_idx on public.products(cafe_id);
create index if not exists categories_cafe_idx on public.categories(cafe_id);
create index if not exists cafe_members_user_idx on public.cafe_members(user_id);

alter table public.cafes enable row level security;
alter table public.cafe_members enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;

-- Membership helper: avoids repeating joins in policies.
create or replace function public.is_cafe_member(target_cafe uuid)
returns boolean language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.cafe_members m where m.cafe_id=target_cafe and m.user_id=auth.uid()); $$;

-- Public may read published café profiles; owners/managers may read their own café.
create policy "public read published cafes" on public.cafes for select using (published = true or public.is_cafe_member(id));
create policy "members update own cafe" on public.cafes for update using (public.is_cafe_member(id)) with check (public.is_cafe_member(id));

create policy "members read memberships" on public.cafe_members for select using (user_id=auth.uid() or public.is_cafe_member(cafe_id));
create policy "members read categories" on public.categories for select using (exists(select 1 from public.cafes c where c.id=cafe_id and c.published=true) or public.is_cafe_member(cafe_id));
create policy "members manage categories" on public.categories for all using (public.is_cafe_member(cafe_id)) with check (public.is_cafe_member(cafe_id));
create policy "public read available products" on public.products for select using (
  (available=true and exists(select 1 from public.cafes c where c.id=cafe_id and c.published=true))
  or public.is_cafe_member(cafe_id)
);
create policy "members manage products" on public.products for all using (public.is_cafe_member(cafe_id)) with check (public.is_cafe_member(cafe_id));

-- Storage bucket for public menu images.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('menu-images','menu-images',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

create policy "public read menu images" on storage.objects for select using (bucket_id='menu-images');
create policy "café members upload images" on storage.objects for insert to authenticated
with check (bucket_id='menu-images' and public.is_cafe_member(((storage.foldername(name))[1])::uuid));
create policy "café members update images" on storage.objects for update to authenticated
using (bucket_id='menu-images' and public.is_cafe_member(((storage.foldername(name))[1])::uuid))
with check (bucket_id='menu-images' and public.is_cafe_member(((storage.foldername(name))[1])::uuid));
create policy "café members delete images" on storage.objects for delete to authenticated
using (bucket_id='menu-images' and public.is_cafe_member(((storage.foldername(name))[1])::uuid));

-- IMPORTANT: Create the first café and its cafe_members row from the Supabase SQL editor
-- after creating the owner account. Example:
-- insert into public.cafes (name,slug) values ('Demo Cafe','demo-cafe') returning id;
-- insert into public.cafe_members (cafe_id,user_id,role)
-- values ('CAFE_UUID','AUTH_USER_UUID','owner');
