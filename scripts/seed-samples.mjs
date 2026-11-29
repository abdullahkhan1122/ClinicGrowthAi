import env from '@next/env';
import {createClient} from '@supabase/supabase-js';
env.loadEnvConfig(process.cwd());
const {NEXT_PUBLIC_SUPABASE_URL:url,SUPABASE_SERVICE_ROLE_KEY:key,CLINIC_OWNER_USER_ID:owner}=process.env;
if(!url||!key||!owner){console.error('Set the Supabase URL, service key and clinic owner ID in .env.local.');process.exit(1)}
const db=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:false}});
const sample=(id,name,service,source,message,extra={})=>({owner_id:owner,demo_key:`sample-${id}`,patient_name:`${name} (sample)`,service,source,original_message:message,language:'English',contact_permission:true,opted_out:false,clinical_review:false,...extra});
const rows=[sample('cleaning','Ayesha Khan','Dental cleaning','Website','Hi, what is the price of a dental cleaning? Can I come in next week?'),sample('whitening','Hassan Ali','Teeth whitening','WhatsApp','Assalam o Alaikum, teeth whitening ki price kya hai?',{language:'Roman Urdu'}),sample('opt-out','Sara Ahmed','Dental consultation','Website','Please do not contact me again.',{contact_permission:false,opted_out:true}),sample('recent','Fatima Noor','Dental cleaning','Website','Can I book a cleaning in the afternoon?',{last_followup_at:new Date().toISOString()}),sample('clinical','Bilal Mahmood','Dental consultation','Phone','I have a painful swelling. What treatment should I take?',{clinical_review:true})];
const result=await db.from('inquiries').upsert(rows,{onConflict:'owner_id,demo_key',ignoreDuplicates:true}).select('id');
if(result.error){console.error('Could not seed sample inquiries:',result.error.code);process.exit(1)}
const policies=await db.from('clinic_policies').select('id').eq('owner_id',owner).limit(1);
if(policies.error){console.error('Could not check clinic knowledge:',policies.error.code);process.exit(1)}
if(!policies.data.length){const created=await db.from('clinic_policies').insert({owner_id:owner,content:'Fictional demo clinic: BrightSmile Dental in Rawalpindi. Dental cleaning PKR 3,500; whitening PKR 12,000; consultation PKR 1,500. Do not promise appointment availability. Respect opt-outs and do not follow up within 48 hours. Refer clinical concerns to qualified staff. No real messages are sent during the demo.'});if(created.error){console.error('Could not create demo knowledge:',created.error.code);process.exit(1)}}
console.log(`Added ${result.data.length} fictional sample inquiries. Existing records and clinic knowledge were preserved.`);
