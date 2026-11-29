-- Intake is written only by the trusted server; an owner UUID selects the clinic.
alter table public.inquiries alter column demo_key drop not null;
alter table public.inquiries add column phone text;
alter table public.inquiries add column email text;
alter table public.inquiries add column external_message_id text unique;
alter table public.inquiries add column status text not null default 'new' check (status in ('new','drafted','approved','closed'));
alter table public.inquiries add column updated_at timestamptz not null default now();
alter table public.followups add column updated_at timestamptz not null default now();
-- A non-user-facing table used by the trusted intake endpoint for atomic throttling.
create table public.intake_rate_limits (bucket text primary key, count integer not null, expires_at timestamptz not null);
alter table public.intake_rate_limits enable row level security;
revoke all on public.intake_rate_limits from public, anon, authenticated;
create or replace function public.consume_intake_limit(p_bucket text) returns boolean language plpgsql security definer set search_path=public as $$
declare n integer;
begin
 insert into public.intake_rate_limits(bucket,count,expires_at) values(p_bucket,1,now()+interval '1 hour')
 on conflict(bucket) do update set count=case when intake_rate_limits.expires_at < now() then 1 else intake_rate_limits.count+1 end,
 expires_at=case when intake_rate_limits.expires_at < now() then now()+interval '1 hour' else intake_rate_limits.expires_at end returning count into n;
 return n<=10;
end $$;
revoke all on function public.consume_intake_limit(text) from public,anon,authenticated;
grant execute on function public.consume_intake_limit(text) to service_role;
alter table public.inquiries add column safety_reviewed boolean not null default false;
alter table public.followups drop constraint followups_status_check;
alter table public.followups add constraint followups_status_check check(status in ('draft','approved','simulated','sending','accepted','delivered','failed','unknown'));
alter table public.followups add column provider_message_id text unique;
-- Claim an approved message under a row lock; only customer-initiated WhatsApp conversations
-- within 24 hours are supported. An ambiguous send is never automatically retried.
create or replace function public.claim_whatsapp_send(p_followup_id uuid) returns table(phone text, message text) language plpgsql security invoker set search_path=public as $$
declare f public.followups%rowtype; i public.inquiries%rowtype;
begin
 select * into f from public.followups where id=p_followup_id and owner_id=auth.uid() for update;
 if not found or f.status <> 'approved' then raise exception 'Draft is not approved or already claimed'; end if;
 select * into i from public.inquiries where id=f.inquiry_id and owner_id=auth.uid() for update;
 if not found or i.source <> 'WhatsApp' or i.phone is null or not i.safety_reviewed or not i.contact_permission or i.opted_out or i.clinical_review then raise exception 'Inquiry is not eligible'; end if;
 if i.created_at < now()-interval '24 hours' or i.created_at>now() then raise exception 'Customer service window expired'; end if;
 if i.last_followup_at is not null and i.last_followup_at > now()-interval '48 hours' then raise exception 'Recent follow-up'; end if;
 if exists(select 1 from public.followups where inquiry_id=i.id and id<>f.id and status in ('sending','accepted','delivered','unknown')) then raise exception 'Another message has already been sent or is in progress'; end if;
 update public.followups set status='sending',updated_at=now() where id=f.id;
 return query select i.phone,f.message;
end $$;
revoke all on function public.claim_whatsapp_send(uuid) from public,anon;
grant execute on function public.claim_whatsapp_send(uuid) to authenticated;
