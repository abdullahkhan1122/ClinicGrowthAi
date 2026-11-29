'use client';
import {useState} from 'react';
import {Copy,ShieldCheck} from 'lucide-react';
export function ClinicalReferral({message}:{message:string}){
 const [value,setValue]=useState(message),[copied,setCopied]=useState(false),[error,setError]=useState('');
 async function copy(){try{await navigator.clipboard.writeText(value);setCopied(true);setError('')}catch{setError('Copy is unavailable. Select and copy the text manually.')}}
 return <section className="clinical-referral"><div className="clinical-referral-heading"><ShieldCheck size={19}/><div><b>Clinical referral preview</b><p>Qualified staff review required · Not saved or sent</p></div></div><textarea aria-label="Clinical referral preview" value={value} onChange={e=>{setValue(e.target.value);setCopied(false)}}/><button type="button" className="button button-outline" onClick={copy} disabled={!value.trim()}><Copy size={16}/>{copied?'Copied':'Copy preview'}</button>{error&&<p role="alert">{error}</p>}</section>
}
