import test from 'node:test';
import assert from 'node:assert/strict';
import {availableReplyChannels,selectReplyChannel} from '../lib/reply-channel.mjs';
test('routes known sources to matching eligible channels',()=>{
 assert.deepEqual(availableReplyChannels({source:'Website',email:'patient@example.com',phone:'+923001234567'}),['email']);
 assert.deepEqual(availableReplyChannels({source:'WhatsApp',phone:'+923001234567',external_message_id:'wamid-1',email:'patient@example.com'}),['whatsapp']);
 assert.deepEqual(availableReplyChannels({source:'WhatsApp',phone:'+923001234567',external_message_id:'wamid-1',email:'patient@example.com',email_reply_consent:true}),['email','whatsapp']);
 assert.equal(selectReplyChannel({source:'Website',phone:'+923001234567'}),null);
 assert.equal(selectReplyChannel({source:'WhatsApp',phone:'+923001234567'}),null);
});
test('unknown source uses email if present, but never assumes a phone supports WhatsApp',()=>{
 assert.equal(selectReplyChannel({source:'Unknown',email:'patient@example.com'}),'email');
 assert.equal(selectReplyChannel({source:'Unknown',phone:'+923001234567'}),null);
 assert.equal(selectReplyChannel({source:'Unknown'}),null);
});
