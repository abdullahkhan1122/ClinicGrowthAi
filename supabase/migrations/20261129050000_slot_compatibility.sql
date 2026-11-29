-- Apply after the catalog and booking migrations. Synthetic bookings must fit the current service duration.
create or replace function public.check_demo_slot_duration() returns trigger
language plpgsql security definer set search_path = public as $$
declare service_duration integer; slot_duration interval;
begin
 select min(s.duration_minutes) into service_duration
 from public.inquiries i join public.clinic_services s on s.owner_id=i.owner_id and s.name=i.service and s.active
 where i.id=new.inquiry_id and i.owner_id=new.owner_id
 having count(*)=1;
 select ends_at-starts_at into slot_duration from public.appointment_slots where id=new.slot_id and owner_id=new.owner_id;
 if service_duration is null or slot_duration is null or slot_duration < make_interval(mins => service_duration) then
   raise exception 'Slot does not fit an active, uniquely identified service';
 end if;
 return new;
end $$;
drop trigger if exists demo_response_duration_check on public.demo_patient_responses;
create trigger demo_response_duration_check before insert or update on public.demo_patient_responses for each row execute function public.check_demo_slot_duration();
drop trigger if exists demo_booking_duration_check on public.appointments;
create trigger demo_booking_duration_check before insert on public.appointments for each row execute function public.check_demo_slot_duration();
