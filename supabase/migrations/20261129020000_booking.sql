-- Synthetic appointment coordination; no clinical information or real patient contact.
create table if not exists public.appointment_slots (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 starts_at timestamptz not null, ends_at timestamptz not null,
 status text not null default 'available' check(status in ('available','booked')),
 created_at timestamptz not null default now(), unique(owner_id,starts_at), check(ends_at>starts_at)
);
create table if not exists public.appointments (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 inquiry_id uuid not null references public.inquiries(id) on delete cascade,
 slot_id uuid not null references public.appointment_slots(id),
 patient_response text not null check(patient_response='simulated_acceptance'),
 status text not null default 'confirmed' check(status='confirmed'),
 created_at timestamptz not null default now(), unique(slot_id), unique(inquiry_id)
);
create table if not exists public.demo_patient_responses (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 inquiry_id uuid not null references public.inquiries(id) on delete cascade,
 slot_id uuid not null references public.appointment_slots(id),
 response text not null check(response='simulated_acceptance'), created_at timestamptz not null default now(), unique(inquiry_id)
);
alter table public.demo_patient_responses enable row level security;
revoke all on public.demo_patient_responses from anon,authenticated;
grant select on public.demo_patient_responses to authenticated;
drop policy if exists demo_response_read on public.demo_patient_responses;
create policy demo_response_read on public.demo_patient_responses for select to authenticated using(owner_id=auth.uid());
create index if not exists appointment_slots_owner_time_idx on public.appointment_slots(owner_id,starts_at);
alter table public.appointment_slots enable row level security;
alter table public.appointments enable row level security;
revoke all on public.appointment_slots,public.appointments from anon,authenticated;
grant select,insert on public.appointment_slots to authenticated;
grant select,insert on public.appointments to authenticated;
drop policy if exists slots_read on public.appointment_slots;
create policy slots_read on public.appointment_slots for select to authenticated using(owner_id=auth.uid());
drop policy if exists slots_create on public.appointment_slots;
create policy slots_create on public.appointment_slots for insert to authenticated with check(owner_id=auth.uid());
drop policy if exists appointments_read on public.appointments;
create policy appointments_read on public.appointments for select to authenticated using(owner_id=auth.uid());
-- Slot updates and appointment inserts are restricted to the booking function.
revoke insert on public.appointments from authenticated;
create or replace function public.seed_demo_slots() returns void language plpgsql security invoker set search_path=public as $$
declare base timestamp;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 base := date_trunc('day',now() at time zone 'Asia/Karachi') + interval '1 day';
 insert into public.appointment_slots(owner_id,starts_at,ends_at)
 select auth.uid(),(base + (d || ' days')::interval + (h || ' hours')::interval) at time zone 'Asia/Karachi',
 (base + (d || ' days')::interval + (h || ' hours')::interval + interval '45 minutes') at time zone 'Asia/Karachi'
 from generate_series(0,2) d cross join (values(10),(14)) as hours(h)
 on conflict(owner_id,starts_at) do nothing;
end $$;
revoke all on function public.seed_demo_slots() from public,anon;
grant execute on function public.seed_demo_slots() to authenticated;
create or replace function public.record_demo_patient_response(p_inquiry_id uuid,p_slot_id uuid)
returns void language plpgsql security definer set search_path=public as $$
declare inquiry public.inquiries%rowtype; slot public.appointment_slots%rowtype;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 select * into inquiry from public.inquiries where id=p_inquiry_id and owner_id=auth.uid() for update;
 if not found or inquiry.demo_key is null or not inquiry.contact_permission or inquiry.opted_out or inquiry.clinical_review then raise exception 'Inquiry is not eligible'; end if;
 if not exists(select 1 from public.followups where inquiry_id=inquiry.id and owner_id=auth.uid() and status='simulated') then raise exception 'Simulated approved follow-up required'; end if;
 select * into slot from public.appointment_slots where id=p_slot_id and owner_id=auth.uid();
 if not found or slot.status <> 'available' or slot.starts_at <= now() then raise exception 'Slot unavailable'; end if;
 if exists(select 1 from public.appointments where inquiry_id=inquiry.id) then raise exception 'Inquiry already booked'; end if;
 insert into public.demo_patient_responses(owner_id,inquiry_id,slot_id,response) values(auth.uid(),inquiry.id,slot.id,'simulated_acceptance')
 on conflict(inquiry_id) do update set slot_id=excluded.slot_id,created_at=now();
end $$;
revoke all on function public.record_demo_patient_response(uuid,uuid) from public,anon;
grant execute on function public.record_demo_patient_response(uuid,uuid) to authenticated;
-- Transaction checks ownership, synthetic-only scope, consent, simulated patient acceptance,
-- current slot availability, and uniqueness; row locking prevents concurrent double booking.
create or replace function public.confirm_demo_appointment(p_inquiry_id uuid,p_slot_id uuid,p_patient_accepted boolean)
returns uuid language plpgsql security definer set search_path=public as $$
declare inquiry public.inquiries%rowtype; slot public.appointment_slots%rowtype; booking_id uuid;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if p_patient_accepted is distinct from true then raise exception 'Simulated patient acceptance required'; end if;
 select * into inquiry from public.inquiries where id=p_inquiry_id and owner_id=auth.uid() for update;
 if not found or inquiry.demo_key is null or not inquiry.contact_permission or inquiry.opted_out or inquiry.clinical_review then raise exception 'Inquiry is not eligible for demo booking'; end if;
 if not exists(select 1 from public.followups where inquiry_id=inquiry.id and owner_id=auth.uid() and status='simulated') then raise exception 'A simulated approved follow-up is required'; end if;
 if not exists(select 1 from public.demo_patient_responses where inquiry_id=inquiry.id and owner_id=auth.uid() and slot_id=p_slot_id and response='simulated_acceptance') then raise exception 'Recorded simulated patient acceptance required'; end if;
 select * into slot from public.appointment_slots where id=p_slot_id and owner_id=auth.uid() for update;
 if not found or slot.status <> 'available' or slot.starts_at <= now() then raise exception 'Appointment slot is unavailable'; end if;
 if exists(select 1 from public.appointments where inquiry_id=inquiry.id) then raise exception 'Inquiry already booked'; end if;
 update public.appointment_slots set status='booked' where id=slot.id;
 insert into public.appointments(owner_id,inquiry_id,slot_id,patient_response) values(auth.uid(),inquiry.id,slot.id,'simulated_acceptance') returning id into booking_id;
 update public.inquiries set status='closed',updated_at=now() where id=inquiry.id;
 return booking_id;
end $$;
revoke all on function public.confirm_demo_appointment(uuid,uuid,boolean) from public,anon;
grant execute on function public.confirm_demo_appointment(uuid,uuid,boolean) to authenticated;
