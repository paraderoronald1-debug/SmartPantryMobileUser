-- Smart Pantry production Supabase schema.
-- This file is intentionally idempotent: it can be run on a fresh project or
-- against an existing project that is missing columns used by the Flutter app.

create extension if not exists pgcrypto with schema public;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Pantry items
-- Dart source of truth:
--   lib/models/pantry_item.dart
--   lib/services/pantry_repository.dart
--
-- Flutter reads/writes:
--   id, user_id, name, category, quantity, unit, expiration_date,
--   purchase_date, price, image_url, barcode, status, created_at,
--   low_stock_threshold
-- Flutter queries:
--   stream/select order by expiration_date
--   eq user_id
--   update/delete eq id and user_id
-- ---------------------------------------------------------------------------

create table if not exists public.pantry_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  category text not null,
  quantity numeric(10, 2) not null default 0,
  unit text not null default 'pcs',
  expiration_date date not null,
  purchase_date date not null default current_date,
  price numeric(12, 2) not null default 0,
  image_url text,
  barcode text,
  status text not null default 'fresh',
  low_stock_threshold numeric(10, 2) not null default 3,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Drift repair for earlier backend/API schema that used estimated_price.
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

-- ALTER TABLE statements for existing projects that have the table but are
-- missing columns used by Dart.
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

-- Backfill before enforcing production constraints.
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

-- Use an explicit primary key if the table existed without one.
do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.pantry_items'::regclass
      and contype = 'f'
      and conkey = array[
        (
          select attnum
          from pg_attribute
          where attrelid = 'public.pantry_items'::regclass
            and attname = 'user_id'
        )
      ]::smallint[]
  ) then
    alter table public.pantry_items
      add constraint pantry_items_user_id_fkey
      foreign key (user_id) references auth.users(id) on delete cascade;
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.pantry_items'::regclass
      and contype = 'p'
  ) then
    alter table public.pantry_items add primary key (id);
  end if;
end $$;

alter table public.pantry_items
  alter column id set default gen_random_uuid(),
  alter column user_id set not null,
  alter column name set not null,
  alter column category set not null,
  alter column quantity set not null,
  alter column quantity set default 0,
  alter column unit set not null,
  alter column unit set default 'pcs',
  alter column expiration_date set not null,
  alter column purchase_date set not null,
  alter column purchase_date set default current_date,
  alter column price set not null,
  alter column price set default 0,
  alter column status set not null,
  alter column status set default 'fresh',
  alter column low_stock_threshold set not null,
  alter column low_stock_threshold set default 3,
  alter column created_at set not null,
  alter column created_at set default now(),
  alter column updated_at set not null,
  alter column updated_at set default now();

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'pantry_items_name_length_check'
      and conrelid = 'public.pantry_items'::regclass
  ) then
    alter table public.pantry_items
      add constraint pantry_items_name_length_check
      check (char_length(trim(name)) between 1 and 160);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'pantry_items_category_length_check'
      and conrelid = 'public.pantry_items'::regclass
  ) then
    alter table public.pantry_items
      add constraint pantry_items_category_length_check
      check (char_length(trim(category)) between 1 and 80);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'pantry_items_quantity_nonnegative_check'
      and conrelid = 'public.pantry_items'::regclass
  ) then
    alter table public.pantry_items
      add constraint pantry_items_quantity_nonnegative_check
      check (quantity >= 0);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'pantry_items_unit_length_check'
      and conrelid = 'public.pantry_items'::regclass
  ) then
    alter table public.pantry_items
      add constraint pantry_items_unit_length_check
      check (char_length(trim(unit)) between 1 and 40);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'pantry_items_price_nonnegative_check'
      and conrelid = 'public.pantry_items'::regclass
  ) then
    alter table public.pantry_items
      add constraint pantry_items_price_nonnegative_check
      check (price >= 0);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'pantry_items_status_check'
      and conrelid = 'public.pantry_items'::regclass
  ) then
    alter table public.pantry_items
      add constraint pantry_items_status_check
      check (status in ('fresh', 'expiring_soon', 'expired', 'low_stock'));
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'pantry_items_low_stock_threshold_nonnegative_check'
      and conrelid = 'public.pantry_items'::regclass
  ) then
    alter table public.pantry_items
      add constraint pantry_items_low_stock_threshold_nonnegative_check
      check (low_stock_threshold >= 0);
  end if;
end $$;

create index if not exists pantry_items_user_status_idx
  on public.pantry_items(user_id, status);

create index if not exists pantry_items_user_category_idx
  on public.pantry_items(user_id, category);

create index if not exists pantry_items_user_expiration_idx
  on public.pantry_items(user_id, expiration_date);

create index if not exists pantry_items_expiration_date_idx
  on public.pantry_items(expiration_date);

create index if not exists pantry_items_user_barcode_idx
  on public.pantry_items(user_id, barcode)
  where barcode is not null;

drop trigger if exists pantry_items_set_updated_at on public.pantry_items;
create trigger pantry_items_set_updated_at
before update on public.pantry_items
for each row execute function public.set_updated_at();

alter table public.pantry_items enable row level security;

drop policy if exists pantry_items_select_own on public.pantry_items;
create policy pantry_items_select_own
on public.pantry_items
for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists pantry_items_insert_own on public.pantry_items;
create policy pantry_items_insert_own
on public.pantry_items
for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists pantry_items_update_own on public.pantry_items;
create policy pantry_items_update_own
on public.pantry_items
for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists pantry_items_delete_own on public.pantry_items;
create policy pantry_items_delete_own
on public.pantry_items
for delete
to authenticated
using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- Notifications
-- Dart source of truth:
--   lib/models/notification_model.dart
--   lib/providers/notification_providers.dart
--
-- Flutter reads:
--   id, user_id, title, message, type, is_read, created_at
-- Flutter queries:
--   stream order by created_at desc
--   eq user_id
-- ---------------------------------------------------------------------------

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  message text not null,
  type text not null default 'system',
  is_read boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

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

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.notifications'::regclass
      and contype = 'f'
      and conkey = array[
        (
          select attnum
          from pg_attribute
          where attrelid = 'public.notifications'::regclass
            and attname = 'user_id'
        )
      ]::smallint[]
  ) then
    alter table public.notifications
      add constraint notifications_user_id_fkey
      foreign key (user_id) references auth.users(id) on delete cascade;
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.notifications'::regclass
      and contype = 'p'
  ) then
    alter table public.notifications add primary key (id);
  end if;
end $$;

alter table public.notifications
  alter column id set default gen_random_uuid(),
  alter column user_id set not null,
  alter column title set not null,
  alter column message set not null,
  alter column type set not null,
  alter column type set default 'system',
  alter column is_read set not null,
  alter column is_read set default false,
  alter column created_at set not null,
  alter column created_at set default now(),
  alter column updated_at set not null,
  alter column updated_at set default now();

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'notifications_title_length_check'
      and conrelid = 'public.notifications'::regclass
  ) then
    alter table public.notifications
      add constraint notifications_title_length_check
      check (char_length(trim(title)) between 1 and 180);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'notifications_type_check'
      and conrelid = 'public.notifications'::regclass
  ) then
    alter table public.notifications
      add constraint notifications_type_check
      check (type in ('expiration', 'low_stock', 'budget', 'waste', 'system'));
  end if;
end $$;

create index if not exists notifications_user_read_idx
  on public.notifications(user_id, is_read);

create index if not exists notifications_user_created_at_idx
  on public.notifications(user_id, created_at desc);

drop trigger if exists notifications_set_updated_at on public.notifications;
create trigger notifications_set_updated_at
before update on public.notifications
for each row execute function public.set_updated_at();

alter table public.notifications enable row level security;

drop policy if exists notifications_select_own on public.notifications;
create policy notifications_select_own
on public.notifications
for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists notifications_insert_own on public.notifications;
create policy notifications_insert_own
on public.notifications
for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists notifications_update_own on public.notifications;
create policy notifications_update_own
on public.notifications
for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists notifications_delete_own on public.notifications;
create policy notifications_delete_own
on public.notifications
for delete
to authenticated
using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- Supabase Realtime publication
-- Required by the Flutter StreamProvider queries using .stream().
-- ---------------------------------------------------------------------------

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'pantry_items'
    ) then
      alter publication supabase_realtime add table public.pantry_items;
    end if;

    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'notifications'
    ) then
      alter publication supabase_realtime add table public.notifications;
    end if;
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- Supabase Storage for pantry item images
-- Dart source of truth:
--   lib/services/storage_service.dart
--   lib/screens/pantry_screen.dart
--
-- Flutter uses bucket:
--   pantry-images
-- Flutter upload object path:
--   {auth.uid()}/{web|mobile}/{timestamp}_{filename}
-- ---------------------------------------------------------------------------

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'pantry-images',
  'pantry-images',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
on conflict (id) do update set
  name = excluded.name,
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists pantry_images_read_public on storage.objects;
create policy pantry_images_read_public
on storage.objects
for select
to public
using (bucket_id = 'pantry-images');

drop policy if exists pantry_images_insert_own on storage.objects;
create policy pantry_images_insert_own
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'pantry-images'
  and name like auth.uid()::text || '/%'
);

drop policy if exists pantry_images_update_own on storage.objects;
create policy pantry_images_update_own
on storage.objects
for update
to authenticated
using (
  bucket_id = 'pantry-images'
  and name like auth.uid()::text || '/%'
)
with check (
  bucket_id = 'pantry-images'
  and name like auth.uid()::text || '/%'
);

drop policy if exists pantry_images_delete_own on storage.objects;
create policy pantry_images_delete_own
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'pantry-images'
  and name like auth.uid()::text || '/%'
);
