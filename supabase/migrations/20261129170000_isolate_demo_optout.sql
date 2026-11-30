-- Start a fresh WhatsApp inquiry after one minute of inactivity or a new Hi after an opt-out.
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
   update public.inquiries set opted_out=true,contact_permission=false,updated_at=now() where owner_id=p_owner and phone=p_phone and demo_key is null;
   return;
  end if;
  prompt:='Hello! This is the clinic inquiry assistant. What name should we use? Please do not share medical details. Reply STOP at any time to stop messages.';
 else
  -- STOP remains an opt-out even if the previous conversation is old.
  if ((sess.stage='complete' and sess.last_inbound_at is not null
       and p_received_at >= sess.last_inbound_at + interval '1 minute'
       and cleaned !~* '^[[:space:]]*(stop|unsubscribe|opt[[:space:]]*out)[[:space:]]*[.!]?$')
      or (sess.stage='stopped' and cleaned ~* '^hi[.!]?$'
          and (sess.last_inbound_at is null or p_received_at >= sess.last_inbound_at))) then
   update public.whatsapp_intake_outbox set status='cancelled',updated_at=now() where session_id=sess.id and status='pending';
   update public.whatsapp_intake_sessions set stage='name',patient_name=null,service_code=null,service_name=null,service_options='[]'::jsonb,question=null,email=null,inquiry_id=null,clinical_cue=false,updated_at=now() where id=sess.id returning * into sess;
   insert into public.whatsapp_inbound_messages(owner_id,session_id,provider_message_id,body,received_at) values(p_owner,sess.id,p_message_id,left(cleaned,2000),p_received_at) returning id into inbound_id;
   update public.whatsapp_intake_sessions set last_inbound_at=p_received_at,last_inbound_id=inbound_id,updated_at=now() where id=sess.id;
   prompt:='Hello again! Let us start a new inquiry. What name should we use? Please do not share medical details. Reply STOP at any time to stop messages.';
   if not coalesce(p_clinical,false) then
    insert into public.whatsapp_intake_outbox(owner_id,session_id,inbound_message_id,phone,body) values(p_owner,sess.id,inbound_id,p_phone,prompt) returning id into out_id;
    return query select out_id; return;
   end if;
   -- Clinical messages still take the existing immediate escalation path below.
  else
   insert into public.whatsapp_inbound_messages(owner_id,session_id,inquiry_id,provider_message_id,body,received_at) values(p_owner,sess.id,sess.inquiry_id,p_message_id,left(cleaned,2000),p_received_at) returning id into inbound_id;
  if cleaned ~* '^[[:space:]]*(stop|unsubscribe|opt[[:space:]]*out)[[:space:]]*[.!]?$' then
   update public.whatsapp_intake_sessions set stage='stopped',last_inbound_at=greatest(last_inbound_at,p_received_at),updated_at=now() where id=sess.id;
   update public.whatsapp_intake_outbox set status='cancelled',updated_at=now() where session_id=sess.id and status='pending';
   update public.inquiries set opted_out=true,contact_permission=false,updated_at=now() where owner_id=p_owner and phone=p_phone and demo_key is null;
   return;
  end if;
  if sess.last_inbound_at is not null and p_received_at<sess.last_inbound_at then return; end if;
  end if;
  update public.whatsapp_intake_sessions set last_inbound_at=p_received_at,last_inbound_id=inbound_id,clinical_cue=clinical_cue or coalesce(p_clinical,false),updated_at=now() where id=sess.id;
  if sess.stage='stopped' then return; end if;
  if sess.stage='complete' then
   update public.inquiries set last_whatsapp_at=p_received_at,last_whatsapp_message_id=p_message_id,updated_at=now() where id=sess.inquiry_id and owner_id=p_owner;
   if not coalesce(p_clinical,false) then prompt:='Thank you. Your message has been added to your inquiry for the clinic team to review.';end if;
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
    update public.whatsapp_inbound_messages set inquiry_id=created_inquiry where session_id=sess.id and inquiry_id is null;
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


-- Restore only the known fictional test suite; retain the intentionally opted-out case.
update public.inquiries set contact_permission=true,opted_out=false,updated_at=now() where demo_key ~ '^test-suite-2026-([1-9]|1[0-7]|19|20)$' and opted_out=true and contact_permission=false;
