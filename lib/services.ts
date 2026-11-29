export type ClinicService={id:string;name:string;description:string;price:number;duration:string};
export const formatPrice=(price:number)=>`PKR ${new Intl.NumberFormat('en-PK').format(price)}`;
export function mapService(row:{code:string;name:string;description:string;price_pkr:number;duration_minutes:number}):ClinicService{return {id:row.code,name:row.name,description:row.description,price:row.price_pkr,duration:`${row.duration_minutes} min`}}
