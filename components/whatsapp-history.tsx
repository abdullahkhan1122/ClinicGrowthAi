'use client';
import {useCallback,useEffect,useState} from 'react';
import {MessageCircle,RefreshCw} from 'lucide-react';
import {getBrowserClient} from '@/lib/supabase-browser';
type Entry={id:string;body:string;received_at:string};
export function WhatsAppHistory({inquiryId}:{inquiryId:string}){
 const [items,setItems]=useState<Entry[]>([]),[error,setError]=useState('');
 const load=useCallback(async()=>{const db=getBrowserClient();if(!db)return;const result=await db.from('whatsapp_inbound_messages').select('id,body,received_at').eq('inquiry_id',inquiryId).order('received_at',{ascending:false}).limit(12);if(result.error)setError('Conversation history is unavailable.');else{setError('');setItems((result.data||[]).reverse())}},[inquiryId]);
 useEffect(()=>{load()},[load]);
 if(!items.length&&!error)return null;
 return <details className="whatsapp-history"><summary><MessageCircle size={17}/> WhatsApp conversation <span>{items.length}</span></summary><div className="whatsapp-history-body"><button type="button" onClick={load}><RefreshCw size={14}/> Refresh</button>{error&&<p role="alert">{error}</p>}{items.map(item=><div className="whatsapp-history-message" key={item.id}><p>{item.body}</p><time>{new Date(item.received_at).toLocaleString('en-PK',{timeZone:'Asia/Karachi',dateStyle:'medium',timeStyle:'short'})} PKT</time></div>)}</div></details>
}
