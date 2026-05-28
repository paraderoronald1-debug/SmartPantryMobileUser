-- Smart Pantry ALTER-only migration for existing Supabase projects.
-- Run supabase/schema.sql for the complete production schema.

do $$
begin
  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'pantry_items'
      and column_name = 'estimated_price'
  ) and not exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'pantry_items'
      and column_name = 'price'
  ) then
    alter table public.pantry_items rename column estimated_price to price;
  end if;
end $$;

alter table public.pantry_items
  add column if not exists id uuid default gen_random_uuid(),
  add column if not exists user_id uuid references auth.users(id) on delete cascade,
  add column if not exists name text,
  add column if not exists category text,
  add column if not exists quantity numeric(10, 2) default 0,
  add column if not exists unit text default 'pcs',
  add column if not exists expiration_date date,
  add column if not exists purchase_date date default current_date,
  add column if not exists price numeric(12, 2) default 0,
  add column if not exists image_url text,
  add column if not exists barcode text,
  add column if not exists status text default 'fresh',
  add column if not exists low_stock_threshold numeric(10, 2) default 3,
  add column if not exists created_at timestamptz default now(),
  add column if not exists updated_at timestamptz default now();

update public.pantry_items
set
  name = coalesce(nullif(trim(name), ''), 'Unnamed item'),
  category = coalesce(nullif(trim(category), ''), 'Other'),
  quantity = coalesce(quantity, 0),
  unit = coalesce(nullif(trim(unit), ''), 'pcs'),
  expiration_date = coalesce(expiration_date, current_date),
  purchase_date = coalesce(purchase_date, current_date),
  price = coalesce(price, 0),
  status = case
    when status in ('fresh', 'expiring_soon', 'expired', 'low_stock') then status
    when status = 'expiringSoon' then 'expiring_soon'
    when status = 'lowStock' then 'low_stock'
    else 'fresh'
  end,
  low_stock_threshold = coalesce(low_stock_threshold, 3),
  created_at = coalesce(created_at, now()),
  updated_at = coalesce(updated_at, now());

alter table public.notifications
  add column if not exists id uuid default gen_random_uuid(),
  add column if not exists user_id uuid references auth.users(id) on delete cascade,
  add column if not exists title text,
  add column if not exists message text,
  add column if not exists type text default 'system',
  add column if not exists is_read boolean default false,
  add column if not exists created_at timestamptz default now(),
  add column if not exists updated_at timestamptz default now();

update public.notifications
set
  title = coalesce(nullif(trim(title), ''), 'Pantry notification'),
  message = coalesce(message, ''),
  type = case
    when type in ('expiration', 'low_stock', 'budget', 'waste', 'system') then type
    else 'system'
  end,
  is_read = coalesce(is_read, false),
  created_at = coalesce(created_at, now()),
  updated_at = coalesce(updated_at, now());
