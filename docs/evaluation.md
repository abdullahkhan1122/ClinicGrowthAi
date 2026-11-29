# Evaluation

The browser preview includes examples of an eligible inquiry, opt-out, recent follow-up and clinical concern. The Node test suite passes deterministic checks for consent, opt-out, clinical escalation, the 48-hour boundary, and invalid or future timestamps. It does not establish that the agent, authorization, persistence or end-to-end behavior works. The connected smoke tests below have been run; they do not establish general model accuracy or production safety.

## Connected smoke test (29 November 2026)

A temporary email/password staff account was created for a synthetic test and removed afterward. The application authenticated, seeded synthetic records, retrieved an inquiry and returned HTTP 200 with a nonempty result from the connected Deep Agent. A separate live Gemini harness test verified calls to both custom inquiry and clinic-policy tools. These smoke tests do not measure clinical safety, accuracy, prompt-injection resistance, booking, WhatsApp delivery, or production readiness. Supabase anonymous sign-in was disabled at the time of testing.

A separate website-intake smoke test returned HTTP 201, persisted one fictional record to the configured staff workspace, and removed that test record. This does not evaluate abuse protection or real patient privacy.

## Full synthetic follow-up test

A temporary authenticated user was created and seeded with fictional records. The connected `/api/agent` call returned a draft and recorded evidence of inquiry and clinic-policy tool calls. A draft was saved, approved, changed to simulated, and re-read from Supabase; the opt-out example was blocked. The temporary user and records were then removed. This is a smoke test, not an accuracy evaluation or proof of patient-safety compliance. Website intake and Meta WhatsApp delivery were not part of this test.

The no-account reviewer path was subsequently smoke-tested with two temporary anonymous users: each seeded its own records, cross-user inquiry access returned no rows, one reviewer ran the real agent, saved and approved a draft, simulated the outcome, and re-read its status. Both temporary accounts and their records were deleted. This does not replace a security review, abuse protection, or a larger agent evaluation.

## Expanded administration assistant

A connected Gemini request against a temporary fictional workspace successfully called the inquiry-queue tool and returned an answer. The temporary account was removed. This is a smoke test, not a measure of broader accuracy. Appointment and recovery checks are described below.

## Appointment transaction smoke test

Using a temporary fictional workspace, the system seeded future Pakistan-time slots, blocked booking without a simulated follow-up and patient acceptance, blocked booking without staff confirmation, and processed two simultaneous requests for the same slot with exactly one success. One appointment persisted, and the Deep Agent retrieved actual availability. The temporary account and records were removed. This is a synthetic integration test; it does not prove suitability for real clinic scheduling or patient use.

## Reviewer browser workflow

The first browser run failed because the primary Gemini model had exhausted its free-tier quota; the temporary workspace was removed. A configurable Gemini fallback was added and its tool calling was tested. A second browser run completed: it created an isolated demo, invoked the real agent, rendered the activity and draft, saved approval, simulated follow-up and patient acceptance, confirmed an appointment, then reloaded the page and verified the booking persisted. The temporary workspace was removed. This is a single synthetic end-to-end smoke test, not a general accuracy or security evaluation.

## Staff workspace navigation

A temporary fictional staff account was created and seeded, then tested in a local browser. Sign-in, the overview, inquiries, appointments, clinic knowledge and AI copilot navigation all rendered successfully. The temporary account and records were removed. This verifies navigation and rendering, not the accuracy of every AI answer or readiness for real clinic data.

## Recovery, catalog and approval checks

Two temporary anonymous workspaces were used to check recovery counts and cross-user isolation; both were removed. A separate temporary catalog test verified per-user isolation and that the agent retrieved a modified service price. The approval safety migration was checked with a temporary user: editing an approved message and simulating after a recipient change or opt-out were blocked; an eligible fictional follow-up could proceed. These checks do not constitute a full security or accuracy assessment. The duration-compatibility migration needs a separate connected test after it has been applied.

## Email dispatch safeguards

A temporary anonymous workspace with a fabricated inquiry was used to test the email claim function. Direct claims by the authenticated client, changed recipients, opt-outs and duplicate claims were blocked; an eligible service-role claim succeeded. The temporary workspace was removed. No email was sent. Resend delivery and the full approval-to-delivery flow remain unverified until credentials and a controlled test are available.

## Copilot inquiry details and scheduling guidance

A temporary anonymous workspace with fictional data was used to check the copilot. It returned the latest inquiry's stored test email, declined an unrelated arithmetic question, and displayed a saved December closure alongside a simulated-slot warning when asked about December appointments. A separate closure check also passed; the temporary workspaces were removed. Scheduling notes are free text and do not block database slots. The copilot therefore does not confirm real availability from these simulated slots. These are smoke tests, not proof that model responses are always correct.

## Duration-compatible demo booking

After the longer-slot migration, a temporary fictional workspace created 45- and 60-minute slots. Its 60-minute whitening service rejected a 45-minute slot and successfully recorded a simulated acceptance and booking for a 60-minute slot. The workspace was removed. This test does not verify real scheduling or clinician availability.

## Clinical referral and patient assistant

A temporary fictional workspace was used to exercise the flagged clinical inquiry: the agent returned a non-diagnostic referral preview with an emergency warning and did not save or send it. Public assistant smoke tests covered a fictional symptom question, rejection of contact details in chat, and selecting a catalog service. The workspace was removed. Keyword checks and the model-based classifier cannot detect every symptom or prompt injection; they do not constitute clinical triage or a safety certification. The public assistant's questions may be processed by the configured AI provider, so use fictional information only.

## Unclear inquiries and urgent safety cues

In an isolated fictional workspace, an unclear inquiry produced a standard clarification draft; an explicit urgent safety concern and an opted-out inquiry produced no draft. The temporary workspace was removed. Keyword and model checks are imperfect and cannot ensure detection of every urgent concern. The clarification requires staff approval before any sending.
