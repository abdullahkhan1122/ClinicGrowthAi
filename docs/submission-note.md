# ClinicGrowth AI

**Live application:** https://clinicgrowthai.vercel.app/  
**Repository:** https://github.com/abdullahkhan1122/ClinicGrowthAi  
**Time spent:** Approximately 6–7 hours.

ClinicGrowth AI helps a fictional dental clinic respond to administrative inquiries. Staff can inspect an inquiry, generate an AI draft grounded in clinic information, edit or approve it, and simulate a follow-up. The public reviewer demo uses isolated fictional data and does not require a clinic account.

The agent is built in TypeScript with the Deep Agents SDK on LangGraph and uses Gemini. Its custom tools retrieve the inquiry and follow-up history, saved clinic guidance and active services, and scheduling context from Supabase. Deterministic application checks handle contact permission, opt-outs, recent follow-ups, and clinical flags. Staff review is required before an outbound response. A separate copilot answers administrative questions using workspace tools.

The app uses Next.js, Tailwind, shadcn UI, and Supabase for authentication, persistence, and row-level security. A controlled Meta WhatsApp intake and optional email sending are also available when configured. The reviewer can assess the main agent without connecting either channel.

The local production build and 30 automated tests passed. A connected smoke test created an isolated reviewer workspace on the live deployment and obtained an AI-generated draft. These checks do not establish clinical accuracy, security compliance, or general reliability.

Appointment times and bookings in the demo are simulated. Free-text guidance is model context rather than an enforceable scheduling rule, so staff must verify the answer. The agent is for administrative support and does not diagnose or prescribe. With more time, I would add structured clinic hours and a real calendar, broader agent evaluation, durable LangGraph checkpoints, stronger monitoring and abuse controls, and a dedicated security and privacy review.
