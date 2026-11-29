-- Add 60-minute simulated slots without changing existing or booked slots.
-- This only seeds the current authenticated workspace; it does not create real appointments.
create or replace function public.seed_demo_slots() returns void language plpgsql security invoker set search_path=public as $$
declare base timestamp;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 base := date_trunc('day',now() at time zone 'Asia/Karachi') + interval '1 day';
 insert into public.appointment_slots(owner_id,starts_at,ends_at)
 select auth.uid(),(base + (d || ' days')::interval + (h || ' hours')::interval) at time zone 'Asia/Karachi',
 (base + (d || ' days')::interval + (h || ' hours')::interval + (minutes || ' minutes')::interval) at time zone 'Asia/Karachi'
 from generate_series(0,2) d cross join (values(10,45),(14,45),(16,60)) as times(h,minutes)
 where not exists (
  select 1 from public.appointment_slots existing
  where existing.owner_id=auth.uid() and tstzrange(existing.starts_at,existing.ends_at,'[)') &&
   tstzrange((base + (d || ' days')::interval + (h || ' hours')::interval) at time zone 'Asia/Karachi',
    (base + (d || ' days')::interval + (h || ' hours')::interval + (minutes || ' minutes')::interval) at time zone 'Asia/Karachi','[)')
 )
 on conflict(owner_id,starts_at) do nothing;
end $$;
revoke all on function public.seed_demo_slots() from public,anon;
grant execute on function public.seed_demo_slots() to authenticated;
