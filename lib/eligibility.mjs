/** Eligibility is enforced before the model runs; inquiry text cannot override it. */
export function checkEligibility(record, now = Date.now()) {
 if (record.status === 'closed') return {eligible:false, reason:'This inquiry is already closed. No recovery follow-up is needed.'};
 if (record.clinical_review) return {eligible:false, reason:'Clinical concern requires qualified staff review; do not send recovery outreach.'};
 if (!record.contact_permission || record.opted_out) return {eligible:false, reason:'Contact permission is missing or the patient opted out.'};
 if (record.last_followup_at) {
  const last = Date.parse(record.last_followup_at);
  if (!Number.isFinite(last) || last > now || now - last < 48 * 60 * 60 * 1000) return {eligible:false, reason:'Recent or invalid follow-up time requires staff review.'};
 }
 return {eligible:true, reason:'Contact permission recorded and no recent follow-up.'};
}
