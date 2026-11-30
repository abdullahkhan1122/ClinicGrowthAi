import { NextRequest, NextResponse } from 'next/server';
import { z } from 'zod';
import { validMetaSignature } from '@/lib/whatsapp-signature.mjs';
import { adminClient } from '@/lib/server/admin';
import {handleWhatsAppIntake} from '@/lib/server/whatsapp-intake';
export const runtime='nodejs';
const payloadSchema=z.object({object:z.literal('whatsapp_business_account'),entry:z.array(z.object({changes:z.array(z.object({value:z.object({metadata:z.object({phone_number_id:z.string()}),contacts:z.array(z.object({wa_id:z.string(),profile:z.object({name:z.string().optional()}).optional()})).optional(),messages:z.array(z.object({id:z.string(),from:z.string(),timestamp:z.string().optional(),type:z.string(),text:z.object({body:z.string()}).optional()})).optional(),statuses:z.array(z.object({id:z.string(),status:z.string()})).optional()}).passthrough()})).optional()}))});
export function GET(req:NextRequest){
 const p=req.nextUrl.searchParams;const token=process.env.WHATSAPP_VERIFY_TOKEN;
 if(token&&p.get('hub.mode')==='subscribe'&&p.get('hub.verify_token')===token&&p.get('hub.challenge')) return new Response(p.get('hub.challenge'),{status:200});
 return new Response('Forbidden',{status:403});
}
export async function POST(req:NextRequest){
 if(!process.env.WHATSAPP_APP_SECRET||!process.env.WHATSAPP_PHONE_NUMBER_ID||!process.env.CLINIC_OWNER_USER_ID) return NextResponse.json({error:'Webhook not configured'},{status:503});
 const body=await req.text();if(body.length>262144)return new Response('Too large',{status:413});
 if(!validMetaSignature(body,req.headers.get('x-hub-signature-256'),process.env.WHATSAPP_APP_SECRET))return new Response('Invalid signature',{status:401});
 try{
  const parsed=payloadSchema.safeParse(JSON.parse(body));if(!parsed.success)return new Response('Unsupported payload',{status:400});
  const db=adminClient();
  for(const entry of parsed.data.entry)for(const change of entry.changes||[]){const value=change.value;if(value.metadata.phone_number_id!==process.env.WHATSAPP_PHONE_NUMBER_ID)continue;
   for(const event of value.statuses||[]){if(event.status==='delivered'||event.status==='failed'){const {error}=await db.from('followups').update({status:event.status,updated_at:new Date().toISOString()}).eq('provider_message_id',event.id).eq('owner_id',process.env.CLINIC_OWNER_USER_ID).eq('status','accepted');if(error)throw error;const referral=await db.from('clinical_referral_sends').update({status:event.status,updated_at:new Date().toISOString()}).eq('provider_message_id',event.id).eq('owner_id',process.env.CLINIC_OWNER_USER_ID).eq('status','accepted');if(referral.error)throw referral.error;if(process.env.WHATSAPP_INTAKE_ENABLED==='true'){const prompt=await db.from('whatsapp_intake_outbox').update({status:event.status,updated_at:new Date().toISOString()}).eq('provider_message_id',event.id).eq('owner_id',process.env.CLINIC_OWNER_USER_ID).eq('status','accepted');if(prompt.error)throw prompt.error;}}}
   for(const message of value.messages||[]){if(message.type!=='text'||!message.text)continue;
    if(process.env.WHATSAPP_INTAKE_ENABLED==='true'){
     if(process.env.WHATSAPP_SEND_ENABLED!=='true'||!process.env.WHATSAPP_ACCESS_TOKEN||!process.env.WHATSAPP_TEST_RECIPIENTS||!/^v\d+\.\d+$/.test(process.env.WHATSAPP_API_VERSION||''))return NextResponse.json({error:'WhatsApp test intake is not fully configured.'},{status:503});
     if(message.timestamp)await handleWhatsAppIntake(db,process.env.CLINIC_OWNER_USER_ID,{...message,timestamp:message.timestamp});
     continue;
    }
    const phone=message.from;if(!/^\d{7,15}$/.test(phone)||message.id.length>255)continue;
    const text=message.text.body.slice(0,2000);const optedOut=/^\s*(stop|unsubscribe|opt\s*out)\s*[.!]?\s*$/i.test(text);
    if(optedOut){const {error}=await db.from('inquiries').update({opted_out:true,contact_permission:false}).eq('owner_id',process.env.CLINIC_OWNER_USER_ID).eq('phone',`+${phone}`);if(error)throw error;}
    const name=value.contacts?.find(c=>c.wa_id===phone)?.profile?.name?.slice(0,100)||'WhatsApp contact';
    const {error}=await db.from('inquiries').upsert({owner_id:process.env.CLINIC_OWNER_USER_ID,external_message_id:message.id,patient_name:name,phone:`+${phone}`,service:'Not specified',source:'WhatsApp',original_message:text,contact_permission:false,opted_out:optedOut},{onConflict:'external_message_id',ignoreDuplicates:true});if(error)throw error;
   }
  }
  return NextResponse.json({ok:true});
 }catch(error){console.error('WhatsApp webhook processing failed');return new Response('Processing failed',{status:500});}
}
