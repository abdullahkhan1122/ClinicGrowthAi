import {createClient} from '@supabase/supabase-js';
import {NextRequest,NextResponse} from 'next/server';
import {z} from 'zod';
import nodemailer from 'nodemailer';
import {adminClient} from '@/lib/server/admin';
export async function POST(req:NextRequest){
 const url=process.env.NEXT_PUBLIC_SUPABASE_URL,key=process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY||process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY,provider=process.env.EMAIL_PROVIDER||'resend',apiKey=process.env.RESEND_API_KEY,from=process.env.RESEND_FROM_EMAIL,gmail=process.env.GMAIL_USER,appPassword=process.env.GMAIL_APP_PASSWORD;
 if(process.env.EMAIL_SEND_ENABLED!=='true'||!url||!key||!['gmail','resend'].includes(provider)||(provider==='resend'&&(!apiKey||!from))||(provider==='gmail'&&(!gmail||!appPassword)))return NextResponse.json({error:'Email sending is not configured.'},{status:503});
 const token=req.headers.get('authorization')?.replace(/^Bearer /,'');if(!token)return NextResponse.json({error:'Authentication required.'},{status:401});
 const db=createClient(url,key,{global:{headers:{Authorization:`Bearer ${token}`}}});const {data:{user},error}=await db.auth.getUser(token);
 if(error||!user)return NextResponse.json({error:'Invalid session.'},{status:401});
 if(!process.env.CLINIC_OWNER_USER_ID||user.id!==process.env.CLINIC_OWNER_USER_ID||user.is_anonymous)return NextResponse.json({error:'Only the configured clinic staff account can send email.'},{status:403});
 const parsed=z.object({followupId:z.string().uuid()}).safeParse(await req.json());if(!parsed.success)return NextResponse.json({error:'Invalid request.'},{status:400});
 const transport=provider==='gmail'?nodemailer.createTransport({service:'gmail',auth:{user:gmail,pass:appPassword?.replace(/\s/g,'')},connectionTimeout:10000,greetingTimeout:10000,socketTimeout:15000}):null;
 if(transport){try{await transport.verify()}catch{transport.close();return NextResponse.json({error:'Could not connect to Gmail. Check the Gmail address and app password.'},{status:503})}}
 const admin=adminClient();const claim=await admin.rpc('claim_email_send',{p_followup_id:parsed.data.followupId,p_owner_id:user.id}).single();
 if(claim.error||!claim.data){transport?.close();return NextResponse.json({error:'Unable to send. Check approval, recipient, consent and recent contact.'},{status:409})}
 const row=claim.data as {email:string;message:string};let status='unknown',providerId:string|null=null;
 try{if(transport){const result=await transport.sendMail({from:gmail,to:row.email,subject:'Your clinic inquiry',text:row.message});if(result.accepted.length>0){status='accepted';providerId=result.messageId}}else{const response=await fetch('https://api.resend.com/emails',{method:'POST',headers:{Authorization:`Bearer ${apiKey}`,'Content-Type':'application/json','Idempotency-Key':`followup/${parsed.data.followupId}`},body:JSON.stringify({from,to:[row.email],subject:'Your clinic inquiry',text:row.message}),signal:AbortSignal.timeout(15000)});const result=await response.json();if(response.ok&&typeof result.id==='string'){status='accepted';providerId=result.id}else if(response.status>=400&&response.status<500&&response.status!==409){status='failed'}}}catch{/* An uncertain outcome must not be retried automatically. */}finally{transport?.close()}
 const saved=await admin.from('followups').update({status,provider_message_id:providerId,updated_at:new Date().toISOString()}).eq('id',parsed.data.followupId).eq('owner_id',user.id).eq('status','sending').select('inquiry_id').maybeSingle();
 if(saved.error||!saved.data)return NextResponse.json({error:'Email result could not be saved. Do not retry; check provider records.'},{status:500});
 if(status==='accepted'){const updated=await admin.from('inquiries').update({last_followup_at:new Date().toISOString(),updated_at:new Date().toISOString()}).eq('id',saved.data.inquiry_id).eq('owner_id',user.id);if(updated.error)return NextResponse.json({error:'Email was accepted, but the inquiry could not be updated. Do not retry; check the record.'},{status:500});return NextResponse.json({status})}
 return NextResponse.json({status,error:status==='unknown'?'Email outcome is unknown. Check the sender account before retrying.':'The email provider rejected the request.'},{status:502});
}
