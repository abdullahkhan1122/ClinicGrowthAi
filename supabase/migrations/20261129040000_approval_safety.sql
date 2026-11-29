-- Bind approval to the message and recipient. RLS still limits each workspace.
alter table public.followups add column if not exists approved_phone text;
alter table public.followups drop constraint if exists followups_status_check;
alter table public.followups add constraint followups_status_check check(status in ('draft','approved','rejected','simulated','sending','accepted','delivered','failed','unknown'));
create or replace function public.guard_followup_approval() returns trigger language plpgsql set search_path=public as $$
declare inquiry public.inquiries%rowtype; service_request boolean;
begin
 service_request := coalesce(auth.role(),'')='service_role';
 if tg_op='INSERT' then
  if not service_request and new.status <> 'draft' then raise exception 'Follow-ups must start as drafts'; end if;
  new.approved_phone:=null;
  return new;
 end if;
 if new.owner_id is distinct from old.owner_id or new.inquiry_id is distinct from old.inquiry_id then raise exception 'Follow-up ownership and inquiry cannot be changed'; end if;
 if old.status <> 'draft' and new.message is distinct from old.message then raise exception 'Approved or dispatched messages cannot be edited; create a new draft'; end if;
 if not service_request and new.approved_phone is distinct from old.approved_phone then raise exception 'Approval recipient is managed by the database'; end if;
 if new.status is distinct from old.status then
  if old.status='draft' and new.status='approved' then
   select * into inquiry from public.inquiries where id=new.inquiry_id and owner_id=new.owner_id;
   if not found or not inquiry.contact_permission or inquiry.opted_out or inquiry.clinical_review or inquiry.status='closed' then raise exception 'Inquiry is not eligible for approval'; end if;
   if inquiry.last_followup_at is not null and (inquiry.last_followup_at > now() or inquiry.last_followup_at > now()-interval '48 hours') then raise exception 'A recent follow-up prevents approval'; end if;
   new.approved_phone:=inquiry.phone;
  elsif old.status='draft' and new.status='rejected' then null;
  elsif old.status='approved' and new.status='draft' then new.approved_phone:=null;
  elsif old.status='approved' and new.status='simulated' then
   select * into inquiry from public.inquiries where id=new.inquiry_id and owner_id=new.owner_id;
   if not found or inquiry.demo_key is null or not inquiry.contact_permission or inquiry.opted_out or inquiry.clinical_review or inquiry.status='closed' then raise exception 'Only eligible fictional inquiries can be simulated'; end if;
   if inquiry.phone is distinct from old.approved_phone then raise exception 'Recipient changed after approval'; end if;
  elsif old.status='approved' and new.status='sending' then null;
  elsif service_request and old.status='sending' and new.status in ('accepted','failed','unknown') then null;
  elsif service_request and old.status='accepted' and new.status in ('delivered','failed') then null;
  else raise exception 'Invalid or unauthorized follow-up transition';
  end if;
 end if;
 return new;
end $$;
drop trigger if exists followup_approval_guard on public.followups;
create trigger followup_approval_guard before insert or update on public.followups for each row execute function public.guard_followup_approval();
-- Revalidate the exact recipient and contact conditions under lock before a real dispatch.
create or replace function public.claim_whatsapp_send(p_followup_id uuid) returns table(phone text, message text) language plpgsql security invoker set search_path=public as $$
declare f public.followups%rowtype; i public.inquiries%rowtype;
begin
 select * into f from public.followups where id=p_followup_id and owner_id=auth.uid() for update;
 if not found or f.status <> 'approved' then raise exception 'Draft is not approved or already claimed'; end if;
 select * into i from public.inquiries where id=f.inquiry_id and owner_id=auth.uid() for update;
 if not found or i.source <> 'WhatsApp' or i.phone is null or i.demo_key is not null or i.external_message_id is null or not i.safety_reviewed or not i.contact_permission or i.opted_out or i.clinical_review or i.status='closed' then raise exception 'Inquiry is not eligible'; end if;
 if i.phone is distinct from f.approved_phone then raise exception 'Recipient changed after approval'; end if;
 if i.created_at < now()-interval '24 hours' or i.created_at>now() then raise exception 'Customer service window expired'; end if;
 if i.last_followup_at is not null and i.last_followup_at > now()-interval '48 hours' then raise exception 'Recent follow-up'; end if;
 if exists(select 1 from public.followups where inquiry_id=i.id and id<>f.id and status in ('sending','accepted','delivered','unknown')) then raise exception 'Another message has already been sent or is in progress'; end if;
 update public.followups set status='sending',updated_at=now() where id=f.id;
 return query select i.phone,f.message;
end $$;
revoke all on function public.claim_whatsapp_send(uuid) from public,anon;
grant execute on function public.claim_whatsapp_send(uuid) to authenticated;
