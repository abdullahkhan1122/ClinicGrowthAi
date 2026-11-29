import {createClient} from '@supabase/supabase-js';
import {NextRequest,NextResponse} from 'next/server';
import {z} from 'zod';
import {adminClient} from '@/lib/server/admin';
import {isAllowedWhatsAppTestRecipient} from '@/lib/whatsapp-test.mjs';
export async function POST(req:NextRequest){
 const url=process.env.NEXT_PUBLIC_SUPABASE_URL,key=(process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY || process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY),access=process.env.WHATSAPP_ACCESS_TOKEN,phoneId=process.env.WHATSAPP_PHONE_NUMBER_ID,version=process.env.WHATSAPP_API_VERSION;
 if(process.env.WHATSAPP_SEND_ENABLED!=='true'||!url||!key||!access||!phoneId||!version||!/^v\d+\.\d+$/.test(version))return NextResponse.json({error:'WhatsApp sending is not configured.'},{status:503});
 const token=req.headers.get('authorization')?.replace(/^Bearer /,'');if(!token)return NextResponse.json({error:'Authentication required.'},{status:401});
 const db=createClient(url,key,{global:{headers:{Authorization:`Bearer ${token}`}}});const {data:{user},error:authError}=await db.auth.getUser(token);if(authError||!user)return NextResponse.json({error:'Invalid session.'},{status:401});
 if(!process.env.CLINIC_OWNER_USER_ID || user.id!==process.env.CLINIC_OWNER_USER_ID || user.is_anonymous)return NextResponse.json({error:'Only the configured clinic staff account can send WhatsApp messages.'},{status:403});
 const body=z.object({followupId:z.string().uuid()}).safeParse(await req.json());if(!body.success)return NextResponse.json({error:'Invalid request.'},{status:400});
 const followup=await db.from('followups').select('inquiry_id,approved_phone').eq('id',body.data.followupId).single();if(followup.error)return NextResponse.json({error:'Approval safeguards are not configured or the follow-up is unavailable.'},{status:503});if(!followup.data)return NextResponse.json({error:'Follow-up not found.'},{status:404});
 const inquiry=await db.from('inquiries').select('source,external_message_id,demo_key,phone').eq('id',followup.data.inquiry_id).single();if(inquiry.error||!inquiry.data||inquiry.data.source!=='WhatsApp'||!inquiry.data.external_message_id||inquiry.data.demo_key||!followup.data.approved_phone||inquiry.data.phone!==followup.data.approved_phone)return NextResponse.json({error:'Only verified inbound WhatsApp inquiries can be sent a reply.'},{status:403});
 if(!isAllowedWhatsAppTestRecipient(inquiry.data.phone,process.env.WHATSAPP_TEST_RECIPIENTS))return NextResponse.json({error:'This WhatsApp number is not an allowed test recipient.'},{status:403});
 const claim=await db.rpc('claim_whatsapp_send',{p_followup_id:body.data.followupId}).single();if(claim.error||!claim.data)return NextResponse.json({error:'The message cannot be sent. Check approval, consent, contact window, and prior sends.'},{status:409});
 const row=claim.data as {phone:string;message:string};let status='unknown',providerId:string|null=null;
 try{const response=await fetch(`https://graph.facebook.com/${version}/${phoneId}/messages`,{method:'POST',headers:{Authorization:`Bearer ${access}`,'Content-Type':'application/json'},body:JSON.stringify({messaging_product:'whatsapp',recipient_type:'individual',to:row.phone.replace(/^\+/,''),type:'text',text:{body:row.message}}),signal:AbortSignal.timeout(15000)});const data=await response.json();if(response.ok&&data.messages?.[0]?.id){status='accepted';providerId=data.messages[0].id;}else if(response.status>=400&&response.status<500){status='failed';}}catch{/* An uncertain outcome must not be retried automatically. */}
 const saved=await adminClient().from('followups').update({status,provider_message_id:providerId,updated_at:new Date().toISOString()}).eq('id',body.data.followupId).eq('owner_id',user.id).eq('status','sending').select('id').maybeSingle();
 if(saved.error||!saved.data)return NextResponse.json({error:'Provider response could not be saved. Do not retry; check provider and server records.'},{status:500});
 if(status==='accepted'){const contact=await db.from('inquiries').update({last_followup_at:new Date().toISOString(),updated_at:new Date().toISOString()}).eq('id',followup.data.inquiry_id);if(contact.error)return NextResponse.json({error:'WhatsApp accepted the message, but the inquiry could not be updated. Do not retry; check the record.'},{status:500});return NextResponse.json({status});}
 return NextResponse.json({error:status==='unknown'?'Send outcome is unknown. Check WhatsApp before retrying.':'WhatsApp rejected the request.',status},{status:502});
}
