# Integration setup and current limits

## Required local settings

Copy `.env.example` to `.env.local`. Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` to the project values; `SUPABASE_SERVICE_ROLE_KEY` is a server-only secret, and must never appear in browser code or a repository. Set `GOOGLE_API_KEY` and optionally `GEMINI_MODEL` for the agent. Create a Supabase Auth email/password user for the clinic, then set `CLINIC_OWNER_USER_ID` to that user's UUID. Apply both migrations in order, then set `PUBLIC_INTAKE_ENABLED=true` to enable `/intake`. A staff user can sign in at `/live`.

Never paste secrets into chat. The `.env.local` file is gitignored. For deployment, add secrets in your hosting provider's environment settings.

The website form records consent and persists inquiries in Supabase. The live inbox retrieves records under the signed-in user's row-level security policy and can invoke the Deep Agent and save a reviewed draft. The public form and live database path require testing against a configured Supabase project. Basic per-IP throttling is implemented; production bot mitigation, consent records, configurable clinic membership, monitoring, retention, security review, and data-protection agreements are still needed. Use synthetic data while validating. This prototype is not cleared for real patient data.

## WhatsApp

The Meta Cloud API test integration supports guided text intake, explicit permission, staff-reviewed drafts, and staff choice of available reply channel. Follow [WhatsApp test setup](whatsapp-testing.md) for configuration, constraints and current limitations. It has not yet been verified end to end with a real Meta account.

## Accuracy

The agent must be evaluated against a representative test set, with opt-outs, missing knowledge, adversarial messages, and clinical concerns. A working build does not measure model accuracy. Staff review is required, and the agent must not give clinical advice.
