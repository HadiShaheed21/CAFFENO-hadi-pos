-- Fix profiles-policy recursion and add store-scoped category/add-on catalogue data.
-- Apply after migrations 001–005; no sales, payments, or existing menu rows are modified.
create or replace function public.is_store_manager(p_store uuid) returns boolean
language sql stable security definer set search_path=public as $$
  select exists(
    select 1 from public.profiles
    where id=auth.uid() and store_id=p_store and is_active=true
      and role in ('owner','manager')
  )
$$;
revoke all on function public.is_store_manager(uuid) from public;
grant execute on function public.is_store_staff(uuid), public.is_store_manager(uuid) to authenticated;

drop policy if exists "owners manage staff list" on public.profiles;
create policy "staff read own or owner read store profiles" on public.profiles
for select to authenticated using (
  id=auth.uid() or public.is_store_manager(store_id)
);

drop policy if exists "managers manage menu" on public.menu_items;
create policy "managers manage menu" on public.menu_items
for all to authenticated
using (public.is_store_manager(store_id))
with check (public.is_store_manager(store_id));

create table public.product_categories (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores on delete cascade,
  name text not null check(length(trim(name)) between 1 and 80),
  description text check(length(description)<=500),
  display_order integer not null default 0,
  is_active boolean not null default true,
  image_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(store_id,name)
);
alter table public.menu_items add column if not exists category_id uuid references public.product_categories on delete set null;
create index product_categories_store_order_idx on public.product_categories(store_id,is_active,display_order,name);
create index menu_items_store_category_idx on public.menu_items(store_id,category_id);
alter table public.product_categories enable row level security;
create policy "staff read categories" on public.product_categories for select to authenticated using(public.is_store_staff(store_id));
create policy "managers manage categories" on public.product_categories for all to authenticated using(public.is_store_manager(store_id)) with check(public.is_store_manager(store_id));

create table public.product_addon_groups (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores on delete cascade,
  name text not null check(length(trim(name)) between 1 and 80),
  description text check(length(description)<=500),
  selection_required boolean not null default false,
  min_selections integer not null default 0 check(min_selections>=0),
  max_selections integer not null default 1 check(max_selections>=0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(store_id,name),
  check(min_selections<=max_selections)
);
create table public.product_addon_options (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.product_addon_groups on delete cascade,
  name text not null check(length(trim(name)) between 1 and 80),
  price numeric(12,2) not null default 0 check(price>=0),
  is_active boolean not null default true,
  display_order integer not null default 0,
  unique(group_id,name)
);
create table public.product_addon_group_assignments (
  menu_item_id uuid not null references public.menu_items on delete cascade,
  group_id uuid not null references public.product_addon_groups on delete cascade,
  primary key(menu_item_id,group_id)
);
alter table public.product_addon_groups enable row level security;
alter table public.product_addon_options enable row level security;
alter table public.product_addon_group_assignments enable row level security;
create policy "staff read add-on groups" on public.product_addon_groups for select to authenticated using(public.is_store_staff(store_id));
create policy "managers manage add-on groups" on public.product_addon_groups for all to authenticated using(public.is_store_manager(store_id)) with check(public.is_store_manager(store_id));
create policy "staff read add-on options" on public.product_addon_options for select to authenticated using(exists(select 1 from public.product_addon_groups g where g.id=group_id and public.is_store_staff(g.store_id)));
create policy "managers manage add-on options" on public.product_addon_options for all to authenticated using(exists(select 1 from public.product_addon_groups g where g.id=group_id and public.is_store_manager(g.store_id))) with check(exists(select 1 from public.product_addon_groups g where g.id=group_id and public.is_store_manager(g.store_id)));
create policy "staff read add-on assignments" on public.product_addon_group_assignments for select to authenticated using(exists(select 1 from public.menu_items m where m.id=menu_item_id and public.is_store_staff(m.store_id)));
create policy "managers manage add-on assignments" on public.product_addon_group_assignments for all to authenticated using(exists(select 1 from public.menu_items m where m.id=menu_item_id and public.is_store_manager(m.store_id))) with check(exists(select 1 from public.menu_items m where m.id=menu_item_id and public.is_store_manager(m.store_id)));

create or replace function public.archive_product_category(p_category_id uuid) returns void
language plpgsql security definer set search_path=public as $$
declare v_store uuid;
begin
  v_store:=public.require_role(array['owner','manager']::public.staff_role[]);
  if exists(select 1 from public.menu_items where category_id=p_category_id and store_id=v_store and is_available=true) then
    raise exception 'Archive or move active products before archiving this category';
  end if;
  update public.product_categories set is_active=false,updated_at=now() where id=p_category_id and store_id=v_store;
  if not found then raise exception 'Category not found'; end if;
end $$;
revoke all on function public.archive_product_category(uuid) from public;
grant execute on function public.archive_product_category(uuid) to authenticated;
