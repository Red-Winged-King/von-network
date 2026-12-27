-- VON Network v2. Run once in a fresh Supabase project's SQL Editor as the project owner.
-- Public browser access uses the publishable key. Never expose the service-role key.
begin;
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table private.von_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
create table private.von_supplier_records (
  supplier_id text primary key check (supplier_id in ('clothing','watch-audio','plush','shoes','women-jewelry','women-clothing','perfume','sunglasses','all','mens','jewelry-watch','clothing-shoes','electronics','women-fashion','beginner')),
  password_hash text not null,
  body text not null check (length(body) between 1 and 20000),
  updated_at timestamptz not null default now()
);
create table private.von_unlock_attempts (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  supplier_id text not null,
  attempted_at timestamptz not null default now()
);
create index von_attempts_idx on private.von_unlock_attempts (user_id,attempted_at);
revoke all on private.von_admins,private.von_supplier_records,private.von_unlock_attempts from public, anon, authenticated;

-- Security-definer function uses a locked search path and explicit schema references.
create function public.is_admin() returns boolean language sql stable security definer set search_path = '' as $$
  select exists(select 1 from private.von_admins where user_id = (select auth.uid()));
$$;
revoke all on function public.is_admin() from public, anon, authenticated;
grant execute on function public.is_admin() to authenticated;

create table public.products (
  id text primary key default gen_random_uuid()::text,
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (length(btrim(name)) between 1 and 160),
  details jsonb not null default '{}'::jsonb check (jsonb_typeof(details)='object' and octet_length(details::text)<=24000),
  images text[] not null default '{}' check (cardinality(images)<=8),
  created_at timestamptz not null default now()
);
create table public.product_reviews (
  id text primary key default gen_random_uuid()::text,
  owner_id uuid not null references auth.users(id) on delete cascade,
  product_id text not null references public.products(id) on delete cascade,
  rating smallint check (rating between 1 and 5),
  comment text check (length(comment)<=5000),
  created_at timestamptz not null default now(),
  unique (owner_id,product_id),
  check (rating is not null or nullif(btrim(comment),'') is not null)
);
create table public.favorites (
  owner_id uuid not null references auth.users(id) on delete cascade,
  product_id text not null references public.products(id) on delete cascade,
  primary key (owner_id,product_id)
);
create table public.seasonal_products (
  id text primary key default gen_random_uuid()::text,
  name text not null check (length(btrim(name)) between 1 and 160),
  seasons text[] not null default '{}' check (seasons <@ array['Spring','Summer','Fall','Winter']::text[]),
  months smallint[] not null default '{}' check (months <@ array[1,2,3,4,5,6,7,8,9,10,11,12]::smallint[]),
  events text not null default '' check (length(events)<=200),
  buy_period text not null default '' check (length(buy_period)<=200),
  notes text not null default '' check (length(notes)<=5000),
  year_round boolean not null default false,
  images text[] not null default '{}' check (cardinality(images)<=1),
  check (year_round or cardinality(seasons)>0)
);
create table public.websites (
  id text primary key default gen_random_uuid()::text,
  name text not null check (length(btrim(name)) between 1 and 120),
  url text not null check (url ~ '^https://[^[:space:]]+$' and length(url)<=2048),
  category text not null check (length(btrim(category)) between 1 and 120),
  pricing text not null check (length(btrim(pricing)) between 1 and 200),
  description text not null default '' check (length(description)<=5000),
  sort_order integer not null default 0
);
create index von_products_owner on public.products(owner_id);
create index von_review_product on public.product_reviews(product_id);
create index von_fav_product on public.favorites(product_id);

-- RLS and grants. Anonymous visitors can read only explicitly public content.
alter table public.products enable row level security;
alter table public.product_reviews enable row level security;
alter table public.favorites enable row level security;
alter table public.seasonal_products enable row level security;
alter table public.websites enable row level security;
revoke all on public.products,public.product_reviews,public.favorites,public.seasonal_products,public.websites from public,anon,authenticated;
grant select on public.products,public.product_reviews,public.seasonal_products,public.websites to anon, authenticated;
grant insert,update,delete on public.products,public.product_reviews,public.seasonal_products,public.websites to authenticated;
grant select,insert,delete on public.favorites to authenticated;

create policy products_read on public.products for select to anon,authenticated using (true);
create policy products_insert on public.products for insert to authenticated with check (
  owner_id=(select auth.uid()) and not exists(select 1 from unnest(images) as p where p not like (select auth.uid())::text||'/%')
);
create policy products_update on public.products for update to authenticated using (owner_id=(select auth.uid())) with check (
  owner_id=(select auth.uid()) and not exists(select 1 from unnest(images) as p where p not like (select auth.uid())::text||'/%')
);
create policy products_delete on public.products for delete to authenticated using (owner_id=(select auth.uid()) or (select public.is_admin()));

create policy reviews_read on public.product_reviews for select to anon,authenticated using (true);
create policy reviews_insert on public.product_reviews for insert to authenticated with check (owner_id=(select auth.uid()));
create policy reviews_update on public.product_reviews for update to authenticated using (owner_id=(select auth.uid())) with check (owner_id=(select auth.uid()));
create policy reviews_delete on public.product_reviews for delete to authenticated using (owner_id=(select auth.uid()) or (select public.is_admin()));

create policy favorites_read on public.favorites for select to authenticated using (owner_id=(select auth.uid()));
create policy favorites_insert on public.favorites for insert to authenticated with check (owner_id=(select auth.uid()));
create policy favorites_delete on public.favorites for delete to authenticated using (owner_id=(select auth.uid()));

create policy seasonal_read on public.seasonal_products for select to anon,authenticated using (true);
create policy seasonal_insert on public.seasonal_products for insert to authenticated with check ((select public.is_admin()));
create policy seasonal_update on public.seasonal_products for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy seasonal_delete on public.seasonal_products for delete to authenticated using ((select public.is_admin()));

create policy websites_read on public.websites for select to anon,authenticated using (true);
create policy websites_insert on public.websites for insert to authenticated with check ((select public.is_admin()));
create policy websites_update on public.websites for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy websites_delete on public.websites for delete to authenticated using ((select public.is_admin()));

-- Public images are for public community posts only, never private supplier materials.
-- Restrict accepted file types and sizes. Owner-prefixed upload paths.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('von-images','von-images',true,5242880,array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do nothing;
create policy von_image_insert on storage.objects for insert to authenticated
with check (bucket_id='von-images' and (storage.foldername(name))[1]=(select auth.uid())::text);
create policy von_image_select on storage.objects for select to authenticated
using (bucket_id='von-images' and ((storage.foldername(name))[1]=(select auth.uid())::text or (select public.is_admin())));
create policy von_image_delete on storage.objects for delete to authenticated
using (bucket_id='von-images' and ((storage.foldername(name))[1]=(select auth.uid())::text or (select public.is_admin())));

-- Verify a supplier code only server-side. Rate limit per account across all categories.
-- Wrong attempts return data instead of raising an exception, so the attempt is committed.
-- Require unique randomly generated codes and email-confirmed accounts.
create function public.unlock_supplier(supplier_id text,password text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  rec private.von_supplier_records%rowtype;
  attempt_count integer;
begin
  if uid is null then return jsonb_build_object('ok',false,'message','Sign in first.'); end if;
  if unlock_supplier.supplier_id not in ('clothing','watch-audio','plush','shoes','women-jewelry','women-clothing','perfume','sunglasses','all','mens','jewelry-watch','clothing-shoes','electronics','women-fashion','beginner') then
    return jsonb_build_object('ok',false,'message','Supplier unavailable.');
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(uid::text));
  select count(*) into attempt_count from private.von_unlock_attempts a
    where a.user_id=uid and a.attempted_at>now()-interval '15 minutes';
  if attempt_count>=8 then return jsonb_build_object('ok',false,'message','Too many attempts. Try again in 15 minutes.'); end if;
  insert into private.von_unlock_attempts(user_id,supplier_id) values(uid,unlock_supplier.supplier_id);
  select * into rec from private.von_supplier_records r where r.supplier_id=unlock_supplier.supplier_id;
  if not found or password is null or octet_length(password)>72 or length(password)=0 then
     return jsonb_build_object('ok',false,'message','Invalid code or supplier not configured.');
  end if;
  if extensions.crypt(password,rec.password_hash) is distinct from rec.password_hash then
     return jsonb_build_object('ok',false,'message','Invalid code or supplier not configured.');
  end if;
  return jsonb_build_object('ok',true,'body',rec.body);
end; $$;

create function public.set_supplier(supplier_id text,password text,supplier_body text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'Administrator access required'; end if;
  if password is null or length(password)<16 or octet_length(password)>72 then
    raise exception 'Use a unique, randomly generated access code of at least 16 characters (max 72 bytes)';
  end if;
  if supplier_body is null or length(btrim(supplier_body))=0 or length(supplier_body)>20000 then
    raise exception 'Protected supplier information is required (max 20,000 characters)';
  end if;
  insert into private.von_supplier_records(supplier_id,password_hash,body)
  values(set_supplier.supplier_id,extensions.crypt(password,extensions.gen_salt('bf',12)),supplier_body)
  on conflict on constraint von_supplier_records_pkey do update set password_hash=excluded.password_hash,body=excluded.body,updated_at=now();
end; $$;

create function public.swap_website_order(first_id text,second_id text) returns void
language plpgsql security definer set search_path = '' as $$
declare a public.websites%rowtype; b public.websites%rowtype;
begin
  if not public.is_admin() then raise exception 'Administrator access required'; end if;
  if first_id=second_id then return; end if;
  perform 1 from public.websites where id in(first_id,second_id) order by id for update;
  select * into a from public.websites where id=first_id;
  select * into b from public.websites where id=second_id;
  if a.id is null or b.id is null or a.category<>b.category then raise exception 'Invalid website reorder'; end if;
  update public.websites set sort_order=case when id=a.id then b.sort_order else a.sort_order end where id in (a.id,b.id);
end; $$;

revoke all on function public.unlock_supplier(text,text), public.set_supplier(text,text,text),public.swap_website_order(text,text) from public,anon,authenticated;
grant execute on function public.unlock_supplier(text,text),public.set_supplier(text,text,text),public.swap_website_order(text,text) to authenticated;

-- Seed public, editable seasonal suggestions and the website directory below.

insert into public.seasonal_products (id,name,seasons,months,events,buy_period,notes,year_round) values
('starter-spring-1','Light jackets & spring clothing',array['Spring']::text[],array[2,3,4]::smallint[],'Spring wardrobe refresh','January–February','Check local climate and actual sold comps.',false),
('starter-spring-2','Giftable jewelry',array['Spring']::text[],array[4,5,6]::smallint[],'Mother’s Day, graduation','March–April','Check quality and branding.',false),
('starter-summer-1','Summer hats & sunglasses',array['Summer']::text[],array[5,6,7,8]::smallint[],'Summer travel','March–May','Research sizes and condition.',false),
('starter-fall-1','Backpacks & school accessories',array['Fall']::text[],array[7,8,9]::smallint[],'Back-to-school','May–June','Plan for regional school calendars.',false),
('starter-fall-2','Hoodies & layering pieces',array['Fall','Winter']::text[],array[9,10,11,12,1,2]::smallint[],'Cool weather, holiday shopping','July–September','Compare sold listings by size.',false),
('starter-winter-1','Winter clothing & giftable collectibles',array['Winter']::text[],array[11,12,1,2]::smallint[],'Holiday shopping, New Year','September–October','Allow enough shipping time for gifts.',false),
('starter-all-1','Everyday jewelry & watches','{}'::text[],'{}'::smallint[],'Birthdays, everyday wear','Test small batches as demand warrants','Check condition, margins and demand.',true),
('starter-all-2','Collectible plush & accessories','{}'::text[],'{}'::smallint[],'Birthdays, collectors','Reorder after verified demand','Some specific designs are seasonal; compare completed sales.',true);

insert into public.websites(id,name,url,description,category,pricing,sort_order) values
('site-0','Depop','https://www.depop.com','Marketplace for clothing, accessories, collectibles and resale products.','Featured','Free access · transaction fees may apply',0),
('site-1','USPS','https://www.usps.com','Tracking, package pickups, shipping and postal services.','Featured','Free tools · paid postage',1),
('site-2','Poshmark','https://poshmark.com','Marketplace for clothing, accessories and other eligible products.','Featured','Free access · seller fees apply',2),
('site-3','ChatGPT','https://chatgpt.com','Draft listings, research products, check profit calculations and organize operations.','Featured','Free + paid plans',3),
('site-4','Stamps.com','https://www.stamps.com','Buy postage and manage shipments; subscription plans start at $14.99/month (US, Dec 2026), plus postage.','Featured','Paid subscription',4),
('site-5','Temu','https://www.temu.com','Shop packaging, thermal printers, labels, mailers and other supplies.','Featured','Free browsing · purchases paid',5),
('site-6','eBay','https://www.ebay.com','Sell and research comparable completed listings.','Selling Platforms','Free access · fees may apply',6),
('site-7','Mercari','https://www.mercari.com','List eligible items and compare products.','Selling Platforms','Free access · fees may apply',7),
('site-8','Facebook Marketplace','https://www.facebook.com/marketplace','Find local buyers and secondhand stock.','Selling Platforms','Free access · optional paid services',8),
('site-9','Etsy','https://www.etsy.com','Marketplace for eligible handmade, vintage and craft supplies; check resale rules.','Selling Platforms','Free browsing · seller fees apply',9),
('site-10','Pirate Ship','https://www.pirateship.com','Compare and buy shipping labels without a monthly platform fee.','Shipping & Packaging','Free account · paid postage',10),
('site-11','UPS','https://www.ups.com','Shipping, tracking and delivery services.','Shipping & Packaging','Free tools · paid shipping',11),
('site-12','FedEx','https://www.fedex.com','Shipping, tracking and delivery services.','Shipping & Packaging','Free tools · paid shipping',12),
('site-13','Shippo','https://goshippo.com','Compare carriers, print labels and manage shipments.','Shipping & Packaging','Free + paid plans · postage extra',13),
('site-14','Uline','https://www.uline.com','Bulk packaging and business supplies.','Shipping & Packaging','Free browsing · purchases paid',14),
('site-15','Walmart','https://www.walmart.com','Boxes, tape, packaging and retail sourcing.','Shipping & Packaging','Free browsing · purchases paid',15),
('site-16','Alibaba','https://www.alibaba.com','Wholesale sourcing; compare suppliers and minimum order quantities.','Sourcing & Wholesale','Free browsing · purchases paid',16),
('site-17','AliExpress','https://www.aliexpress.com','Small-batch sourcing; check quality, provenance and rules.','Sourcing & Wholesale','Free browsing · purchases paid',17),
('site-18','Faire','https://www.faire.com','Wholesale marketplace for qualifying retailers.','Sourcing & Wholesale','Account eligibility · purchases paid',18),
('site-19','1688','https://www.1688.com','Chinese wholesale marketplace; account, language and import requirements may apply.','Sourcing & Wholesale','Free browsing · purchases paid',19),
('site-20','DHgate','https://www.dhgate.com','Wholesale marketplace; compare supplier reviews and product details.','Sourcing & Wholesale','Free browsing · purchases paid',20),
('site-21','Google Trends','https://trends.google.com','Compare relative search interest over time.','Product & Market Research','Free',21),
('site-22','Google Lens','https://lens.google','Identify visually similar products and research details.','Product & Market Research','Free',22),
('site-23','eBay Product Research','https://www.ebay.com/sh/research','Research eBay sales data through Seller Hub.','Product & Market Research','Free tool · seller account required',23),
('site-24','WatchCount','https://www.watchcount.com','Explore watched and sold-item data with free and paid research plans.','Product & Market Research','Free + paid plans',24),
('site-25','Canva','https://www.canva.com','Design graphics, shop visuals and templates.','Photography & Listing Tools','Free + paid plans',25),
('site-26','PhotoRoom','https://www.photoroom.com','Edit product backgrounds and photos.','Photography & Listing Tools','Free + paid plans',26),
('site-27','Remove.bg','https://www.remove.bg','Remove image backgrounds; high-resolution usage may cost extra.','Photography & Listing Tools','Free + paid credits',27),
('site-28','Photopea','https://www.photopea.com','Browser-based image editing.','Photography & Listing Tools','Free + paid options',28),
('site-29','Google Sheets','https://sheets.google.com','Track inventory, costs and orders.','Business & Organization','Free + paid Workspace',29),
('site-30','Google Drive','https://drive.google.com','Store product photos and business files.','Business & Organization','Free + paid storage',30),
('site-31','Notion','https://www.notion.so','Organize notes, checklists and resources.','Business & Organization','Free + paid plans',31),
('site-32','Google Calendar','https://calendar.google.com','Plan shipping, stock and seasonal deadlines.','Business & Organization','Free + paid Workspace',32);

-- A shared code unlocks community contributions for authenticated members.
-- The code hash is provisioned separately, never committed to the repository.
create table private.von_community_config (
  singleton boolean primary key default true check (singleton),
  code_hash text not null,
  revision uuid not null default gen_random_uuid()
);
create table private.von_community_members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  revision uuid not null,
  granted_at timestamptz not null default now()
);
create table private.von_community_attempts (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  attempted_at timestamptz not null default now()
);
create index von_community_attempts_user_idx on private.von_community_attempts(user_id,attempted_at);
create index von_community_attempts_time_idx on private.von_community_attempts(attempted_at);
alter table private.von_community_config enable row level security;
alter table private.von_community_members enable row level security;
alter table private.von_community_attempts enable row level security;
revoke all on private.von_community_config,private.von_community_members,private.von_community_attempts from public,anon,authenticated;
-- The non-exposed schema only permits calls to specifically granted functions, not tables.
grant usage on schema private to authenticated;

create function private.community_can_contribute() returns boolean
language sql stable security definer set search_path = '' as $$
  select (select auth.uid()) is not null and
    ((select public.is_admin()) or exists(
      select 1 from private.von_community_members m
      join private.von_community_config c on c.revision=m.revision
      where m.user_id=(select auth.uid())
    ));
$$;
revoke all on function private.community_can_contribute() from public,anon,authenticated;
grant execute on function private.community_can_contribute() to authenticated;
create function public.can_contribute() returns boolean
language sql stable security invoker set search_path = '' as $$
  select private.community_can_contribute();
$$;
revoke all on function public.can_contribute() from public,anon,authenticated;
grant execute on function public.can_contribute() to authenticated;

create function private.community_join(access_code text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  cfg private.von_community_config%rowtype;
begin
  if uid is null then return jsonb_build_object('ok',false,'message','Sign in first.'); end if;
  if private.community_can_contribute() then return jsonb_build_object('ok',true); end if;
  select * into cfg from private.von_community_config where singleton;
  if not found then return jsonb_build_object('ok',false,'message','Community access is not configured yet.'); end if;
  -- Serialize attempts to enforce the per-account and shared rate limits.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('von-community-join'));
  if (select count(*) from private.von_community_attempts where user_id=uid and attempted_at>now()-interval '15 minutes')>=5
     or (select count(*) from private.von_community_attempts where attempted_at>now()-interval '15 minutes')>=30 then
    return jsonb_build_object('ok',false,'message','Too many attempts. Try again in 15 minutes.');
  end if;
  delete from private.von_community_attempts where attempted_at<now()-interval '24 hours';
  insert into private.von_community_attempts(user_id) values(uid);
  if access_code is null or octet_length(access_code)>72 or length(access_code)=0
     or extensions.crypt(access_code,cfg.code_hash) is distinct from cfg.code_hash then
    return jsonb_build_object('ok',false,'message','Incorrect community access code.');
  end if;
  insert into private.von_community_members(user_id,revision) values(uid,cfg.revision)
    on conflict(user_id) do update set revision=excluded.revision,granted_at=now();
  delete from private.von_community_attempts where user_id=uid;
  return jsonb_build_object('ok',true);
end; $$;
revoke all on function private.community_join(text) from public,anon,authenticated;
grant execute on function private.community_join(text) to authenticated;
create function public.join_community(access_code text) returns jsonb
language sql security invoker set search_path = '' as $$
  select private.community_join(access_code);
$$;
revoke all on function public.join_community(text) from public,anon,authenticated;
grant execute on function public.join_community(text) to authenticated;

-- Protect writes at the database rather than only in the browser.
alter policy products_insert on public.products with check (
  (select private.community_can_contribute()) and owner_id=(select auth.uid())
  and not exists(select 1 from unnest(images) as p where p not like (select auth.uid())::text||'/%')
);
alter policy products_update on public.products using (
  owner_id=(select auth.uid()) and (select private.community_can_contribute())
) with check (
  (select private.community_can_contribute()) and owner_id=(select auth.uid())
  and not exists(select 1 from unnest(images) as p where p not like (select auth.uid())::text||'/%')
);
alter policy reviews_insert on public.product_reviews with check (
  owner_id=(select auth.uid()) and (select private.community_can_contribute())
);
alter policy reviews_update on public.product_reviews using (
  owner_id=(select auth.uid()) and (select private.community_can_contribute())
) with check (
  owner_id=(select auth.uid()) and (select private.community_can_contribute())
);
alter policy von_image_insert on storage.objects with check (
  bucket_id='von-images' and (storage.foldername(name))[1]=(select auth.uid())::text
  and (select private.community_can_contribute())
);

commit;
