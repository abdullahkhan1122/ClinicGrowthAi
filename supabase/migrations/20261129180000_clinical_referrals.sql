-- A separate, auditable referral path. This does not clear clinical review or modify routine follow-ups.
create table if not exists public.clinical_referral_sends (
 id uuid primary key default gen_random_uuid(),owner_id uuid not null references auth.users(id) on delete cascade,
 inquiry_id uuid not null references public.inquiries(id) on delete cascade,channel text not null check(channel in ('email','whatsapp')),
 recipient text not null,status text not null default 'sending' check(status in ('sending','accepted','delivered','failed','unknown')),
 provider_message_id text,created_at timestamptz not null default now(),updated_at timestamptz not null default now()
);
alter table public.clinical_referral_sends enable row level security;
revoke all on public.clinical_referral_sends from public,anon,authenticated;
grant select on public.clinical_referral_sends to authenticated;
grant all on public.clinical_referral_sends to service_role;
drop policy if exists clinical_referrals_read on public.clinical_referral_sends;
create policy clinical_referrals_read on public.clinical_referral_sends for select to authenticated using(owner_id=auth.uid());
create or replace function public.claim_clinical_referral(p_owner uuid,p_inquiry uuid,p_channel text,p_recipient text)
returns uuid language plpgsql security definer set search_path=public as $$
declare i inquiries%rowtype; result uuid;
begin
 if coalesce(auth.role(),'')<>'service_role' then raise exception 'Server access required'; end if;
 select * into i from inquiries where id=p_inquiry and owner_id=p_owner for update;
 if not found or not i.clinical_review or not i.contact_permission or i.opted_out or i.status='closed' then raise exception 'Referral not eligible'; end if;
 if exists(select 1 from clinical_referral_sends where inquiry_id=i.id and status in ('sending','accepted','delivered','unknown')) then raise exception 'Referral already sent or in progress'; end if;
 if p_channel='email' then
  if i.email is null or i.email is distinct from p_recipient or (lower(trim(i.source))='whatsapp' and not i.email_reply_consent) then raise exception 'Email not eligible'; end if;
  if i.demo_key is not null and (i.demo_key not like 'test-suite-2026-%' or lower(trim(i.email)) not in ('abdullah.khan.aa7@gmail.com','batman.aa7@gmail.com')) then raise exception 'Test recipient not allowed'; end if;
 elsif p_channel='whatsapp' then
  if i.phone is null or i.phone is distinct from p_recipient then raise exception 'Phone changed'; end if;
  if i.demo_key is not null then
   if i.demo_key not like 'test-suite-2026-%' or i.phone<>'+923379672148' or not exists(select 1 from whatsapp_intake_sessions s join inquiries w on w.id=s.inquiry_id and w.owner_id=s.owner_id where s.owner_id=p_owner and s.phone=i.phone and s.stage='complete' and w.contact_permission and not w.opted_out and s.last_inbound_at>=now()-interval '24 hours' and s.last_inbound_at<=now()+interval '5 minutes') then raise exception 'Active test conversation required'; end if;
  elsif lower(trim(i.source))<>'whatsapp' or i.external_message_id is null or i.last_whatsapp_at is null or i.last_whatsapp_at<now()-interval '24 hours' or i.last_whatsapp_at>now()+interval '5 minutes' then raise exception 'WhatsApp window unavailable'; end if;
 else raise exception 'Invalid channel'; end if;
 insert into clinical_referral_sends(owner_id,inquiry_id,channel,recipient) values(p_owner,p_inquiry,p_channel,p_recipient) returning id into result;
 insert into clinic_activity(owner_id,inquiry_id,kind,status) values(p_owner,p_inquiry,'clinical_referral','sending');
 return result;
end $$;
revoke all on function public.claim_clinical_referral(uuid,uuid,text,text) from public,anon,authenticated;
grant execute on function public.claim_clinical_referral(uuid,uuid,text,text) to service_role;
