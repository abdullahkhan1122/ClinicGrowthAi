import {createClient} from '@supabase/supabase-js';
import {NextRequest,NextResponse} from 'next/server';
import nodemailer from 'nodemailer';
import {z} from 'zod';
import {adminClient} from '@/lib/server/admin';
import {clinicalReferralPreview} from '@/lib/clinical-referral.mjs';
import {isAllowedWhatsAppTestRecipient} from '@/lib/whatsapp-test.mjs';
export async function POST(req:NextRequest){
 const url=process.env.NEXT_PUBLIC_SUPABASE_URL,key=process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY||process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
 if(!url||!key)return NextResponse.json({error:'Service not configured.'},{status:503});
 const token=req.headers.get('authorization')?.replace(/^Bearer /,'');if(!token)return NextResponse.json({error:'Sign in required.'},{status:401});
 const db=createClient(url,key,{global:{headers:{Authorization:`Bearer ${token}`}}});const auth=await db.auth.getUser(token);const user=auth.data.user;
 if(auth.error||!user||user.is_anonymous||user.id!==process.env.CLINIC_OWNER_USER_ID)return NextResponse.json({error:'Clinic staff access required.'},{status:403});
 const parsed=z.object({inquiryId:z.string().uuid(),channel:z.enum(['email','whatsapp']),recipient:z.string().min(3).max(254)}).safeParse(await req.json());if(!parsed.success)return NextResponse.json({error:'Invalid request.'},{status:400});
 const {inquiryId,channel,recipient}=parsed.data;
 const inquiry=await db.from('inquiries').select('id,demo_key,phone,email,clinical_review,contact_permission,opted_out,status').eq('id',inquiryId).single();
 if(inquiry.error||!inquiry.data)return NextResponse.json({error:'Inquiry not found.'},{status:404});
 if(channel==='whatsapp'&&(!isAllowedWhatsAppTestRecipient(recipient,process.env.WHATSAPP_TEST_RECIPIENTS)||process.env.WHATSAPP_SEND_ENABLED!=='true'||!process.env.WHATSAPP_ACCESS_TOKEN||!process.env.WHATSAPP_PHONE_NUMBER_ID||!/^v\d+\.\d+$/.test(process.env.WHATSAPP_API_VERSION||'')))return NextResponse.json({error:'WhatsApp test delivery is unavailable for this number.'},{status:403});
 const provider=process.env.EMAIL_PROVIDER||'resend';if(channel==='email'&&(process.env.EMAIL_SEND_ENABLED!=='true'||!['gmail','resend'].includes(provider)||(provider==='gmail'&&(!process.env.GMAIL_USER||!process.env.GMAIL_APP_PASSWORD))||(provider==='resend'&&(!process.env.RESEND_API_KEY||!process.env.RESEND_FROM_EMAIL))))return NextResponse.json({error:'Email delivery is not configured.'},{status:503});
 const message=clinicalReferralPreview(inquiry.data);if(!message)return NextResponse.json({error:'Referral is not eligible.'},{status:409});
 const admin=adminClient();const claim=await admin.rpc('claim_clinical_referral',{p_owner:user.id,p_inquiry:inquiryId,p_channel:channel,p_recipient:recipient});if(claim.error||!claim.data)return NextResponse.json({error:'Cannot send. Check clinical flag, contact permission, recipient, prior delivery and WhatsApp window.'},{status:409});
 const id=claim.data as string;const text=(inquiry.data.demo_key?'[DEMO TEST: fictional inquiry]\n\n':'')+message;let status='unknown',providerId:string|null=null;
 try{if(channel==='whatsapp'){const r=await fetch(`https://graph.facebook.com/${process.env.WHATSAPP_API_VERSION}/${process.env.WHATSAPP_PHONE_NUMBER_ID}/messages`,{method:'POST',headers:{Authorization:`Bearer ${process.env.WHATSAPP_ACCESS_TOKEN}`,'Content-Type':'application/json'},body:JSON.stringify({messaging_product:'whatsapp',recipient_type:'individual',to:recipient.replace(/^\+/,''),type:'text',text:{body:text}}),signal:AbortSignal.timeout(15000)});const data=await r.json();if(r.ok&&typeof data.messages?.[0]?.id==='string'){status='accepted';providerId=data.messages[0].id}else if(r.status>=400&&r.status<500)status='failed'}else if(provider==='gmail'){const transport=nodemailer.createTransport({service:'gmail',auth:{user:process.env.GMAIL_USER,pass:process.env.GMAIL_APP_PASSWORD?.replace(/\s/g,'')},connectionTimeout:10000,greetingTimeout:10000,socketTimeout:15000});try{const result=await transport.sendMail({from:process.env.GMAIL_USER,to:recipient,subject:'Your clinic inquiry',text});if(result.accepted.length){status='accepted';providerId=result.messageId}}finally{transport.close()}}else{const r=await fetch('https://api.resend.com/emails',{method:'POST',headers:{Authorization:`Bearer ${process.env.RESEND_API_KEY}`,'Content-Type':'application/json','Idempotency-Key':`referral/${id}`},body:JSON.stringify({from:process.env.RESEND_FROM_EMAIL,to:[recipient],subject:'Your clinic inquiry',text}),signal:AbortSignal.timeout(15000)});const data=await r.json();if(r.ok&&typeof data.id==='string'){status='accepted';providerId=data.id}else if(r.status>=400&&r.status<500&&r.status!==409)status='failed'}}catch{/* An uncertain provider outcome cannot be retried safely. */}
 const saved=await admin.from('clinical_referral_sends').update({status,provider_message_id:providerId,updated_at:new Date().toISOString()}).eq('id',id).eq('status','sending').select('id').maybeSingle();
 if(saved.error||!saved.data)return NextResponse.json({error:'Outcome could not be saved. Check provider records before retrying.'},{status:500});
 if(status!=='accepted')return NextResponse.json({error:status==='unknown'?'Outcome unknown. Check the provider before retrying.':'The provider rejected the request.',status},{status:502});
 return NextResponse.json({status});
}
