import {checkEligibility} from './eligibility.mjs';
/** Administrative review only. Never interprets patient text as clinical advice. */
export function assessRecovery(record, now=Date.now()) {
 const created=Date.parse(record.created_at);
 if(!Number.isFinite(created)||created>now)return {state:'review',reason:'The inquiry date is missing or invalid.',score:null,nextAction:'Review the record.'};
 const eligibility=checkEligibility(record,now);
 if(!eligibility.eligible){
  if(record.status==='closed')return {state:'resolved',reason:eligibility.reason,score:null,nextAction:'No recovery action needed.'};
  if(record.clinical_review)return {state:'excluded',reason:eligibility.reason,score:null,nextAction:'Refer to qualified staff; do not send outreach.'};
  if(record.opted_out||!record.contact_permission)return {state:'excluded',reason:eligibility.reason,score:null,nextAction:'Do not contact.'};
  return {state:'waiting',reason:eligibility.reason,score:null,nextAction:'Wait or review the contact history.'};
 }
 if(!record.demo_key&&!record.safety_reviewed)return {state:'review',reason:'Staff review of clinical concerns and contact permission is required.',score:null,nextAction:'Review the inquiry before outreach.'};
 if(record.status==='drafted')return {state:'pending',reason:'A follow-up draft is awaiting review.',score:null,nextAction:'Review the draft before any new outreach.'};
 if(record.status==='approved')return {state:'pending',reason:'A follow-up has been approved and awaits the next action.',score:null,nextAction:'Check the approved follow-up before preparing another.'};
 if(now-created<86400000&&!record.last_followup_at)return {state:'recent',reason:'Received less than 24 hours ago; review as a new inquiry.',score:null,nextAction:'Review the new inquiry.'};
 const ageDays=Math.floor((now-created)/86400000);
 const score=Math.min(30,ageDays*10);
 return {state:'eligible',reason:'Contact checks passed and no pending draft is recorded.',score,nextAction:'Investigate and prepare a follow-up.',scoreExplanation:`Time since inquiry: ${ageDays} full day(s), ${score}/30 points. Other priority factors are not scored without verified data.`};
}
/** A bounded, transparent view of the rows supplied by the caller. */
export function summarizeRecovery(records,now=Date.now()){
 const counts={recent:0,eligible:0,excluded:0,waiting:0,review:0,pending:0,resolved:0};
 const cases=records.map(record=>{const assessment=assessRecovery(record,now);counts[assessment.state]++;return {id:record.id,patient_name:record.patient_name,isTest:!!record.demo_key,service:record.service,source:record.source,created_at:record.created_at,...assessment}});
 return {counts,cases};
}
