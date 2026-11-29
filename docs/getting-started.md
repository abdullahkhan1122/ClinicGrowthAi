# Getting the services ready

These steps establish a test environment. Use synthetic data only until the end-to-end flow and security controls are verified.

## 1. Supabase

1. Create a project at https://supabase.com/dashboard. Note your database password in a password manager.
2. In the project dashboard, find its project URL and API keys. Copy the project URL, the publishable/anon key, and the server-only service-role/secret key into `.env.local` under the corresponding names in `.env.example`. Never share the service-role key publicly.
3. In the SQL editor, execute `supabase/migrations/20261129000000_core.sql`, then `supabase/migrations/20261129010000_intake.sql`, then `supabase/migrations/20261129020000_booking.sql`, `supabase/migrations/20261129030000_catalog.sql`, and `supabase/migrations/20261129040000_approval_safety.sql`, and `supabase/migrations/20261129050000_slot_compatibility.sql`, and `supabase/migrations/20261129060000_email_delivery.sql`, and `supabase/migrations/20261129070000_agent_rate_limit.sql`, and `supabase/migrations/20261129080000_demo_longer_slots.sql` in that order.
4. Create an email/password user under Authentication > Users. Copy its user UUID into `CLINIC_OWNER_USER_ID` in `.env.local`. This staff user owns the real intake records.
5. For the isolated browser demo, enable anonymous sign-ins if desired, and configure appropriate abuse controls. The `/live` staff inbox uses email/password.

## 2. Gemini

Create a Gemini API key in Google AI Studio and put it in `.env.local` as `GOOGLE_API_KEY`. See https://ai.google.dev/gemini-api/docs/api-key. API calls may incur charges; configure an appropriate spending limit and review provider pricing yourself. The Gemini free tier has quota limits; use fictional data during testing. If the primary model reaches quota, the app can use `GEMINI_FALLBACK_MODEL` (default `gemini-3.5-flash-lite`) and labels this in the run activity. If both models are unavailable, it reports an error.

## 3. Run locally

Copy `.env.example` to `.env.local` if you have not already. Set `PUBLIC_INTAKE_ENABLED=true` after adding the Supabase configuration. Run `npm install` and `npm run dev`. Open `/intake`, submit a fictional inquiry, then sign in at `/live` and review it. Do not enable actual WhatsApp sending yet. Tell the developer when the file is ready without sending its contents.

## 4. Meta WhatsApp

Create or use a Meta developer app with the WhatsApp use case and a test business phone number. The app needs a reachable HTTPS webhook before Meta can verify it. Once a deployed URL exists, set its callback to `https://YOUR-DOMAIN/api/webhooks/whatsapp` and use the same random verification token in Meta and `.env.local`. Set `WHATSAPP_APP_SECRET`, `WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_ACCESS_TOKEN`, and a supported `WHATSAPP_API_VERSION` in your server environment. Subscribe to messages and use Meta's test recipient. Start with `WHATSAPP_SEND_ENABLED=false`; enable only after the inbound webhook and staff approval flow have been verified.

Meta, Supabase and Gemini setup may involve billing, rate limits or approvals. No paid service or production messaging has been enabled by this repository. See `docs/integrations.md` for technical limitations.

## Email replies with Resend

Create a Resend account, add a domain you control, and verify the DNS records in Resend. Create an API key and set `RESEND_API_KEY` and `RESEND_FROM_EMAIL` (an address on the verified domain) in `.env.local`. Keep `EMAIL_SEND_ENABLED=false` until the SQL migration and a controlled end-to-end test are complete. Only the configured clinic staff account can send an approved reply; approval binds the email recipient, and the application rechecks consent and contact history before sending. Resend accepting a request is not proof of delivery. A send with an uncertain outcome must be checked in Resend before any retry. Website inquiries require an email address. WhatsApp requires an independently verified incoming conversation and remains separately configured. Use fictional data until a complete privacy and security review has been performed.

## Gmail sender for a low-volume demo

For a personal Gmail account, enable Google 2-Step Verification and create an app password at https://myaccount.google.com/apppasswords. Set `EMAIL_PROVIDER=gmail`, `GMAIL_USER` to the sending Gmail address, and `GMAIL_APP_PASSWORD` to the app password in `.env.local`. Keep the password server-side. Set `EMAIL_SEND_ENABLED=true` only when ready for a controlled test. The configured Gmail account sends to the approved inquiry's email address; this is not limited to Gmail recipients. Gmail applies account-specific sending limits and may block or delay messages. SMTP acceptance is not proof of inbox delivery, and uncertain outcomes must be checked before retrying. Gmail is a low-volume challenge option, not a verified production delivery setup.

## Agent scope and sessions

The agent uses a model-based scope check and directs clinical or ambiguous requests to staff; this is not a guarantee against prompt injection or wrong answers. Review every draft. Once the agent-rate migration is applied, authenticated staff have 30 agent requests per hour and anonymous demo users have 10. These limits are separate from Gemini provider quota. The clinic browser signs out after 30 minutes of inactivity or eight hours total. This is a client-side convenience control; configure and verify server-side session limits in Supabase for production.

## Patient assistant and clinical referrals

The inquiry page includes a service-navigation assistant for fictional demo questions. It can suggest an existing catalog service and transfer that selection to the inquiry form; it does not create or confirm an appointment. Symptom questions are directed toward qualified clinical assessment and emergency care when appropriate; the assistant is not a clinical triage tool. Questions may be processed by the configured AI provider, so do not use real personal or medical information. The inquiry agent can present an editable clinical referral preview to staff, but clinical cases cannot use the standard approval/sending path; the preview is not persisted or sent.
