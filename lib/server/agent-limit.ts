import 'server-only';
import {adminClient} from '@/lib/server/admin';
export async function checkAgentLimit(user:{id:string;is_anonymous?:boolean}){
 const db=adminClient();
 const result=await db.rpc('consume_agent_limit',{p_user_id:user.id,p_is_demo:!!user.is_anonymous}).single();
 if(result.error){
  // Until the migration is applied, preserve the original protection.
  if(result.error.code!=='PGRST202'&&result.error.code!=='42883')throw Error('Usage protection unavailable');
  const fallback=await db.rpc('consume_intake_limit',{p_bucket:`agent:${user.id}`});
  if(fallback.error)throw Error('Usage protection unavailable');
  return {allowed:!!fallback.data,retryMinutes:60};
 }
 const data=result.data as {allowed:boolean;retry_after_seconds:number};
 return {allowed:data.allowed,retryMinutes:Math.max(1,Math.ceil(data.retry_after_seconds/60))};
}
