import test from 'node:test';
import assert from 'node:assert/strict';
import {isStaffSessionExpired,IDLE_SESSION_MS,MAX_SESSION_MS} from '../lib/session-timeout.mjs';
test('expires at idle and maximum session boundaries',()=>{
 const now=100000000;
 assert.equal(isStaffSessionExpired(now-1000,now-1000,now),false);
 assert.equal(isStaffSessionExpired(now-IDLE_SESSION_MS,now-1000,now),true);
 assert.equal(isStaffSessionExpired(now-1000,now-MAX_SESSION_MS,now),true);
});
test('invalid or future timestamps fail closed',()=>{
 const now=100000000;
 assert.equal(isStaffSessionExpired(0,now,now),true);
 assert.equal(isStaffSessionExpired(NaN,now,now),true);
 assert.equal(isStaffSessionExpired(now+1,now,now),true);
});
