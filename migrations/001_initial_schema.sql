-- ============================================================
-- ARENA MARKET OSHODI — Initial Database Schema
-- Run this first in your Supabase SQL Editor
-- ============================================================

create extension if not exists "uuid-ossp";

-- ── PROFILES ──────────────────────────────────────────────
create table if not exists public.profiles (
  id              uuid primary key references auth.users(id) on delete cascade,
  first_name      text,
  last_name       text,
  email           text,
  phone           text,
  role            text not null default 'buyer'
                    check (role in ('buyer','seller','business','admin')),
  state           text,
  business_name   text,
  market_section  text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer as $$
begin
  insert into public.profiles (id, first_name, last_name, email, phone, role, state, business_name)
  values (
    new.id,
    new.raw_user_meta_data->>'first_name',
    new.raw_user_meta_data->>'last_name',
    new.email,
    new.raw_user_meta_data->>'phone',
    coalesce(new.raw_user_meta_data->>'role', 'buyer'),
    new.raw_user_meta_data->>'state',
    new.raw_user_meta_data->>'business_name'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ── KYC RECORDS ───────────────────────────────────────────
create table if not exists public.kyc_records (
  id                   uuid primary key default uuid_generate_v4(),
  profile_id           uuid unique not null references public.profiles(id) on delete cascade,
  -- Personal
  first_name           text,
  middle_name          text,
  last_name            text,
  date_of_birth        date,
  gender               text,
  nationality          text,
  state_of_origin      text,
  residential_address  text,
  phone                text,
  -- Delivery
  delivery_state       text,
  delivery_city        text,
  delivery_address     text,
  delivery_landmark    text,
  delivery_time        text,
  delivery_type        text check (delivery_type in ('delivery','pickup')),
  account_type         text,
  budget_range         text,
  -- Identity
  id_type              text,
  id_number            text,
  id_front_url         text,
  id_back_url          text,
  -- Shopping Preferences
  preferred_payment    text,
  preferred_delivery   text,
  monthly_budget       text,
  is_seller            text,
  discovery_source     text,
  special_notes        text,
  marketing_consent    boolean default false,
  -- Status
  status               text not null default 'draft'
                         check (status in ('draft','under_review','verified','rejected')),
  submitted_at         timestamptz,
  reviewed_at          timestamptz,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);

-- ── PRODUCTS ──────────────────────────────────────────────
create table if not exists public.products (
  id           uuid primary key default uuid_generate_v4(),
  seller_id    uuid references public.profiles(id) on delete set null,
  name         text not null,
  description  text,
  price        numeric(12,2) not null,
  old_price    numeric(12,2),
  section      text not null check (section in ('shoes','clothes','electronics','vegetables','fruits','abateur','kids','others')),
  subcategory  text,
  in_stock     boolean default true,
  stock_qty    integer default 0,
  image_url    text,
  rating       numeric(3,2) default 0,
  review_count integer default 0,
  is_featured  boolean default false,
  is_verified  boolean default false,
  created_at   timestamptz not null default now()
);

-- ── ORDERS ────────────────────────────────────────────────
create table if not exists public.orders (
  id              uuid primary key default uuid_generate_v4(),
  user_id         uuid not null references public.profiles(id) on delete cascade,
  seller_id       uuid references public.profiles(id),
  product_id      uuid references public.products(id),
  product_name    text not null,
  price           numeric(12,2) not null,
  quantity        integer default 1,
  section         text,
  delivery_type   text check (delivery_type in ('delivery','pickup')),
  delivery_state  text,
  delivery_address text,
  pickup_point    text,
  order_ref       text unique,
  status          text not null default 'confirmed'
                    check (status in ('confirmed','processing','packed','dispatched','out_for_delivery','pickup_ready','delivered','cancelled')),
  payment_method  text,
  payment_status  text default 'escrow' check (payment_status in ('pending','escrow','paid','refunded')),
  notes           text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

-- ── WISHLISTS ─────────────────────────────────────────────
create table if not exists public.wishlists (
  id           uuid primary key default uuid_generate_v4(),
  user_id      uuid not null references public.profiles(id) on delete cascade,
  product_id   uuid references public.products(id),
  product_name text,
  price        numeric(12,2),
  section      text,
  created_at   timestamptz not null default now(),
  unique(user_id, product_id)
);

-- ── CONTACT MESSAGES ──────────────────────────────────────
create table if not exists public.contact_messages (
  id          uuid primary key default uuid_generate_v4(),
  first_name  text not null,
  last_name   text not null,
  email       text not null,
  phone       text,
  subject     text,
  message     text not null,
  created_at  timestamptz not null default now()
);

-- ── REVIEWS ───────────────────────────────────────────────
create table if not exists public.reviews (
  id         uuid primary key default uuid_generate_v4(),
  user_id    uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  seller_id  uuid references public.profiles(id),
  rating     integer not null check (rating between 1 and 5),
  comment    text,
  created_at timestamptz not null default now()
);

-- ── PAYMENTS ──────────────────────────────────────────────
create table if not exists public.payments (
  id             uuid primary key default uuid_generate_v4(),
  order_id       uuid references public.orders(id) on delete cascade,
  user_id        uuid references public.profiles(id),
  amount         numeric(12,2) not null,
  currency       text default 'NGN',
  method         text,
  reference      text unique,
  gateway_ref    text,
  status         text default 'pending' check (status in ('pending','success','failed','refunded')),
  escrow_status  text default 'held' check (escrow_status in ('held','released','refunded')),
  created_at     timestamptz not null default now()
);

-- ── UPDATED_AT TRIGGER ────────────────────────────────────
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end; $$;

create trigger set_profiles_updated_at  before update on public.profiles    for each row execute procedure public.set_updated_at();
create trigger set_kyc_updated_at       before update on public.kyc_records for each row execute procedure public.set_updated_at();
create trigger set_orders_updated_at    before update on public.orders      for each row execute procedure public.set_updated_at();
