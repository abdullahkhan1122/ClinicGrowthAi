# ClinicGrowth AI

ClinicGrowth AI is a clinic inquiry assistant built for the Z360 Deep Agent take-home challenge. It helps a fictional dental clinic turn an inquiry into a staff-reviewed follow-up. The agent reads the inquiry, checks clinic guidance and the service catalog, and prepares a response for a person to review. A separate copilot answers administrative questions about the workspace.

The product is a technical demonstration, not a clinical system. Use fictional information. Appointment slots and bookings in the demo are simulated. The application does not diagnose, prescribe, or establish real clinic availability.

## Interface

### Landing page

![ClinicGrowth AI landing page](docs/screenshots/landing.png)

### Patient inquiry form

![Patient inquiry form](docs/screenshots/intake.png)

The screenshots were captured from the local application. The reviewer demo is available at `/demo` after the project is configured and running. The staff workspace is at `/live`, and the public inquiry form is at `/intake`.

## The workflow

1. A patient submits a question through the inquiry form, or starts a configured WhatsApp conversation.
2. Clinic staff open the inquiry and review contact permission and any clinical concerns.
3. The Deep Agent retrieves the inquiry, clinic guidance, service information, and scheduling context. It prepares an administrative draft.
4. Staff review, edit, approve, reject, or simulate the draft. Eligible configured inquiries can be sent by email or WhatsApp after an explicit confirmation.
5. In the reviewer demo, a fictional follow-up and appointment can be simulated without contacting a patient.

The copilot is an administrative tool for staff. It can answer questions about inquiries, services, prices, and simulated scheduling using the workspace data. It does not independently book an appointment or send an AI draft.

## Technology

| Area | Implementation |
| --- | --- |
| Interface | Next.js App Router, React, TypeScript, Tailwind CSS, shadcn UI components |
| Backend | Supabase Postgres, Auth, row-level security, database functions |
| Agent | TypeScript Deep Agents SDK built on LangGraph |
| Model | Google Gemini, with configurable fallback |
| Channels | Public inquiry form, optional Gmail or Resend email, optional Meta WhatsApp Cloud API |
| Hosting target | Vercel |

The agent runs server-side in Next.js. API keys and the Supabase service role key must remain on the server.

## Architecture

```text
Browser
  |
  |  /demo, /live, /intake
  v
Next.js application and API routes
  |                    |
  |                    +-- Gemini via the Deep Agent
  |                         +-- get_inquiry
  |                         +-- get_clinic_policies
  |                         +-- get_available_appointments
  |
  +-- Supabase Auth, Postgres, RLS and database functions
  +-- Optional Gmail / Resend and Meta WhatsApp APIs
```

The inquiry agent uses tools rather than relying solely on the prompt. Application checks evaluate permission, opt-outs, recent contact, closed inquiries, and clinical flags. Staff approval is stored in the database. Provider acceptance and delivery are different states, and uncertain send outcomes should be checked before retrying.

The copilot has its own tools for workspace information. Clinic guidance is editable, but free-text instructions are not a hard guarantee that every model response will comply. Service prices come from the active service catalog. Simulated slots do not become a verified calendar merely because guidance mentions clinic hours or closures.

## Requirements

- Node.js 20 or newer and npm
- A Supabase project
- A Google AI Studio API key with access to a supported Gemini model
- A Vercel account for deployment
- Optional: Gmail with an app password, or a verified Resend sender
- Optional: a Meta developer app, WhatsApp Cloud API number, and an HTTPS webhook

Meta and email credentials are not necessary to explore the isolated simulated reviewer demo.

## Local setup

### 1. Clone and install

```bash
git clone https://github.com/abdullahkhan1122/ClinicGrowthAi.git
cd ClinicGrowthAi
npm install
cp .env.example .env.local
```

### 2. Create a Supabase project

Create a project in the [Supabase dashboard](https://supabase.com/dashboard). From the project's API settings, copy the project URL and publishable key into `.env.local`:

```env
NEXT_PUBLIC_SUPABASE_URL=your_project_url
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=your_publishable_key
```

For server-only features, add the project's secret or service role key:

```env
SUPABASE_SERVICE_ROLE_KEY=your_server_only_key
```

Never put the service role key in a `NEXT_PUBLIC_` variable or commit `.env.local`.

### 3. Apply database migrations

In Supabase, open **SQL Editor**, create a new query, and run the complete contents of each file in `supabase/migrations` in filename order. Do not skip earlier migrations. The later files depend on tables and functions created by the earlier ones.

For example, start with `20261129000000_core.sql` and continue through `20261129160000_whatsapp_restart_after_stop.sql`. Run each file once and resolve any reported error before continuing. Existing projects should back up data and review migrations before applying them.

The migrations establish the application tables, owner-scoped policies, demo seeding functions, appointment safeguards, agent limits, channel delivery checks, activity records, and WhatsApp intake workflow.

### 4. Enable the reviewer demo

In Supabase Authentication settings, enable anonymous sign-ins. The `/demo` page creates an isolated anonymous user and seeds fictional records for that user. The browser needs the Supabase URL and publishable key above; it must not receive the service role key.

Anonymous accounts and public endpoints can create cost and abuse risk. Configure appropriate Supabase and hosting limits, monitor usage, and apply stronger abuse controls before opening the system to an unrestricted audience.

### 5. Configure Gemini

Create a key in [Google AI Studio](https://aistudio.google.com/) and put it in `.env.local`:

```env
GOOGLE_API_KEY=your_gemini_key
GEMINI_MODEL=gemini-2.5-flash
GEMINI_FALLBACK_MODEL=your_available_fallback_model
```

Model availability and quotas depend on your Google account. Set the fallback to a model available to your account. If both models are unavailable or over quota, the agent reports an error instead of inventing a successful run.

### 6. Run locally

```bash
npm run dev
```

Open `http://localhost:3000`. Choose **Try the demo**, then start the isolated workspace. Select an inquiry, generate a draft, review it, and simulate the follow-up. For a scheduling demonstration, choose a suitable simulated time and record the fictional patient's acceptance before confirming the simulated booking.

To use the staff workspace, create a Supabase Auth user and put its user ID in the server environment as `CLINIC_OWNER_USER_ID`. The optional seed scripts use that owner:

```bash
npm run seed:catalog
npm run seed:samples
```

The public form requires `PUBLIC_INTAKE_ENABLED=true` and a configured clinic owner. It writes to the configured owner's workspace. Use fictional information until the deployment has undergone the appropriate privacy and security review.

## Clinic guidance and services

In **Clinic knowledge**, staff can edit service names, descriptions, prices, and durations, and save or clear clinic guidance. The page displays the active saved guidance. The inquiry agent reads it when preparing a draft, and the run details show the guidance it retrieved.

Guidance is model context rather than an executable scheduling rule. Staff must check the draft, any clinical concerns, and actual availability. Avoid conflicting rules, keep guidance concise, and never include secrets.

## Optional email delivery

Email sending is disabled unless explicitly enabled. Configure one provider on the server.

For Gmail, enable Google two-step verification, create an app password, and set:

```env
EMAIL_PROVIDER=gmail
GMAIL_USER=your_sending_address
GMAIL_APP_PASSWORD=your_app_password
EMAIL_SEND_ENABLED=true
```

For Resend, use a sender address permitted by your Resend account and configure:

```env
EMAIL_PROVIDER=resend
RESEND_API_KEY=your_api_key
RESEND_FROM_EMAIL=your_sender_address
EMAIL_SEND_ENABLED=true
```

The staff member must review and approve a draft and confirm the recipient. A message marked accepted has been accepted by the provider; that is not always proof of delivery. Never automatically retry an uncertain result. The demo-specific test delivery is restricted to the configured test cases and recipients in the database migration; replace this prototype policy before any broader deployment.

## Optional WhatsApp testing

This integration uses Meta's official WhatsApp Cloud API. Configure the Meta app, test business number, approved test recipient, and webhook before enabling it:

```env
WHATSAPP_VERIFY_TOKEN=your_private_random_verify_token
WHATSAPP_APP_SECRET=your_meta_app_secret
WHATSAPP_PHONE_NUMBER_ID=your_business_phone_number_id
WHATSAPP_ACCESS_TOKEN=your_meta_access_token
WHATSAPP_API_VERSION=v25.0
WHATSAPP_TEST_RECIPIENTS=your_test_number_in_international_digits
WHATSAPP_SEND_ENABLED=true
WHATSAPP_INTAKE_ENABLED=true
```

The API version is an example. Use a version supported by your Meta app. Subscribe the WhatsApp Business account and the `messages` field to your app, and configure a reachable HTTPS callback at `/api/webhooks/whatsapp`. Incoming webhook signatures are checked with the app secret. The test implementation only accepts configured recipient numbers.

The guided intake asks for a name, service, administrative question, optional email, and permission. Later messages are added to the same inquiry and acknowledged. After one minute without an incoming message, the next message starts a new inquiry. STOP or UNSUBSCRIBE opts out. A later Hi starts a new intake and asks for contact permission again. The flow currently handles text messages, not a full general-purpose clinical chatbot. Staff review and approve drafts before dispatch. WhatsApp free-form messages require an open customer-service window under Meta's rules; messages outside that window require a supported template workflow, which is not implemented here.

For temporary local testing, use an HTTPS tunnel pointed at a webhook-only proxy. A temporary tunnel can stop or change its address; update Meta's callback if that happens. It is not a Vercel deployment. See [WhatsApp testing](docs/whatsapp-testing.md) for the complete setup and [Meta's documentation](https://developers.facebook.com/documentation/business-messaging/whatsapp/get-started) for current account requirements.

## Deploy to Vercel

For a full feature-by-feature checklist, see [Vercel setup](docs/vercel-setup.md).

1. Push the project to a GitHub repository and import it into Vercel.
2. Use the Next.js framework preset and the default build command, `npm run build`.
3. Add `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_API_KEY`, and any other environment variables required by the features you enable. Add server secrets as server environment variables, not public variables.
4. Apply all database migrations to the connected Supabase project and enable anonymous sign-ins for the reviewer demo.
5. Deploy. Open the production URL in a private browser window and run `/demo` from start to finish without signing in.
6. If using WhatsApp, update Meta's callback to the deployed HTTPS webhook and complete an end-to-end test. Do not rely on a local tunnel for a reviewer-facing deployment.
7. Verify model quota, test opt-out handling, confirm synthetic booking persistence, and check Vercel logs for errors.

A repository push alone does not create or verify a live Vercel deployment. The challenge submission requires the actual public URL.

## Commands

```bash
npm run dev           # local development
npm run build         # production build and TypeScript checks
npm test              # deterministic Node test suite
npm run seed:catalog  # seed catalog for the configured owner
npm run seed:samples  # seed fictional inquiries for the configured owner
```

## Project structure

```text
app/                    Pages and server API routes
components/             Interface components, including shadcn UI components
lib/                    Eligibility, scheduling, model, Supabase and integration helpers
supabase/migrations/    Ordered database schema and function changes
scripts/                Optional fictional-data seed scripts
tests/                  Deterministic tests
docs/                   Deployment, evaluation, architecture and demo notes
```

Key routes include `app/api/agent/route.ts` for the inquiry Deep Agent, `app/api/assistant/route.ts` for the copilot, and `app/api/webhooks/whatsapp/route.ts` for Meta events.

## Testing and limitations

Run `npm test` for deterministic checks covering eligibility, clinical escalation, scheduling compatibility, session expiry, WhatsApp signatures, and reply-channel selection. The project has also been smoke-tested against connected Supabase and Gemini services. See [evaluation](docs/evaluation.md) for the recorded scope of earlier checks.

These tests do not prove clinical accuracy, comprehensive prompt-injection resistance, provider delivery, or production readiness. Appointment availability is simulated. Clinical and crisis detection is incomplete and must not be treated as medical triage. Agent state and human review are stored in application records; durable LangGraph checkpoint and interrupt/resume support is not implemented. The free-text policy editor is not a rule engine. The test WhatsApp integration uses an allowlist, one active intake per number, and a temporary or separately deployed webhook. Free-tier model limits and external providers can interrupt a demo.

For a production healthcare product, conduct a dedicated security and privacy review, validate legal requirements, add operational monitoring and abuse protection, verify consent and retention practices, integrate a real scheduling system, and evaluate the agent with representative cases and qualified reviewers.

## Challenge submission

The Z360 challenge requests a public Vercel URL, accessible repository, 3–5 minute demo video, and a short written note describing the problem, harness, work performed, time taken, and next steps. See [demo script](docs/demo-script.md) and [submission note](docs/submission-note.md). Replace draft statements with verified deployment details and your actual development time before submitting.
