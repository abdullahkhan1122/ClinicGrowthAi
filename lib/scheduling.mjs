/** Duration-only eligibility for synthetic slots; not a real clinician availability check. */
export function isCompatibleDemoSlot(slot,durations,now=Date.now()){
 if(slot.status!=='available'||durations.length!==1||!Number.isFinite(durations[0])||durations[0]<=0)return false;
 const start=Date.parse(slot.starts_at),end=Date.parse(slot.ends_at);
 return Number.isFinite(start)&&Number.isFinite(end)&&start>now&&end-start>=durations[0]*60000;
}
