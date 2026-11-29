import 'server-only';
import type {SupabaseClient} from '@supabase/supabase-js';
import {containsClinicalCue} from '@/lib/patient-assistant.mjs';
import {hasUrgentSafetyCue} from '@/lib/message-safety.mjs';
import {isAllowedWhatsAppTestRecipient} from '@/lib/whatsapp-test.mjs';
type Inbound={id:string;from:string;timestamp:string;type:string;text?:{body:string}};
/** Process a signed provider event and claim at most one prompt; uncertain sends are never retried. */
export async function handleWhatsAppIntake(db:SupabaseClient,owner:string,event:Inbound){
 if(event.type!=='text'||!event.text||!/^\d{7,15}$/.test(event.from)||!event.id||event.id.length>255)return;
 if(!isAllowedWhatsAppTestRecipient(event.from,process.env.WHATSAPP_TEST_RECIPIENTS))return;
 if(!/^\d{10,13}$/.test(event.timestamp))return;
 const received=Number(event.timestamp)*1000,now=Date.now();if(!Number.isFinite(received)||received>now+300000||received<now-86400000)return;
 const text=event.text.body.slice(0,2000);
 const processed=await db.rpc('process_whatsapp_intake',{p_owner:owner,p_phone:`+${event.from}`,p_message_id:event.id,p_text:text,p_received_at:new Date(received).toISOString(),p_clinical:containsClinicalCue(text)||hasUrgentSafetyCue(text)});
 if(processed.error)throw Error('WhatsApp intake processing failed');
 const id=processed.data?.[0]?.outbox_id;if(!id)return;
 const claim=await db.rpc('claim_whatsapp_intake_prompt',{p_outbox_id:id}).maybeSingle();if(claim.error)throw Error('WhatsApp prompt claim failed');if(!claim.data)return;
 const row=claim.data as {phone:string;body:string};let status='unknown',providerId:string|null=null;
 try{const response=await fetch(`https://graph.facebook.com/${process.env.WHATSAPP_API_VERSION}/${process.env.WHATSAPP_PHONE_NUMBER_ID}/messages`,{method:'POST',headers:{Authorization:`Bearer ${process.env.WHATSAPP_ACCESS_TOKEN}`,'Content-Type':'application/json'},body:JSON.stringify({messaging_product:'whatsapp',recipient_type:'individual',to:row.phone.replace(/^\+/,''),type:'text',text:{body:row.body}}),signal:AbortSignal.timeout(15000)});const result=await response.json();if(response.ok&&typeof result.messages?.[0]?.id==='string'){status='accepted';providerId=result.messages[0].id}else if(response.status>=400&&response.status<500)status='failed'}catch{/* A request can have succeeded despite a network failure. */}
 const updated=await db.from('whatsapp_intake_outbox').update({status,provider_message_id:providerId,updated_at:new Date().toISOString()}).eq('id',id).eq('status','sending').select('id').maybeSingle();
 if(updated.error||!updated.data)throw Error('WhatsApp prompt result could not be recorded');
}
