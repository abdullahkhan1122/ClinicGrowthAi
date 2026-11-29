/** Test mode is restricted to configured recipients; a phone number alone is not permission. */
export function isAllowedWhatsAppTestRecipient(phone,configured){
 const value=String(phone||'').replace(/^\+/,'');
 const allowed=String(configured||'').split(',').map(x=>x.trim().replace(/^\+/,''));
 return /^\d{7,15}$/.test(value)&&allowed.some(x=>/^\d{7,15}$/.test(x)&&x===value);
}
