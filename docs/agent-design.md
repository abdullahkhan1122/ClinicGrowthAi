# Agent design

ClinicGrowth uses the TypeScript Deep Agents SDK (built on LangGraph), with a Gemini model configured server-side. This keeps the challenge stack in a single Next.js deployment.

The inquiry investigator retrieves the selected inquiry and recent follow-up history, clinic policies and service details, and available appointment slots through custom tools. Contact permission, opt-outs, clinical flags, recent follow-ups, and closed status are checked in deterministic application code. The activity list reports checks and tool calls that actually occurred; it is not a streaming trace. The model drafts a response, and staff can edit and approve it. Drafts and outcome status are stored in Supabase.

The separate administrative copilot uses tools for the inquiry queue, clinic knowledge, and appointment availability. It can answer questions about the accessible workspace; it does not autonomously send messages, diagnose, or book. It displays the data sources it actually checked.

For fictional inquiries, staff can simulate a follow-up and a patient's acceptance of an available slot. A database function verifies the simulated acceptance and staff confirmation, locks the slot, and records an appointment atomically; concurrent double-booking was smoke-tested. No real patient is contacted or booked in this demo. WhatsApp code is disabled and unverified until Meta setup and end-to-end tests are completed.

When the primary Gemini model reaches quota, the server tries the configured fallback and labels it in activity. It reports an error if neither succeeds. Agent events and completed records persist only as described above; the project does not implement durable LangGraph checkpoints or a resume-after-interrupt mechanism. Human approval is application state, not a LangGraph interrupt. The smoke tests in `evaluation.md` do not establish clinical safety or broad model accuracy.
