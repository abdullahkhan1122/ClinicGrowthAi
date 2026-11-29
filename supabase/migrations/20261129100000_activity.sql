-- Record workflow transitions without storing patient messages or contact details.
create table if not exists public.clinic_activity (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 inquiry_id uuid references public.inquiries(id) on delete set null,
 kind text not null, status text, occurred_at timestamptz not null default now()
);
alter table public.clinic_activity enable row level security;
revoke all on public.clinic_activity from public,anon,authenticated;
grant select on public.clinic_activity to authenticated;
grant all on public.clinic_activity to service_role;
drop policy if exists clinic_activity_read on public.clinic_activity;
create policy clinic_activity_read on public.clinic_activity for select to authenticated using (owner_id=auth.uid());
create index if not exists clinic_activity_owner_time_idx on public.clinic_activity(owner_id,occurred_at desc);
create or replace function public.record_clinic_activity() returns trigger language plpgsql security definer set search_path=public as $$
begin
 if tg_table_name='inquiries' and tg_op='INSERT' then
  insert into clinic_activity(owner_id,inquiry_id,kind,status) values(new.owner_id,new.id,'inquiry_received',new.source);
 elsif tg_table_name='followups' and tg_op='INSERT' then
  insert into clinic_activity(owner_id,inquiry_id,kind,status) values(new.owner_id,new.inquiry_id,'draft_created',new.status);
 elsif tg_table_name='followups' and tg_op='UPDATE' and new.status is distinct from old.status then
  insert into clinic_activity(owner_id,inquiry_id,kind,status) values(new.owner_id,new.inquiry_id,'followup_status',new.status);
 elsif tg_table_name='appointments' and (tg_op='INSERT' or new.status is distinct from old.status) then
  insert into clinic_activity(owner_id,inquiry_id,kind,status) values(new.owner_id,new.inquiry_id,'appointment_status',new.status);
 end if;
 return new;
end $$;
drop trigger if exists inquiry_activity on public.inquiries;
create trigger inquiry_activity after insert on public.inquiries for each row execute function public.record_clinic_activity();
drop trigger if exists followup_activity on public.followups;
create trigger followup_activity after insert or update of status on public.followups for each row execute function public.record_clinic_activity();
drop trigger if exists appointment_activity on public.appointments;
create trigger appointment_activity after insert or update of status on public.appointments for each row execute function public.record_clinic_activity();
