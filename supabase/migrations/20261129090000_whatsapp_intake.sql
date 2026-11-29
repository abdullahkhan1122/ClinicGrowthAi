-- Guided WhatsApp intake for a configured clinic. No messages are sent by this migration.
alter table public.inquiries add column if not exists last_whatsapp_at timestamptz;
alter table public.inquiries add column if not exists email_reply_consent boolean not null default false;
alter table public.inquiries add column if not exists last_whatsapp_message_id text;
alter table public.followups add column if not exists approved_whatsapp_message_id text;
create table if not exists public.whatsapp_intake_sessions (
 id uuid primary key default gen_random_uuid(),owner_id uuid not null references auth.users(id) on delete cascade,
 phone text not null,stage text not null check(stage in ('name','service','question','email','consent','complete','stopped')),
 patient_name text,service_code text,service_name text,service_options jsonb not null default '[]',question text,email text,
 inquiry_id uuid references public.inquiries(id) on delete set null,last_inbound_at timestamptz,last_inbound_id uuid,clinical_cue boolean not null default false,
 created_at timestamptz not null default now(),updated_at timestamptz not null default now(),unique(owner_id,phone)
);
create table if not exists public.whatsapp_inbound_messages (
 id uuid primary key default gen_random_uuid(),owner_id uuid not null references auth.users(id) on delete cascade,
 session_id uuid not null references public.whatsapp_intake_sessions(id) on delete cascade,inquiry_id uuid references public.inquiries(id) on delete cascade,
 provider_message_id text not null unique,body text not null,received_at timestamptz not null,created_at timestamptz not null default now()
);
create table if not exists public.whatsapp_intake_outbox (
 id uuid primary key default gen_random_uuid(),owner_id uuid not null references auth.users(id) on delete cascade,
 session_id uuid not null references public.whatsapp_intake_sessions(id) on delete cascade,
 inbound_message_id uuid not null unique references public.whatsapp_inbound_messages(id) on delete cascade,
 phone text not null,body text not null,status text not null default 'pending' check(status in ('pending','sending','accepted','delivered','failed','unknown','cancelled')),
 provider_message_id text unique,created_at timestamptz not null default now(),updated_at timestamptz not null default now()
);
alter table public.whatsapp_intake_sessions enable row level security;
alter table public.whatsapp_inbound_messages enable row level security;
alter table public.whatsapp_intake_outbox enable row level security;
revoke all on public.whatsapp_intake_sessions,public.whatsapp_inbound_messages,public.whatsapp_intake_outbox from public,anon,authenticated;
grant select on public.whatsapp_intake_sessions,public.whatsapp_inbound_messages,public.whatsapp_intake_outbox to authenticated;
grant all on public.whatsapp_intake_sessions,public.whatsapp_inbound_messages,public.whatsapp_intake_outbox to service_role;
drop policy if exists whatsapp_sessions_read on public.whatsapp_intake_sessions;
create policy whatsapp_sessions_read on public.whatsapp_intake_sessions for select to authenticated using(owner_id=auth.uid());
drop policy if exists whatsapp_inbound_read on public.whatsapp_inbound_messages;
create policy whatsapp_inbound_read on public.whatsapp_inbound_messages for select to authenticated using(owner_id=auth.uid());
drop policy if exists whatsapp_outbox_read on public.whatsapp_intake_outbox;
create policy whatsapp_outbox_read on public.whatsapp_intake_outbox for select to authenticated using(owner_id=auth.uid());
create index if not exists whatsapp_inbound_inquiry_time_idx on public.whatsapp_inbound_messages(inquiry_id,received_at desc);

-- One signed inbound event advances at most one step; a duplicate ID cannot enqueue a second prompt.
create or replace function public.process_whatsapp_intake(p_owner uuid,p_phone text,p_message_id text,p_text text,p_received_at timestamptz,p_clinical boolean)
returns table(outbox_id uuid) language plpgsql security definer set search_path=public as $$
declare sess public.whatsapp_intake_sessions%rowtype; inbound_id uuid; prompt text; selected_code text; selected_name text; options jsonb; option_text text; created_inquiry uuid; out_id uuid; cleaned text;
begin
 if coalesce(auth.role(),'')<>'service_role' then raise exception 'Server access required'; end if;
 if p_owner is null or p_phone !~ '^[+][0-9]{7,15}$' or p_message_id is null or length(p_message_id)>255 or p_text is null or length(p_text)>2000 or p_received_at is null or p_received_at>now()+interval '5 minutes' or p_received_at<now()-interval '24 hours' then raise exception 'Invalid or expired event'; end if;
 cleaned:=trim(p_text);
 perform pg_advisory_xact_lock(hashtextextended(p_owner::text||':'||p_phone,0));
 if exists(select 1 from public.whatsapp_inbound_messages where provider_message_id=p_message_id) then
  return query select o.id from public.whatsapp_intake_outbox o join public.whatsapp_inbound_messages m on m.id=o.inbound_message_id where m.provider_message_id=p_message_id and o.status='pending';return;
 end if;
 select * into sess from public.whatsapp_intake_sessions where owner_id=p_owner and phone=p_phone for update;
 if not found then
  insert into public.whatsapp_intake_sessions(owner_id,phone,stage,last_inbound_at,clinical_cue) values(p_owner,p_phone,'name',p_received_at,coalesce(p_clinical,false)) returning * into sess;
  insert into public.whatsapp_inbound_messages(owner_id,session_id,provider_message_id,body,received_at) values(p_owner,sess.id,p_message_id,left(cleaned,2000),p_received_at) returning id into inbound_id;
  update public.whatsapp_intake_sessions set last_inbound_id=inbound_id where id=sess.id;
  if cleaned ~* '^[[:space:]]*(stop|unsubscribe|opt[[:space:]]*out)[[:space:]]*[.!]?$' then
   update public.whatsapp_intake_sessions set stage='stopped' where id=sess.id;
   update public.inquiries set opted_out=true,contact_permission=false,updated_at=now() where owner_id=p_owner and phone=p_phone;
   return;
  end if;
  prompt:='Hello! This is the clinic inquiry assistant. What name should we use? Please do not share medical details. Reply STOP at any time to stop messages.';
 else
  insert into public.whatsapp_inbound_messages(owner_id,session_id,inquiry_id,provider_message_id,body,received_at) values(p_owner,sess.id,sess.inquiry_id,p_message_id,left(cleaned,2000),p_received_at) returning id into inbound_id;
  if cleaned ~* '^[[:space:]]*(stop|unsubscribe|opt[[:space:]]*out)[[:space:]]*[.!]?$' then
   update public.whatsapp_intake_sessions set stage='stopped',last_inbound_at=greatest(last_inbound_at,p_received_at),updated_at=now() where id=sess.id;
   update public.whatsapp_intake_outbox set status='cancelled',updated_at=now() where session_id=sess.id and status='pending';
   update public.inquiries set opted_out=true,contact_permission=false,updated_at=now() where owner_id=p_owner and phone=p_phone;
   return;
  end if;
  if sess.last_inbound_at is not null and p_received_at<sess.last_inbound_at then return; end if;
  update public.whatsapp_intake_sessions set last_inbound_at=p_received_at,last_inbound_id=inbound_id,clinical_cue=clinical_cue or coalesce(p_clinical,false),updated_at=now() where id=sess.id;
  if sess.stage='stopped' then return; end if;
  if sess.stage='complete' then
   update public.inquiries set last_whatsapp_at=p_received_at,last_whatsapp_message_id=p_message_id,updated_at=now() where id=sess.inquiry_id and owner_id=p_owner;
   if not coalesce(p_clinical,false) then return;end if;
  elsif sess.stage='name' then
   if length(cleaned)<2 or length(cleaned)>100 or cleaned ~ '@' or cleaned ~ '[0-9]{5}' then prompt:='Please reply with your name (2–100 characters), without contact or medical details.';
   else
    select coalesce(jsonb_agg(jsonb_build_object('position',q.position,'code',q.code,'name',q.name) order by q.position),'[]'::jsonb) into options from (select row_number() over(order by name,code) as position,code,name from public.clinic_services where owner_id=p_owner and active order by name,code limit 10) q;
    if jsonb_array_length(options)=0 then prompt:='There are no services configured. Please contact the clinic team for help.';
    else
     select string_agg((item->>'position')||'. '||(item->>'name'),E'\n' order by (item->>'position')::int) into option_text from jsonb_array_elements(options) item;
     update public.whatsapp_intake_sessions set patient_name=cleaned,service_options=options,stage='service' where id=sess.id;
     prompt:='Choose a service by replying with its number:'||E'\n'||option_text;
    end if;
   end if;
  elsif sess.stage='service' then
   select item->>'code',item->>'name' into selected_code,selected_name from jsonb_array_elements(sess.service_options) item where item->>'position'=cleaned or lower(item->>'name')=lower(cleaned) limit 1;
   if selected_code is null or not exists(select 1 from public.clinic_services where owner_id=p_owner and code=selected_code and active and name=selected_name) then prompt:='Please choose one of the service numbers shown. If the service is no longer available, contact the clinic team.';
   else update public.whatsapp_intake_sessions set service_code=selected_code,service_name=selected_name,stage='question' where id=sess.id;prompt:='What would you like to ask about this service? Please do not include medical details.';end if;
  elsif sess.stage='question' then
   if length(cleaned)<5 or length(cleaned)>1000 then prompt:='Please enter your question in 5–1,000 characters, without medical details.';
   else update public.whatsapp_intake_sessions set question=cleaned,stage='email' where id=sess.id;prompt:='What email address should the clinic use? Reply SKIP if you prefer not to provide one.';end if;
  elsif sess.stage='email' then
   if upper(cleaned)='SKIP' then update public.whatsapp_intake_sessions set email=null,stage='consent' where id=sess.id;prompt:='May the clinic contact you on WhatsApp about this inquiry? Reply YES or NO.';
   elsif length(cleaned)<=254 and cleaned ~* '^[A-Z0-9.!#$%&''*+/=?^_`{|}~-]+@[A-Z0-9-]+([.][A-Z0-9-]+)+$' then update public.whatsapp_intake_sessions set email=lower(cleaned),stage='consent' where id=sess.id;prompt:='May the clinic contact you on WhatsApp or the email address you provided about this inquiry? Reply YES or NO.';
   else prompt:='Please enter a valid email address, or reply SKIP.';end if;
  elsif sess.stage='consent' then
   if upper(cleaned)='NO' then update public.whatsapp_intake_sessions set stage='stopped' where id=sess.id;return;
   elsif upper(cleaned)<>'YES' then prompt:='Please reply YES or NO.';
   elsif not exists(select 1 from public.clinic_services where owner_id=p_owner and code=sess.service_code and name=sess.service_name and active) then update public.whatsapp_intake_sessions set stage='stopped' where id=sess.id;prompt:='That service is no longer available. Please contact the clinic team.';
   else
    insert into public.inquiries(owner_id,patient_name,service,source,original_message,phone,email,external_message_id,last_whatsapp_at,last_whatsapp_message_id,contact_permission,email_reply_consent,clinical_review,safety_reviewed)
    values(p_owner,sess.patient_name,sess.service_name,'WhatsApp',sess.question,p_phone,sess.email,p_message_id,p_received_at,p_message_id,true,sess.email is not null,(sess.clinical_cue or coalesce(p_clinical,false)),false) returning id into created_inquiry;
    update public.whatsapp_intake_sessions set inquiry_id=created_inquiry,stage='complete' where id=sess.id;
    update public.whatsapp_inbound_messages set inquiry_id=created_inquiry where session_id=sess.id;
    prompt:='Thank you. Your inquiry has been recorded for the clinic team to review.';
   end if;
  end if;
 end if;
 -- Escalate symptom/safety cues immediately rather than forcing the patient through the intake steps.
 if coalesce(p_clinical,false) then
  if sess.inquiry_id is null then
   insert into public.inquiries(owner_id,patient_name,service,source,original_message,phone,external_message_id,last_whatsapp_at,last_whatsapp_message_id,contact_permission,email_reply_consent,clinical_review,safety_reviewed)
   values(p_owner,coalesce(sess.patient_name,'WhatsApp contact'),coalesce(sess.service_name,'Not specified'),'WhatsApp',left(cleaned,2000),p_phone,p_message_id,p_received_at,p_message_id,false,false,true,false) returning id into created_inquiry;
   update public.whatsapp_intake_sessions set inquiry_id=created_inquiry,stage='complete',clinical_cue=true,updated_at=now() where id=sess.id;
   update public.whatsapp_inbound_messages set inquiry_id=created_inquiry where session_id=sess.id and inquiry_id is null;
  else
   update public.inquiries set clinical_review=true,last_whatsapp_at=p_received_at,last_whatsapp_message_id=p_message_id,updated_at=now() where id=sess.inquiry_id and owner_id=p_owner;
  end if;
  prompt:='This assistant cannot provide clinical advice. If you have difficulty breathing or swallowing, severe swelling, or are in immediate danger, seek emergency care now. Otherwise, please contact a qualified clinician promptly; do not wait for an automated reply.';
 end if;
 if prompt is not null then insert into public.whatsapp_intake_outbox(owner_id,session_id,inbound_message_id,phone,body) values(p_owner,sess.id,inbound_id,p_phone,prompt) returning id into out_id;return query select out_id;end if;
end $$;
revoke all on function public.process_whatsapp_intake(uuid,text,text,text,timestamptz,boolean) from public,anon,authenticated;
grant execute on function public.process_whatsapp_intake(uuid,text,text,text,timestamptz,boolean) to service_role;

-- Reapproval is required if a WhatsApp patient sends a new message.
create or replace function public.guard_followup_approval() returns trigger language plpgsql set search_path=public as $$
declare inquiry public.inquiries%rowtype; service_request boolean;
begin
 service_request := coalesce(auth.role(),'')='service_role';
 if tg_op='INSERT' then
  if not service_request and new.status <> 'draft' then raise exception 'Follow-ups must start as drafts'; end if;
  new.approved_phone:=null;
  new.approved_email:=null;
  new.approved_whatsapp_message_id:=null;
  return new;
 end if;
 if new.owner_id is distinct from old.owner_id or new.inquiry_id is distinct from old.inquiry_id then raise exception 'Follow-up ownership and inquiry cannot be changed'; end if;
 if old.status <> 'draft' and new.message is distinct from old.message then raise exception 'Approved or dispatched messages cannot be edited; create a new draft'; end if;
 if not service_request and (new.approved_phone is distinct from old.approved_phone or new.approved_email is distinct from old.approved_email or new.approved_whatsapp_message_id is distinct from old.approved_whatsapp_message_id) then raise exception 'Approval recipient is managed by the database'; end if;
 if new.status is distinct from old.status then
  if old.status='draft' and new.status='approved' then
   select * into inquiry from public.inquiries where id=new.inquiry_id and owner_id=new.owner_id;
   if not found or not inquiry.contact_permission or inquiry.opted_out or inquiry.clinical_review or inquiry.status='closed' then raise exception 'Inquiry is not eligible for approval'; end if;
   if inquiry.last_followup_at is not null and (inquiry.last_followup_at > now() or inquiry.last_followup_at > now()-interval '48 hours') then raise exception 'A recent follow-up prevents approval'; end if;
   new.approved_phone:=inquiry.phone;
   new.approved_email:=inquiry.email;
   new.approved_whatsapp_message_id:=case when lower(trim(inquiry.source))='whatsapp' then coalesce(inquiry.last_whatsapp_message_id,inquiry.external_message_id) else null end;
  elsif old.status='draft' and new.status='rejected' then null;
  elsif old.status='approved' and new.status='draft' then new.approved_phone:=null; new.approved_email:=null; new.approved_whatsapp_message_id:=null;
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

-- A prompt is claimed once. Unknown provider outcomes are never retried automatically.
create or replace function public.claim_whatsapp_intake_prompt(p_outbox_id uuid)
returns table(phone text,body text) language plpgsql security definer set search_path=public as $$
declare o public.whatsapp_intake_outbox%rowtype; s public.whatsapp_intake_sessions%rowtype;
begin
 if coalesce(auth.role(),'')<>'service_role' then raise exception 'Server access required'; end if;
 select * into o from public.whatsapp_intake_outbox where id=p_outbox_id for update;
 if not found or o.status<>'pending' then return; end if;
 select * into s from public.whatsapp_intake_sessions where id=o.session_id for update;
 if not found or s.stage='stopped' or s.last_inbound_at is null or s.last_inbound_id is distinct from o.inbound_message_id or s.last_inbound_at>now()+interval '5 minutes' or s.last_inbound_at<now()-interval '24 hours' then update public.whatsapp_intake_outbox set status='cancelled',updated_at=now() where id=o.id;return;end if;
 update public.whatsapp_intake_outbox set status='sending',updated_at=now() where id=o.id;
 return query select o.phone,o.body;
end $$;
revoke all on function public.claim_whatsapp_intake_prompt(uuid) from public,anon,authenticated;
grant execute on function public.claim_whatsapp_intake_prompt(uuid) to service_role;

-- Send to the most recently verified inbound WhatsApp message, within the 24-hour window.
create or replace function public.claim_whatsapp_send(p_followup_id uuid) returns table(phone text,message text) language plpgsql security invoker set search_path=public as $$
declare f public.followups%rowtype; i public.inquiries%rowtype; last_inbound timestamptz;
begin
 select * into f from public.followups where id=p_followup_id and owner_id=auth.uid() for update;
 if not found or f.status<>'approved' then raise exception 'Draft is not approved or already claimed';end if;
 select * into i from public.inquiries where id=f.inquiry_id and owner_id=auth.uid() for update;
 if not found or i.source<>'WhatsApp' or i.phone is null or i.demo_key is not null or i.external_message_id is null or not i.safety_reviewed or not i.contact_permission or i.opted_out or i.clinical_review or i.status='closed' then raise exception 'Inquiry is not eligible';end if;
 if i.phone is distinct from f.approved_phone then raise exception 'Recipient changed after approval';end if;
 if coalesce(i.last_whatsapp_message_id,i.external_message_id) is distinct from f.approved_whatsapp_message_id then raise exception 'New patient message requires reapproval';end if;
 last_inbound:=coalesce(i.last_whatsapp_at,i.created_at);
 if last_inbound<now()-interval '24 hours' or last_inbound>now()+interval '5 minutes' then raise exception 'Customer service window expired';end if;
 if i.last_followup_at is not null and (i.last_followup_at>now() or i.last_followup_at>now()-interval '48 hours') then raise exception 'Recent follow-up';end if;
 if exists(select 1 from public.followups where inquiry_id=i.id and id<>f.id and status in ('sending','accepted','delivered','unknown')) then raise exception 'Another message has already been sent or is in progress';end if;
 update public.followups set status='sending',updated_at=now() where id=f.id;
 return query select i.phone,f.message;
end $$;
revoke all on function public.claim_whatsapp_send(uuid) from public,anon;
grant execute on function public.claim_whatsapp_send(uuid) to authenticated;

-- Email can be selected for a WhatsApp inquiry only with explicit email contact consent.
create or replace function public.claim_email_send(p_followup_id uuid,p_owner_id uuid) returns table(email text,message text) language plpgsql security definer set search_path=public as $$
declare f public.followups%rowtype; i public.inquiries%rowtype;
begin
 if coalesce(auth.role(),'')<>'service_role' then raise exception 'Server access required';end if;
 select * into f from public.followups where id=p_followup_id and owner_id=p_owner_id for update;
 if not found or f.status<>'approved' then raise exception 'Draft is not approved or already claimed';end if;
 select * into i from public.inquiries where id=f.inquiry_id and owner_id=p_owner_id for update;
 if not found or (lower(trim(i.source))='whatsapp' and not i.email_reply_consent) or i.email is null or length(trim(i.email))=0 or i.demo_key is not null or not i.safety_reviewed or not i.contact_permission or i.opted_out or i.clinical_review or i.status='closed' then raise exception 'Inquiry is not eligible for email';end if;
 if i.email is distinct from f.approved_email then raise exception 'Recipient changed after approval';end if;
 if lower(trim(i.source))='whatsapp' and coalesce(i.last_whatsapp_message_id,i.external_message_id) is distinct from f.approved_whatsapp_message_id then raise exception 'New patient message requires reapproval';end if;
 if i.last_followup_at is not null and (i.last_followup_at>now() or i.last_followup_at>now()-interval '48 hours') then raise exception 'Recent follow-up';end if;
 if exists(select 1 from public.followups where inquiry_id=i.id and id<>f.id and status in ('sending','accepted','delivered','unknown')) then raise exception 'Another message has already been sent or is in progress';end if;
 update public.followups set status='sending',updated_at=now() where id=f.id;
 return query select i.email,f.message;
end $$;
revoke all on function public.claim_email_send(uuid,uuid) from public,anon,authenticated;
grant execute on function public.claim_email_send(uuid,uuid) to service_role;
