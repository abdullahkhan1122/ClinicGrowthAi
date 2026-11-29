import { createHash } from 'node:crypto';
import { NextRequest, NextResponse } from 'next/server';
import { z } from 'zod';
import { adminClient } from '@/lib/server/admin';
const schema=z.object({name:z.string().trim().min(2).max(100),phone:z.string().trim().min(7).max(30),email:z.email().max(254),service:z.string().trim().min(2).max(100),message:z.string().trim().min(5).max(2000),consent:z.literal(true),website:z.string().max(0).optional()});
export async function POST(req:NextRequest){
 try{
  if(process.env.PUBLIC_INTAKE_ENABLED!=='true' || !process.env.CLINIC_OWNER_USER_ID) return NextResponse.json({error:'Inquiry form is not configured.'},{status:503});
  const data=schema.safeParse(await req.json()); if(!data.success) return NextResponse.json({error:'Please check the required fields and consent.'},{status:400});
  const db=adminClient();
  const catalog=await db.from('clinic_services').select('name').eq('owner_id',process.env.CLINIC_OWNER_USER_ID).eq('code',data.data.service).eq('active',true).maybeSingle();if(catalog.error)throw catalog.error;const service=catalog.data;if(!service)return NextResponse.json({error:'Please select an available clinic service.'},{status:400});
  const ip=req.headers.get('x-forwarded-for')?.split(',')[0]?.trim()||'unknown';
  const bucket=createHash('sha256').update(`${process.env.CLINIC_OWNER_USER_ID}:${ip}`).digest('hex');
  const {data:allowed,error:limitError}=await db.rpc('consume_intake_limit',{p_bucket:bucket});
  if(limitError) throw limitError; if(!allowed) return NextResponse.json({error:'Too many requests. Please try again later.'},{status:429});
  const {error}=await db.from('inquiries').insert({owner_id:process.env.CLINIC_OWNER_USER_ID,patient_name:data.data.name,phone:data.data.phone,email:data.data.email||null,service:service.name,source:'Website',original_message:data.data.message,contact_permission:true});
  if(error) throw error; return NextResponse.json({ok:true},{status:201});
 }catch(error){console.error('Intake error',error);return NextResponse.json({error:'We could not submit your inquiry. Please try again.'},{status:500});}
}
