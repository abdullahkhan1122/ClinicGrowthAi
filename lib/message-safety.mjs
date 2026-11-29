/** Conservative cues are an additional safeguard, not a complete safety classifier. */
export function hasUrgentSafetyCue(text){
 return /\b(suicid(?:e|al)|self[- ]harm|kill myself|end my life|hurt myself|harm myself|want to die|do not want to live|don't want to live)\b|خودکشی|اپنی جان لینا/i.test(text||'');
}
export const clarificationDraft='Thank you for reaching out. Could you please tell us how we can help with your clinic inquiry?';
