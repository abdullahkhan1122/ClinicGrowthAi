-- Test-only sends: fixed owner-provided recipients and explicit staff-approved drafts.
create or replace function public.claim_demo_delivery(p_followup uuid,p_owner uuid,p_channel text)
returns table(recipient text,message text) language plpgsql security definer set search_path=public as $$
declare f public.followups%rowtype; i public.inquiries%rowtype; dest text;
begin
 if coalesce(auth.role(),'')<>'service_role' then raise exception 'Server access required'; end if;
 select * into f from followups where id=p_followup and owner_id=p_owner for update;
 if not found or f.status<>'approved' then raise exception 'Approved draft required'; end if;
 select * into i from inquiries where id=f.inquiry_id and owner_id=p_owner for update;
 if not found or i.demo_key not like 'test-suite-2026-%' or not i.contact_permission or i.opted_out or i.clinical_review or i.status='closed' then raise exception 'Demo inquiry not eligible'; end if;
 if p_channel='email' then
  if i.email is null or lower(trim(i.email)) not in ('abdullah.khan.aa7@gmail.com','batman.aa7@gmail.com') or i.email is distinct from f.approved_email then raise exception 'Test email not allowed or changed'; end if;
  dest:=i.email;
 elsif p_channel='whatsapp' then
  if i.phone is distinct from '+923379672148' or i.phone is distinct from f.approved_phone then raise exception 'Test phone not allowed or changed'; end if;
  if not exists(select 1 from whatsapp_intake_sessions s join inquiries w on w.id=s.inquiry_id and w.owner_id=s.owner_id where s.owner_id=p_owner and s.phone=i.phone and s.stage='complete' and w.contact_permission and not w.opted_out and not w.clinical_review and s.last_inbound_at>=now()-interval '24 hours' and s.last_inbound_at<=now()+interval '5 minutes') then raise exception 'An eligible recent WhatsApp conversation is required'; end if;
  dest:=i.phone;
 else raise exception 'Invalid channel'; end if;
 update followups set status='sending',updated_at=now() where id=f.id;
 return query select dest, '[DEMO TEST — fictional inquiry]'||E'\n\n'||f.message;
end $$;
revoke all on function public.claim_demo_delivery(uuid,uuid,text) from public,anon,authenticated;
grant execute on function public.claim_demo_delivery(uuid,uuid,text) to service_role;
