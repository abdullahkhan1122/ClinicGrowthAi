import 'server-only';
import {adminClient} from '@/lib/server/admin';
import {mapService,type ClinicService} from '@/lib/services';
export async function getPublicServices():Promise<ClinicService[]>{
 const owner=process.env.CLINIC_OWNER_USER_ID;if(!owner)throw Error('Clinic catalog is not configured');
 const {data,error}=await adminClient().from('clinic_services').select('code,name,description,price_pkr,duration_minutes').eq('owner_id',owner).eq('active',true).order('name').limit(50);
 if(error)throw Error('Clinic catalog unavailable');return data.map(mapService);
}
