# ClinicGrowth AI

A focused prototype for clinic staff to review unresolved patient inquiries and prepare follow-ups. The reviewer demo uses fictional data and simulates messages; an optional WhatsApp integration exists but has not been verified and is disabled by default. It is not intended for real patient information or clinical decisions.

## Current status

This repository is **not yet a completed Z360 submission**. A reviewer can use an isolated synthetic workspace to select or create an example inquiry, run the real Gemini-backed Deep Agent, review and approve its saved draft, and record a simulated follow-up. Supabase anonymous sign-in must be enabled for this demo; it was enabled and smoke-tested in the configured project. The public inquiry form and authenticated clinic inbox use Supabase persistence. Synthetic appointment booking passed connected transaction and concurrency smoke tests; persistent LangGraph checkpoints are not implemented; Meta WhatsApp integration is not verified, and no deployed URL exists. Use fictional data only.

## Stack and architecture

Next.js App Router, TypeScript, Tailwind, a local shadcn-style Button component, Supabase Postgres/Auth, and the TypeScript Deep Agents SDK built on LangGraph. The TypeScript agent runs server-side in a Next.js API route, avoiding a second hosting service. The connected synthetic reviewer workflow has been smoke-tested; broader accuracy and production suitability remain unverified.

```mermaid
flowchart LR
 U[Clinic coordinator] --> W[Next.js workspace]
 W --> A[Deep Agent API]
 A --> T[Inquiry and policy tools]
 T --> S[Supabase with RLS]
 W --> L[Supabase-scoped synthetic demo records]
```

## Local setup

1. Install Node.js 20 or later and run `npm install`.
2. Copy `.env.example` to `.env.local`. Set Supabase URL and publishable/anon key and a Google Gemini API key for the agent endpoint. The browser preview does not require these keys.
3. Create a Supabase project, enable anonymous sign-ins and apply all SQL migrations in order as listed in [getting started](docs/getting-started.md).
4. Start `npm run dev`, open http://localhost:3000.
5. Run `npm test` and `npm run build`.

The `seed_demo` function creates synthetic records scoped to the current authenticated user. The agent endpoint expects a Supabase bearer token and an owned inquiry UUID. Do not expose the model key to the browser. Anonymous-auth abuse controls and rate limiting must be configured before public deployment.

## Deployment

Import the repository into Vercel and configure the same environment variables. The challenge requires a live functioning agent, so running real end-to-end checks, adding abuse protection and verifying the deployment are required before sharing it. No live URL has been created. Do not put real patient data into this prototype.

## Limits and next steps

Add durable LangGraph checkpoints, broader agent evaluations, abuse protection, stronger authorization testing and deployment. Optional P2 integrations are not implemented. Prices and names are fictional; availability is never promised. No clinical, legal or privacy compliance is claimed.

See [integration setup](docs/integrations.md) for the live inbox and form.

A synthetic browser workflow including simulated patient acceptance and confirmed demo booking passed on 29 November 2026; see [evaluation](docs/evaluation.md). Anonymous sign-in and cross-user isolation were subsequently smoke-tested. Website intake and fictional booking passed synthetic smoke tests; real WhatsApp delivery remains unverified.

To add fictional samples to the configured clinic owner, run `npm run seed:samples`. Existing records and clinic knowledge are preserved. The reviewer demo has independent synthetic data per anonymous user.

The expanded administrative copilot can read the inquiry queue, clinic knowledge and appointment availability. Apply `supabase/migrations/20261129020000_booking.sql` for synthetic appointment coordination. No real appointment or patient reply is created by the demo.

Meta setup instructions: [docs/whatsapp-setup.md](docs/whatsapp-setup.md). WhatsApp remains unverified and disabled.

The guided reviewer demo and signed-in clinic workspace use separate Supabase sessions and separate records. The staff workspace has an operational overview, inquiry inbox, appointments, clinic knowledge, and AI copilot; the demo uses fictional isolated data.

The staff workspace also includes a recovery centre and an editable service catalog. The recovery priority is currently based on inquiry age alone; it is not clinical triage. Run `npm run seed:catalog` to populate the configured owner’s empty catalog with fictional examples. Current service prices come from that catalog. Appointment suggestions check service duration, but clinician suitability still requires staff verification.

## Focused recovery workflow

The intended challenge workflow is: receive an inquiry, assess contact and safety rules, investigate the inquiry with the Deep Agent and clinic catalog, review an AI-prepared message, and record a follow-up outcome. The recovery centre distinguishes newly received inquiries from older cases; its waiting-time score is based on when the inquiry was created, not the patient's age. It is an administrative sorting aid, not clinical triage.

For a complete reviewer walkthrough, use fictional records: approve a draft, simulate the follow-up, record simulated acceptance, and confirm a simulated appointment. Demo appointment slots include 45-minute and 60-minute options; these are not real clinician availability, and saved closure notes do not automatically block slots. Real booking, automated response processing and outcome analytics remain future work. The optional Gmail sending route sends approved messages when configured; WhatsApp delivery is not yet verified.
# ClinicGrowthAi
