import {NextResponse} from 'next/server';
import {getPublicServices} from '@/lib/server/catalog';
export const dynamic='force-dynamic';
export async function GET(){try{return NextResponse.json({services:await getPublicServices()},{headers:{'Cache-Control':'no-store'}})}catch{return NextResponse.json({error:'Clinic services are temporarily unavailable.'},{status:503})}}
