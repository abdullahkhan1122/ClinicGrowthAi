/** Contact availability never implies WhatsApp consent or an open service window. */
export function availableReplyChannels(inquiry){
 const source=(inquiry.source||'').trim().toLowerCase(),channels=[];
 if(source==='whatsapp'){
  if(inquiry.email?.trim()&&inquiry.email_reply_consent===true)channels.push('email');
  if(inquiry.phone&&inquiry.external_message_id)channels.push('whatsapp');
 }else if(inquiry.email?.trim())channels.push('email');
 return channels;
}
export function selectReplyChannel(inquiry){return availableReplyChannels(inquiry)[0]||null}
