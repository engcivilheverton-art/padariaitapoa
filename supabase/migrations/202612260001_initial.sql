create extension if not exists pgcrypto;

create type public.order_status as enum ('awaiting_confirmation','confirmed','in_production','decoration','quality_check','ready','out_for_delivery','completed','cancelled');
create type public.payment_status as enum ('pending','partial','paid','refunded','cancelled');

create table public.stores (
 id uuid primary key default gen_random_uuid(), name text not null, slug text not null unique,
 timezone text not null default 'America/Sao_Paulo', created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade, full_name text not null default '', created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.store_members (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade, role text not null check(role in ('admin','service','production','delivery')),
 created_at timestamptz not null default now(), unique(store_id,user_id)
);
create index store_members_user_idx on public.store_members(user_id,store_id);
create function public.is_store_member(target_store uuid) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.store_members where store_id=target_store and user_id=auth.uid()); $$;
create function public.has_store_role(target_store uuid, allowed text[]) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.store_members where store_id=target_store and user_id=auth.uid() and role=any(allowed)); $$;

create table public.categories (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, name text not null, sort_order integer not null default 0, active boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(store_id,name)
);
create table public.products (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, category_id uuid references public.categories(id) on delete set null,
 name text not null, description text not null default '', base_price_cents integer not null check(base_price_cents>=0), image_path text, available boolean not null default true, featured boolean not null default false, deleted_at timestamptz,
 min_lead_hours integer not null default 48, sort_order integer not null default 0, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index products_store_available_idx on public.products(store_id,available) where deleted_at is null;
create table public.product_variants (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, product_id uuid not null references public.products(id) on delete cascade,
 label text not null, weight_grams integer not null check(weight_grams>0), price_cents integer not null check(price_cents>=0), servings integer, available boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.option_groups (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, name text not null, kind text not null check(kind in ('size','cake','filling','topping','extra','decoration','other')), min_select integer not null default 0, max_select integer not null default 1, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.options (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, group_id uuid not null references public.option_groups(id) on delete cascade, name text not null, description text not null default '', extra_price_cents integer not null default 0 check(extra_price_cents>=0), available boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.product_option_groups (
 store_id uuid not null references public.stores(id) on delete cascade, product_id uuid not null references public.products(id) on delete cascade, group_id uuid not null references public.option_groups(id) on delete cascade, primary key(product_id,group_id)
);

create table public.customers (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, full_name text not null, phone_e164 text not null, email text, notes text not null default '', created_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(store_id,phone_e164)
);
create table public.customer_addresses (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, customer_id uuid not null references public.customers(id) on delete cascade, postal_code text, street text not null, number text not null, district text not null, complement text, reference text, created_at timestamptz not null default now()
);
create table public.delivery_zones (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, name text not null, fee_cents integer not null default 0 check(fee_cents>=0), minimum_order_cents integer, available boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.orders (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, customer_id uuid references public.customers(id) on delete set null,
 order_number bigint generated by default as identity, idempotency_key text not null, customer_snapshot jsonb not null, delivery_snapshot jsonb not null default '{}', status public.order_status not null default 'awaiting_confirmation', payment_status public.payment_status not null default 'pending',
 subtotal_cents integer not null check(subtotal_cents>=0), delivery_fee_cents integer not null default 0 check(delivery_fee_cents>=0), discount_cents integer not null default 0 check(discount_cents>=0), total_cents integer not null check(total_cents>=0), pickup_method text not null check(pickup_method in ('pickup','delivery')), requested_at timestamptz not null, confirmed_at timestamptz, reservation_expires_at timestamptz, notes text not null default '', created_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(store_id,order_number), unique(store_id,idempotency_key)
);
create index orders_store_requested_idx on public.orders(store_id,requested_at,status);
create table public.order_items (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, order_id uuid not null references public.orders(id) on delete cascade, product_id uuid references public.products(id) on delete set null,
 product_snapshot jsonb not null, quantity integer not null check(quantity>0), unit_price_cents integer not null check(unit_price_cents>=0), total_price_cents integer not null check(total_price_cents>=0), created_at timestamptz not null default now()
);
create table public.order_item_options (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, order_item_id uuid not null references public.order_items(id) on delete cascade, option_id uuid references public.options(id) on delete set null, option_snapshot jsonb not null, extra_price_cents integer not null default 0, created_at timestamptz not null default now()
);
create table public.order_status_history (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, order_id uuid not null references public.orders(id) on delete cascade, old_status public.order_status, new_status public.order_status not null, actor_id uuid references public.profiles(id) on delete set null, note text, created_at timestamptz not null default now()
);
create table public.production_capacity (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, service_date date not null, max_orders integer not null check(max_orders>=0), max_weight_grams integer not null check(max_weight_grams>=0), created_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(store_id,service_date)
);
create table public.capacity_reservations (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, order_id uuid not null unique references public.orders(id) on delete cascade, service_date date not null, weight_grams integer not null default 0, expires_at timestamptz, released_at timestamptz, created_at timestamptz not null default now()
);
create table public.payments (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, order_id uuid not null references public.orders(id) on delete cascade, amount_cents integer not null check(amount_cents>0), method text not null, received_at timestamptz not null default now(), note text, created_by uuid references public.profiles(id) on delete set null
);
create table public.deliveries (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, order_id uuid not null unique references public.orders(id) on delete cascade, assigned_to uuid references public.profiles(id) on delete set null, status text not null default 'scheduled', completed_at timestamptz, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.whatsapp_messages (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, order_id uuid references public.orders(id) on delete set null, direction text not null check(direction in ('inbound','outbound')), status text not null default 'queued', template_name text, body text not null, provider_message_id text, attempts integer not null default 0, last_error text, created_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(store_id,provider_message_id)
);
create table public.webhook_events (
 id uuid primary key default gen_random_uuid(), store_id uuid references public.stores(id) on delete cascade, provider text not null, event_key text not null, payload jsonb not null, processed_at timestamptz, created_at timestamptz not null default now(), unique(provider,event_key)
);
create table public.store_settings (
 store_id uuid primary key references public.stores(id) on delete cascade, settings jsonb not null default '{}', updated_at timestamptz not null default now()
);
create table public.audit_logs (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id) on delete cascade, actor_id uuid references public.profiles(id) on delete set null, action text not null, entity_type text not null, entity_id uuid, metadata jsonb not null default '{}', created_at timestamptz not null default now()
);

-- Initial tenant boundaries. Role-specific grants for each UI workflow are applied as the authenticated services are connected.
do $$ declare t text; begin
 foreach t in array array['stores','store_members','categories','products','product_variants','option_groups','options','product_option_groups','customers','customer_addresses','delivery_zones','orders','order_items','order_item_options','order_status_history','production_capacity','capacity_reservations','payments','deliveries','whatsapp_messages','webhook_events','store_settings','audit_logs'] loop
  execute format('alter table public.%I enable row level security',t);
  if t='stores' then execute 'create policy store_member_read on public.stores for select to authenticated using (public.is_store_member(id))';
  elsif t='store_members' then execute 'create policy member_read on public.store_members for select to authenticated using (public.is_store_member(store_id))';
  elsif t='webhook_events' then execute 'create policy webhook_admin on public.webhook_events for all to authenticated using (public.has_store_role(store_id,array[''admin''])) with check (public.has_store_role(store_id,array[''admin'']))';
  elsif t='payments' then execute 'create policy payments_staff on public.payments for all to authenticated using (public.has_store_role(store_id,array[''admin'',''service''])) with check (public.has_store_role(store_id,array[''admin'',''service'']))';
  elsif t='audit_logs' then execute 'create policy audit_admin_read on public.audit_logs for select to authenticated using (public.has_store_role(store_id,array[''admin'']))';
  else execute format('create policy tenant_read on public.%I for select to authenticated using (public.is_store_member(store_id))',t); end if;
 end loop;
 alter table public.profiles enable row level security;
 create policy profile_self_read on public.profiles for select to authenticated using(id=auth.uid());
end $$;
