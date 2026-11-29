-- Simulations are separate records: they never change the approved draft or send a message.
create table if not exists public.followup_simulations (
 id uuid primary key default gen_random_uuid(),owner_id uuid not null references auth.users(id) on delete cascade,
 inquiry_id uuid not null references public.inquiries(id) on delete cascade,
 followup_id uuid not null references public.followups(id) on delete cascade,
 created_at timestamptz not null default now()
);
alter table public.followup_simulations enable row level security;
revoke all on public.followup_simulations from public,anon,authenticated;
grant select on public.followup_simulations to authenticated;
drop policy if exists followup_simulations_read on public.followup_simulations;
create policy followup_simulations_read on public.followup_simulations for select to authenticated using(owner_id=auth.uid());
create or replace function public.simulate_approved_followup(p_followup uuid) returns uuid language plpgsql security definer set search_path=public as $$
declare f public.followups%rowtype; i public.inquiries%rowtype; result uuid;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 select * into f from public.followups where id=p_followup and owner_id=auth.uid() for update;
 if not found or f.status<>'approved' then raise exception 'Approved draft required'; end if;
 select * into i from public.inquiries where id=f.inquiry_id and owner_id=auth.uid() for update;
 if not found or not i.contact_permission or i.opted_out or i.clinical_review or i.status='closed' then raise exception 'Inquiry is not eligible'; end if;
 if lower(trim(i.source))='whatsapp' and coalesce(i.last_whatsapp_message_id,i.external_message_id) is distinct from f.approved_whatsapp_message_id then raise exception 'New message requires reapproval'; end if;
 insert into public.followup_simulations(owner_id,inquiry_id,followup_id) values(auth.uid(),i.id,f.id) returning id into result;
 insert into public.clinic_activity(owner_id,inquiry_id,kind,status) values(auth.uid(),i.id,'followup_simulation','simulated');
 return result;
end $$;
revoke all on function public.simulate_approved_followup(uuid) from public,anon;
grant execute on function public.simulate_approved_followup(uuid) to authenticated;
