import test from 'node:test';
import assert from 'node:assert/strict';
import {isCompatibleDemoSlot} from '../lib/scheduling.mjs';
const now=Date.parse('2026-11-29T00:00:00Z');
const slot=(minutes,extra={})=>({starts_at:'2026-11-30T10:00:00Z',ends_at:new Date(Date.parse('2026-11-30T10:00:00Z')+minutes*60000).toISOString(),status:'available',...extra});
test('only slots long enough for the selected service are offered',()=>{
 assert.equal(isCompatibleDemoSlot(slot(45),[45],now),true);
 assert.equal(isCompatibleDemoSlot(slot(45),[60],now),false);
 assert.equal(isCompatibleDemoSlot(slot(60),[60],now),true);
});
test('unavailable, past, invalid, or ambiguous services fail closed',()=>{
 assert.equal(isCompatibleDemoSlot(slot(60,{status:'booked'}),[45],now),false);
 assert.equal(isCompatibleDemoSlot(slot(60),[],now),false);
 assert.equal(isCompatibleDemoSlot(slot(60),[45,60],now),false);
 assert.equal(isCompatibleDemoSlot(slot(60,{starts_at:'invalid'}),[45],now),false);
 assert.equal(isCompatibleDemoSlot(slot(60),[45],Date.parse('2026-12-01T00:00:00Z')),false);
});
