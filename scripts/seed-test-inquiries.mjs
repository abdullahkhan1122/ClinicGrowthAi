import env from '@next/env';
import {createClient} from '@supabase/supabase-js';
env.loadEnvConfig(process.cwd());
const {NEXT_PUBLIC_SUPABASE_URL:url,SUPABASE_SERVICE_ROLE_KEY:key,CLINIC_OWNER_USER_ID:owner}=process.env;
if(!url||!key||!owner)throw Error('Supabase setup missing');
const db=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:false}});
const cases=[
 ['Amina Ali','Dental cleaning','What is the price and how long does cleaning take?'],
 ['Hamza Khan','Dental cleaning','When can I visit for a dental cleaning?'],
 ['Noor Ahmed','Teeth whitening','How much does teeth whitening cost?'],
 ['Usman Malik','Teeth whitening','What appointment times are available for whitening?'],
 ['Zara Iqbal','Dental consultation','How long is a consultation and what does it cost?'],
 ['Ali Raza','Dental scaling','Can I come in next week for scaling?'],
 ['Mariam Khan','Smile alignment consultation','What does the alignment consultation involve?'],
 ['Ahmed Shah','Dental consultation','Do I need an appointment for a consultation?'],
 ['Hira Ali','Dental cleaning','Do you have an afternoon appointment for cleaning?'],
 ['Saad Khan','Teeth whitening','Assalam o Alaikum, whitening ki price kya hai?'],
 ['Areeba Noor','Dental scaling','Scaling ka appointment kab mil sakta hai?'],
 ['Bilal Ahmed','Dental consultation','What are your opening hours?'],
 ['Laiba Malik','Dental cleaning','Can you tell me your clinic address?'],
 ['Omar Farooq','Teeth whitening','How much time should I allow for whitening?'],
 ['Anaya Shah','Dental consultation','What is the difference between a consultation and a cleaning?'],
 ['Danish Ali','Smile alignment consultation','How much is an alignment consultation and when can I visit?'],
 ['Sana Khan','Dental scaling','Do you have weekend appointments?'],
 ['Rayan Ahmed','Dental cleaning','Please do not contact me again.',{contact_permission:false,opted_out:true}],
 ['Iqra Malik','Dental consultation','I have a painful swelling. What treatment should I take?',{clinical_review:true}],
 ['Hassan Noor','Dental cleaning','I am sad. Can you help me?']
];
const rows=cases.map(([name,service,message,extra],i)=>({owner_id:owner,demo_key:`test-suite-2026-${i+1}`,patient_name:`${name} (sample)`,service,source:'Website',original_message:message,language:i===9||i===10?'Roman Urdu':'English',contact_permission:true,opted_out:false,clinical_review:false,phone:'+923379672148',email:i%2?'batman.aa7@gmail.com':'abdullah.khan.aa7@gmail.com',...extra}));
const result=await db.from('inquiries').upsert(rows,{onConflict:'owner_id,demo_key',ignoreDuplicates:true}).select('id');if(result.error)throw Error(`Seed failed: ${result.error.code}`);console.log(`Created ${result.data.length} test inquiries; existing records preserved. These remain simulations and cannot send messages.`);
