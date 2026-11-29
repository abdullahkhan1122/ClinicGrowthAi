import { createHmac, timingSafeEqual } from 'node:crypto';
export function validMetaSignature(body, signature, secret) {
 if (!secret || !/^sha256=[0-9a-f]{64}$/i.test(signature || '')) return false;
 const actual=Buffer.from(signature.slice(7),'hex');
 const expected=createHmac('sha256',secret).update(body).digest();
 return actual.length===expected.length && timingSafeEqual(actual,expected);
}
