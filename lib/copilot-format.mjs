/** Format verified tool data without letting a model recalculate or invent counts. */
export function formatRecoverySummary(summary){
 const c=summary.counts, total=summary.cases.length;
 const lines=[`**Inquiry review: last ${summary.days} days**`,`Reviewed ${total}${summary.truncated?' of the latest inquiries (limited to 100)':' inquiries'}.`,
 `- Ready for follow-up: ${c.eligible}`,
 `- New inquiries: ${c.recent}`,
 `- Awaiting draft or approval action: ${c.pending}`,
 `- Staff review needed: ${c.review}`,
 `- Waiting: ${c.waiting}`,
 `- Contact restricted or clinical review: ${c.excluded}`,
 `- Closed: ${c.resolved}`];
 const ready=summary.cases.filter(x=>x.state==='eligible').slice(0,3);
 if(ready.length)lines.push('',`**Ready to review:** ${ready.map(x=>`${x.patient_name} (${x.service})`).join(', ')}.`);
 else lines.push('','No inquiries are currently ready for recovery outreach.');
 lines.push('','Open Inquiries to review a case before contacting anyone.');return lines.join('\n');
}
export function formatDemoSchedule(slots,guidance){
 const available=slots.filter(s=>s.status==='available'&&Number.isFinite(Date.parse(s.starts_at))).slice(0,5);
 const fmt=new Intl.DateTimeFormat('en-PK',{timeZone:'Asia/Karachi',weekday:'short',day:'numeric',month:'short',year:'numeric',hour:'numeric',minute:'2-digit'});
 const lines=['**Upcoming demo appointment times**'];
 if(available.length)lines.push(...available.map(s=>`- ${fmt.format(new Date(s.starts_at))} PKT`));
 else lines.push('No upcoming simulated slots are available.');
 lines.push('','These times are simulated. Confirm actual availability with staff before offering an appointment.');
 if(guidance.trim())lines.push('','**Saved clinic guidance**',guidance.trim());
 return lines.join('\n');
}
