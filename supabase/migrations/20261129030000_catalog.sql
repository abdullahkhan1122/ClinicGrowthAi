-- A per-user administrative service catalog. Prices are quoted in PKR and
-- only active services are returned to the public inquiry form by the server.
create table if not exists public.clinic_services (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id) on delete cascade,
 code text not null check(code ~ '^[a-z0-9-]{2,48}$'),
 name text not null check(char_length(trim(name)) between 2 and 100),
 description text not null default '' check(char_length(description)<=300),
 price_pkr integer not null check(price_pkr>=0 and price_pkr<=100000000),
 duration_minutes integer not null check(duration_minutes between 5 and 480),
 active boolean not null default true,
 created_at timestamptz not null default now(),updated_at timestamptz not null default now(),
 unique(owner_id,code)
);
create index if not exists clinic_services_owner_active_idx on public.clinic_services(owner_id,active);
alter table public.clinic_services enable row level security;
revoke all on public.clinic_services from anon,authenticated;
grant select,insert,update on public.clinic_services to authenticated;
drop policy if exists clinic_services_select on public.clinic_services;
create policy clinic_services_select on public.clinic_services for select to authenticated using(owner_id=auth.uid());
drop policy if exists clinic_services_insert on public.clinic_services;
create policy clinic_services_insert on public.clinic_services for insert to authenticated with check(owner_id=auth.uid());
drop policy if exists clinic_services_update on public.clinic_services;
create policy clinic_services_update on public.clinic_services for update to authenticated using(owner_id=auth.uid()) with check(owner_id=auth.uid());
-- This helper creates fictional example services in the current user's workspace.
-- It never replaces an existing service or clinic policy.
create or replace function public.seed_demo_catalog() returns void language plpgsql security invoker set search_path=public as $$
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 insert into public.clinic_services(owner_id,code,name,description,price_pkr,duration_minutes) values
 (auth.uid(),'consultation','Dental consultation','A first conversation about your dental needs.',1500,30),
 (auth.uid(),'cleaning','Dental cleaning','A routine professional cleaning and check-in.',3500,45),
 (auth.uid(),'scaling','Dental scaling','Ask our team about a scaling appointment.',4500,45),
 (auth.uid(),'whitening','Teeth whitening','Ask our team about a brighter smile.',12000,60),
 (auth.uid(),'alignment','Smile alignment consultation','Explore your options with our clinic team.',2500,30)
 on conflict(owner_id,code) do nothing;
end $$;
revoke all on function public.seed_demo_catalog() from public,anon;
grant execute on function public.seed_demo_catalog() to authenticated;
