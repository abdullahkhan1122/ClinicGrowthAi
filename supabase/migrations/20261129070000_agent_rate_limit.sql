-- Separate staff agent usage from public intake; enforce limits atomically.
create or replace function public.consume_agent_limit(p_user_id uuid,p_is_demo boolean)
returns table(allowed boolean,retry_after_seconds integer) language plpgsql security definer set search_path=public as $$
declare row_count integer; reset_at timestamptz; bucket_name text;
begin
 if coalesce(auth.role(),'') <> 'service_role' then raise exception 'Server access required'; end if;
 if p_user_id is null or p_is_demo is null then raise exception 'Invalid request'; end if;
 bucket_name := 'agent-v2:' || p_user_id::text;
 insert into public.intake_rate_limits as limits(bucket,count,expires_at) values(bucket_name,1,now()+interval '1 hour')
 on conflict(bucket) do update set count=case when limits.expires_at<=now() then 1 else limits.count+1 end,
 expires_at=case when limits.expires_at<=now() then now()+interval '1 hour' else limits.expires_at end
 returning count,expires_at into row_count,reset_at;
 return query select row_count <= case when p_is_demo then 10 else 30 end, greatest(1,ceil(extract(epoch from (reset_at-now())))::integer);
end $$;
revoke all on function public.consume_agent_limit(uuid,boolean) from public,anon,authenticated;
grant execute on function public.consume_agent_limit(uuid,boolean) to service_role;
