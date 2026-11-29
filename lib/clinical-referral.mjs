/** A conservative, non-diagnostic preview; it is never automatically sent. */
export function clinicalReferralPreview(record){
 if(!record.contact_permission||record.opted_out||record.status==='closed')return null;
 return 'I’m sorry you’re experiencing this. Please contact a dentist promptly for an assessment; a clinician can advise on the right care. If you have difficulty breathing or swallowing, or severe swelling, seek emergency care immediately.';
}
