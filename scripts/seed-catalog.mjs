import env from '@next/env';import {createClient} from '@supabase/supabase-js';
env.loadEnvConfig(process.cwd());const {NEXT_PUBLIC_SUPABASE_URL:url,SUPABASE_SERVICE_ROLE_KEY:key,CLINIC_OWNER_USER_ID:owner}=process.env;
if(!url||!key||!owner){console.error('Set the Supabase URL, server key and owner ID.');process.exit(1)}
const db=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:false}});const existing=await db.from('clinic_services').select('id').eq('owner_id',owner).limit(1);
if(existing.error){console.error('Catalog check failed:',existing.error.code);process.exit(1)}
if(existing.data.length){console.log('Existing catalog preserved; no sample services added.');process.exit(0)}
const catalog=[['consultation','Dental consultation','A first conversation about your dental needs.',1500,30],['cleaning','Dental cleaning','A routine professional cleaning and check-in.',3500,45],['scaling','Dental scaling','Ask our team about a scaling appointment.',4500,45],['whitening','Teeth whitening','Ask our team about a brighter smile.',12000,60],['alignment','Smile alignment consultation','Explore your options with our clinic team.',2500,30]];
const rows=catalog.map(([code,name,description,price_pkr,duration_minutes])=>({owner_id:owner,code,name,description,price_pkr,duration_minutes}));const result=await db.from('clinic_services').upsert(rows,{onConflict:'owner_id,code',ignoreDuplicates:true}).select('id');if(result.error){console.error('Catalog seed failed:',result.error.code);process.exit(1)}console.log(`Added ${result.data.length} fictional sample services.`);
