// Conservative routing cues; the model classifier is an additional check, not clinical triage.
export function containsClinicalCue(text){
 return /\b(pain|painful|hurt|hurts|ache|aching|swoll?en|swelling|infection|abscess|bleed(?:ing)?|breath(?:ing)?|swallow(?:ing)?|fever|medicine|medication|antibiotic|prescription|diagnos(?:is|e)|dard|soojan|sojan|sujan|suj|bukhar|dawai|dawa|takleef)\b|درد|سوجن|سوجھ|بخار|سانس|نگل|دوا|خون/i.test(text);
}
export function containsContactDetails(text){return /[\w.+-]+@[\w.-]+\.[a-z]{2,}|(?:\+?\d[\d\s().-]{6,}\d)/i.test(text)}
export const clinicalPatientReply='Please contact a dentist promptly for an assessment. If you have difficulty breathing or swallowing, or severe swelling, seek emergency care immediately. The clinic team can help you request a consultation; this assistant cannot diagnose or recommend treatment.';

/** Cosmetic interest only; urgent or symptom cues take precedence. */
export function isCosmeticInterest(text){return /\b(yellow|yellowing|stain(?:ed|ing|s)?|discolou?r(?:ed|ation)?|p[ei]lay|peelay)\b|پیلا|پیلے|داغ/i.test(text)}

export function asksAboutPrice(text){return /\b(price|cost|fee|charges?|rate|how much|kitna|kitni|kitne)\b|قیمت|کتنے/i.test(text)}
export function asksAboutService(text){return /\b(what is|what does|explain|tell me about|information about|kya hai)\b|کیا ہے/i.test(text)}
