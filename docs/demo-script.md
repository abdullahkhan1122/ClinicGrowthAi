# ClinicGrowth AI demo script

Target length: 3–5 minutes. Record your screen and narrate in your own voice. Use fictional information only.

## 0:00–0:35: Introduction

Hi, I’m Muhammad Abdullah, and this is ClinicGrowth AI.

The problem I chose is clinic inquiry management. Clinics receive questions about services, prices, and appointments, and staff need to respond with the right clinic information while checking contact permission and recognizing questions that need clinical attention.

ClinicGrowth AI helps staff prepare those administrative responses while keeping the team in control of the final decision.

## 0:35–1:10: Product overview

[Show the landing page, then click Try the demo and Start live demo.]

The application includes a patient inquiry form and a clinic workspace. The reviewer demo opens an isolated workspace with fictional inquiries, so it can be tested without a clinic account.

Staff can investigate inquiries, review draft responses, and ask an administrative copilot about the clinic. All appointment times shown in this demo are simulated.

## 1:10–2:20: Agent workflow

[Select an eligible inquiry, generate a draft, and show the run details.]

Here I’ll select an inquiry and ask the agent to prepare a response. The agent uses tools to retrieve the inquiry and its follow-up history, read the clinic’s saved guidance and service catalog, and check scheduling context.

The patient asked about [describe the question actually shown]. The agent prepared this draft using the information available in the workspace. The run details show the checks and guidance it retrieved.

A staff member can edit the draft, approve it, or reject it and provide instructions for a new version. I’ll approve this draft and simulate the follow-up. No patient is contacted in the reviewer demo.

[If time allows, show an available simulated slot and record simulated acceptance.]

## 2:20–2:50: Guardrails

[Select an opted-out inquiry.]

The application checks contact permission and opt-outs before preparing a routine follow-up. This record has opted out, so the follow-up is blocked. Clinical concerns require qualified staff review; the assistant does not diagnose or prescribe.

## 2:50–3:35: Harness and architecture

[Show the repository or describe the architecture while the app remains visible.]

The frontend uses Next.js, Tailwind, and shadcn UI. Supabase provides authentication, persistence, and row-level security. The agent is built in TypeScript with the Deep Agents SDK on LangGraph, and it uses Gemini.

The three inquiry tools retrieve the inquiry, clinic knowledge and service information, and scheduling context. Staff approval is stored as application state. The agent does not automatically send its draft or make a real appointment.

## 3:35–4:10: Testing and tradeoffs

I checked the production build, ran the automated tests, and tested a fresh reviewer workspace against the deployed agent.

There are important limits. Appointment availability in this demo is simulated. Free-text clinic guidance is context for the model, not an enforceable scheduling rule, and model responses can be wrong. Staff need to review the draft and verify any real availability.

With more time, I would integrate a real calendar, add structured clinic hours and closure rules, expand the agent evaluation set, add durable LangGraph checkpoints and stronger monitoring, and conduct a security and privacy review.

## 4:10–4:20: Closing

That’s ClinicGrowth AI: an assistant for helping clinic staff handle inquiries with better context and human review. Thank you for watching.
