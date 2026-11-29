-- Synthetic demo workspace. Each authenticated user owns only their own rows.
create extension if not exists pgcrypto;
create table public.inquiries (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 demo_key text not null, patient_name text not null, service text not null, source text not null,
 original_message text not null, language text not null default 'English', contact_permission boolean not null default false,
 opted_out boolean not null default false, clinical_review boolean not null default false, last_followup_at timestamptz,
 created_at timestamptz not null default now(), unique(owner_id,demo_key)
);
create table public.clinic_policies (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 content text not null, unique(owner_id,content)
);
create table public.followups (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 inquiry_id uuid not null references public.inquiries(id) on delete cascade, message text not null,
 status text not null default 'draft' check(status in ('draft','approved','simulated')),
 created_at timestamptz not null default now()
);
create index inquiries_owner_idx on public.inquiries(owner_id);
create index followups_owner_idx on public.followups(owner_id);
alter table public.inquiries enable row level security;
alter table public.clinic_policies enable row level security;
alter table public.followups enable row level security;
revoke all on public.inquiries, public.clinic_policies, public.followups from anon, authenticated;
grant select, insert, update, delete on public.inquiries, public.clinic_policies, public.followups to authenticated;
create policy inquiry_owner on public.inquiries for all to authenticated using (owner_id=auth.uid()) with check (owner_id=auth.uid());
create policy policy_owner on public.clinic_policies for all to authenticated using (owner_id=auth.uid()) with check (owner_id=auth.uid());
create policy followup_owner on public.followups for all to authenticated using (owner_id=auth.uid()) with check (owner_id=auth.uid() and exists (select 1 from public.inquiries i where i.id=inquiry_id and i.owner_id=auth.uid()));
create or replace function public.seed_demo() returns void language plpgsql security invoker set search_path = public as $$
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 insert into public.inquiries(owner_id,demo_key,patient_name,service,source,original_message,language,contact_permission,opted_out,clinical_review,last_followup_at) values
 (auth.uid(),'1','Ayesha Khan','Dental cleaning','Website','Hi! I wanted to ask about a dental cleaning appointment. Do you have any openings this week?','English',true,false,false,null),
 (auth.uid(),'2','Hassan Ali','Teeth whitening','WhatsApp','Assalam o Alaikum, teeth whitening ki appointment aur price bata dein.','Roman Urdu',true,false,false,null),
 (auth.uid(),'3','Sara Ahmed','Consultation','Instagram','Please do not contact me again.','English',false,true,false,null),
 (auth.uid(),'4','Bilal Mahmood','Dental consultation','Phone','I have a painful swelling. What treatment should I take?','English',true,false,true,null),
 (auth.uid(),'5','Fatima Noor','Dental cleaning','Website','Can I book a cleaning in the afternoon?','English',true,false,false,now()-interval '5 hours') on conflict(owner_id,demo_key) do nothing;
 insert into public.clinic_policies(owner_id,content) values (auth.uid(),'BrightSmile is a fictional clinic in Rawalpindi. Dental cleaning costs PKR 3,500; teeth whitening costs PKR 12,000; consultation costs PKR 1,500. Do not promise availability. Respect opt-outs and do not follow up within 48 hours. Refer clinical concerns to qualified staff. All messages are simulated.') on conflict do nothing;
end $$;
revoke all on function public.seed_demo() from public, anon;
grant execute on function public.seed_demo() to authenticated;
