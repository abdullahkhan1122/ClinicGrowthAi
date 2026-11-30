'use client';
import {useState} from 'react';
import {Copy,ShieldCheck} from 'lucide-react';
type Channel='email'|'whatsapp';
export function ClinicalReferral({message,channels=[],onSend,busy=false}:{message:string;channels?:Channel[];onSend?:(channel:Channel)=>void;busy?:boolean}){
 const [value,setValue]=useState(message),[copied,setCopied]=useState(false),[error,setError]=useState('');
 async function copy(){try{await navigator.clipboard.writeText(value);setCopied(true);setError('')}catch{setError('Copy is unavailable. Select and copy the text manually.')}}
 return <section className="clinical-referral"><div className="clinical-referral-heading"><ShieldCheck size={19}/><div><b>Clinical referral</b><p>Qualified staff review required</p></div></div><textarea aria-label="Clinical referral preview" value={value} readOnly={!!onSend} onChange={e=>{setValue(e.target.value);setCopied(false)}}/><button type="button" className="button button-outline" onClick={copy} disabled={!value.trim()}><Copy size={16}/>{copied?'Copied':'Copy preview'}</button>{onSend&&channels.includes('email')&&<button type="button" className="button button-default" disabled={busy} onClick={()=>onSend('email')}>Send referral by email</button>}{onSend&&channels.includes('whatsapp')&&<button type="button" className="button button-default" disabled={busy} onClick={()=>onSend('whatsapp')}>Send referral by WhatsApp</button>}{onSend&&<p>Review the message and recipient before sending. This does not replace clinical assessment.</p>}{error&&<p role="alert">{error}</p>}</section>
}
