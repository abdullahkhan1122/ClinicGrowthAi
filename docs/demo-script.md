# Demo script (3–5 minutes)

**0:00–0:30 — Problem.** Clinic staff need to manage inquiries and coordinate follow-ups without losing context. BrightSmile is fictional, and no real patient data or messages are used.

**0:30–1:15 — Workspace and administration.** Open the live demo. Show isolated sample inquiries and the clinic copilot; ask which inquiries need attention or which services are offered. The copilot retrieves the queue or clinic knowledge before answering.

**1:15–2:45 — Inquiry and appointment.** Select Ayesha or create a fictional example. Run the Deep Agent; show the inquiry, clinic-policy and availability tool checks. Review and approve the generated draft, then simulate the follow-up. Select an available Pakistan-time slot, record a simulated patient acceptance and explicitly approve the demo appointment. Refresh to demonstrate persistence. Explain that no real patient was contacted and no real appointment was made.

**2:45–3:15 — Guardrail.** Select the opted-out example and investigate; show that follow-up is blocked. Clinical requests require qualified staff review.

**3:15–4:15 — Architecture and testing.** Explain Next.js, Supabase and the Gemini-backed Deep Agent, its three custom tools and row-level security. Explain that database booking transactions prevent concurrent double booking. Describe the synthetic browser smoke test and limitations in `docs/evaluation.md`.

**4:15–4:45 — Tradeoffs and next steps.** Explain free-tier model quotas and transparent fallback, simulated communication, WhatsApp test-mode limitations, missing persistent LangGraph checkpoints, abuse protection and verified deployment work. Do not claim broad accuracy or actual clinical compliance.
