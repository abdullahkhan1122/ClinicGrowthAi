export const IDLE_SESSION_MS=30*60*1000;
export const MAX_SESSION_MS=8*60*60*1000;
export function isStaffSessionExpired(lastActivity,startedAt,now=Date.now()){
 return !Number.isFinite(lastActivity)||!Number.isFinite(startedAt)||lastActivity<=0||startedAt<=0||lastActivity>now||startedAt>now||now-lastActivity>=IDLE_SESSION_MS||now-startedAt>=MAX_SESSION_MS;
}
