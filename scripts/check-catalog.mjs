import env from '@next/env';import {createClient} from '@supabase/supabase-js';env.loadEnvConfig(process.cwd());
if(!process.env.NEXT_PUBLIC_SUPABASE_URL||!process.env.SUPABASE_SERVICE_ROLE_KEY){console.error('Supabase server configuration is missing.');process.exit(1)}
const db=createClient(process.env.NEXT_PUBLIC_SUPABASE_URL,process.env.SUPABASE_SERVICE_ROLE_KEY,{auth:{persistSession:false,autoRefreshToken:false}});
const result=await db.from('clinic_services').select('id',{head:true,count:'exact'}).limit(1);
console.log(result.error?'Service catalog migration: not available':'Service catalog migration: available');if(result.error)process.exitCode=1;
