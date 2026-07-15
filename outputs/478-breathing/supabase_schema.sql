-- 478 Breathing App Supabase schema
-- No-login v1 only needs characters and character_asset_manifests for the
-- public remote catalog/CDN asset layer. profiles, entitlements, and
-- purchase_events are included for the later server-side entitlement phase.

create extension if not exists "pgcrypto";

create type character_status as enum ('active', 'hidden', 'retired');
create type entitlement_source as enum ('default_free', 'app_store_purchase', 'promotional_grant', 'subscription');
create type entitlement_status as enum ('active', 'revoked', 'expired');
create type purchase_event_status as enum ('received', 'verified', 'failed', 'revoked', 'refunded');

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  apple_user_id text unique,
  display_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.characters (
  id text primary key,
  name text not null,
  description text not null default '',
  preview_url text,
  asset_manifest_url text,
  is_default boolean not null default false,
  product_id text unique,
  required_entitlement text,
  status character_status not null default 'active',
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.entitlements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  character_id text not null references public.characters(id) on delete cascade,
  source entitlement_source not null,
  apple_transaction_id text,
  status entitlement_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  expires_at timestamptz,
  unique (user_id, character_id, source)
);

create table if not exists public.purchase_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete set null,
  product_id text not null,
  character_id text references public.characters(id) on delete set null,
  transaction_id text,
  original_transaction_id text,
  app_account_token uuid,
  status purchase_event_status not null default 'received',
  raw_payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.character_asset_manifests (
  id uuid primary key default gen_random_uuid(),
  character_id text not null references public.characters(id) on delete cascade,
  version integer not null,
  manifest_url text not null,
  checksum text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (character_id, version)
);

create index if not exists entitlements_user_id_idx on public.entitlements(user_id);
create index if not exists entitlements_character_id_idx on public.entitlements(character_id);
create index if not exists purchase_events_user_id_idx on public.purchase_events(user_id);
create index if not exists purchase_events_transaction_id_idx on public.purchase_events(transaction_id);
create index if not exists characters_status_sort_idx on public.characters(status, sort_order);

alter table public.profiles enable row level security;
alter table public.characters enable row level security;
alter table public.entitlements enable row level security;
alter table public.purchase_events enable row level security;
alter table public.character_asset_manifests enable row level security;

drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
  on public.profiles for select
  using (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

drop policy if exists "characters_public_active_select" on public.characters;
create policy "characters_public_active_select"
  on public.characters for select
  using (status = 'active');

drop policy if exists "asset_manifests_public_active_select" on public.character_asset_manifests;
create policy "asset_manifests_public_active_select"
  on public.character_asset_manifests for select
  using (is_active = true);

drop policy if exists "entitlements_select_own" on public.entitlements;
create policy "entitlements_select_own"
  on public.entitlements for select
  using (auth.uid() = user_id);

drop policy if exists "purchase_events_select_own" on public.purchase_events;
create policy "purchase_events_select_own"
  on public.purchase_events for select
  using (auth.uid() = user_id);

-- In the no-login v1, paid character unlocks are decided locally by StoreKit
-- currentEntitlements. Inserts/updates for entitlements and purchase_events
-- should only be enabled later through Supabase Edge Functions with the
-- service role key after Apple transaction verification.

insert into public.characters (
  id,
  name,
  description,
  is_default,
  product_id,
  required_entitlement,
  status,
  sort_order
) values (
  'jellyfish_default',
  '水母',
  '默认呼吸陪伴形象',
  true,
  null,
  null,
  'active',
  0
) on conflict (id) do nothing;
