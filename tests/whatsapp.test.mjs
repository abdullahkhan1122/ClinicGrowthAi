import test from 'node:test';
import assert from 'node:assert/strict';
import {createHmac} from 'node:crypto';
import {validMetaSignature} from '../lib/whatsapp-signature.mjs';
test('webhook signatures reject tampering and invalid inputs',()=>{const body='{"object":"whatsapp_business_account"}',secret='test-secret';const sig='sha256='+createHmac('sha256',secret).update(body).digest('hex');assert.equal(validMetaSignature(body,sig,secret),true);assert.equal(validMetaSignature(body+' ',sig,secret),false);assert.equal(validMetaSignature(body,'sha256=123',secret),false);assert.equal(validMetaSignature(body,sig,''),false)});
