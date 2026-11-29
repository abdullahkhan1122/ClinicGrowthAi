import test from 'node:test';
import assert from 'node:assert/strict';
import { checkEligibility } from '../lib/eligibility.mjs';
const now=Date.parse('2026-11-29T12:00:00Z');
const base={contact_permission:true,opted_out:false,clinical_review:false,last_followup_at:null};
test('eligible when permission exists and no recent contact',()=>assert.equal(checkEligibility(base,now).eligible,true));
test('opt-out and missing permission block outreach',()=>{assert.equal(checkEligibility({...base,opted_out:true},now).eligible,false);assert.equal(checkEligibility({...base,contact_permission:false},now).eligible,false)});
test('clinical concerns require staff',()=>assert.equal(checkEligibility({...base,clinical_review:true},now).eligible,false));
test('48-hour boundary is enforced',()=>{assert.equal(checkEligibility({...base,last_followup_at:new Date(now-47*3600000).toISOString()},now).eligible,false);assert.equal(checkEligibility({...base,last_followup_at:new Date(now-48*3600000).toISOString()},now).eligible,true)});
test('invalid or future contact timestamps fail closed',()=>{assert.equal(checkEligibility({...base,last_followup_at:'invalid'},now).eligible,false);assert.equal(checkEligibility({...base,last_followup_at:new Date(now+1000).toISOString()},now).eligible,false)});

test('closed inquiries do not receive recovery follow-ups',()=>assert.equal(checkEligibility({...base,status:'closed'},now).eligible,false));
