import {createClient, type SupabaseClient} from '@supabase/supabase-js';
let client:SupabaseClient | null = null;
export function getBrowserClient(){
 if(client)return client;
 const url=process.env.NEXT_PUBLIC_SUPABASE_URL,key=process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY||process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
 if(!url||!key)return null;
 client=createClient(url,key);return client;
}
let demoClient:SupabaseClient | null = null;
export function getDemoBrowserClient(){
 if(demoClient)return demoClient;
 const url=process.env.NEXT_PUBLIC_SUPABASE_URL,key=process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY||process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
 if(!url||!key)return null;
 demoClient=createClient(url,key,{auth:{storageKey:'clinicgrowth-reviewer-demo',persistSession:true}});return demoClient;
}
