# Submission note — draft, not yet ready to submit

ClinicGrowth AI helps a fictional dental clinic manage inquiries, prepare grounded follow-ups, and coordinate simulated appointments. A patient can select a clinic service and submit an inquiry; a staff member can investigate the record, review an AI-generated draft, and record a simulated follow-up. The administrative copilot answers questions about the inquiry queue, clinic knowledge, and appointment availability.

The TypeScript Deep Agent uses Gemini and custom tools to retrieve the inquiry and recent follow-up history, clinic policies and services, and actual demo appointment slots. Deterministic eligibility checks block opt-outs, clinical concerns, recent contact and closed inquiries. Supabase stores records, drafts, simulated patient responses and appointments. Staff approval is an application-level review, and a database transaction checks simulated acceptance and prevents double booking. All examples and appointments are fictional.

A synthetic browser run covered investigation, approval, simulated acceptance, booking and persistence after refresh. The booking transaction was also tested against concurrent requests. These are smoke tests, not proof of clinical safety or broad accuracy; see `evaluation.md` for results. Model quotas can trigger a labeled Gemini fallback.

Still required before submission: deploy a publicly accessible Vercel demo, configure abuse protection, verify the deployed flow, complete the repository and video, and record the actual development time. Meta WhatsApp remains disabled and unverified, and persistent LangGraph checkpoints are not implemented. No real patient or appointment data should be used.
