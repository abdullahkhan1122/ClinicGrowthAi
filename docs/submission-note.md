# Submission note

ClinicGrowth AI helps a fictional dental clinic respond to administrative inquiries. Staff review an inquiry, ask the agent to prepare a follow-up, and approve or edit the draft. The reviewer demo includes fictional data and simulated appointment coordination.

The TypeScript Deep Agent runs in Next.js using Gemini. Its tools retrieve the inquiry and follow-up history, clinic guidance and active services, and scheduling context from Supabase. Deterministic checks handle contact permission, opt-outs, recent follow-ups, and clinical flags. Supabase stores workspace records, and staff approval precedes outbound communication. A separate copilot answers administrative questions using workspace tools.

The application also supports a controlled Meta WhatsApp intake test and optional email delivery. These integrations require provider setup; they are not required for the isolated reviewer demo. All demo appointments are simulated, and staff must verify real availability. Free-text clinic guidance is model context, not a scheduling rule engine.

Local checks include a production build, the deterministic test suite, and a connected anonymous reviewer smoke test that seeded an isolated workspace and obtained a nonempty agent draft. These checks are not evidence of clinical accuracy or production readiness.

Before submitting, add the verified Vercel URL and the actual time spent. Record the demonstration video and check the public demo in a private browser window. With more time, I would add structured operating hours and calendar integration, a wider evaluation set, durable LangGraph checkpoints, improved observability and abuse controls, and a production security and privacy review.

Development time: [add actual time]

Live URL: [add verified Vercel URL]

Repository: https://github.com/abdullahkhan1122/ClinicGrowthAi

Demo video: [add accessible video URL]
