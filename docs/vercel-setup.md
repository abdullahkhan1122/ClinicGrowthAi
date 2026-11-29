# Deploy the complete demo to Vercel

This checklist configures the same Supabase project and provider accounts used by the local application. That means the staff account and clinic records are shared between local and Vercel. Browser sessions are separate, so sign in on the Vercel URL with the same clinic email and password. The public reviewer demo creates an isolated anonymous workspace and does not use the clinic login.

## 1. Import the repository

1. Push the latest local commit to the GitHub repository.
2. In the Vercel dashboard, choose **Add New > Project** and import `abdullahkhan1122/ClinicGrowthAi`.
3. Select the Next.js framework preset. Use the repository root and the default build command (`npm run build`).
4. Before deploying, open the project's **Environment Variables** section. Copy the values privately from `.env.local` into the matching entries. Do not put secrets into the repository or share screenshots containing them.

## 2. Add environment variables

For the reviewer demo, staff login and the Gemini agent:

```text
NEXT_PUBLIC_SUPABASE_URL
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY
SUPABASE_SERVICE_ROLE_KEY
CLINIC_OWNER_USER_ID
GOOGLE_API_KEY
GEMINI_MODEL
GEMINI_FALLBACK_MODEL
```

The fallback model is optional and must be available to your Google account. Configure the other variables with their matching `.env.local` values. Only the Supabase URL and publishable key are intended for the browser; keep all other credentials server-side. If the fallback variable is omitted, the code uses its configured default, which may not be available to your account.

For the public inquiry form and patient assistant:

```text
PUBLIC_INTAKE_ENABLED
```

Set it to `true` only when the service role key and clinic owner are configured and you intend to open the form. The form writes to that owner's workspace.

For Gmail delivery:

```text
EMAIL_PROVIDER
EMAIL_SEND_ENABLED
GMAIL_USER
GMAIL_APP_PASSWORD
```

Use `EMAIL_PROVIDER=gmail` and enable sending only when the account and app password are ready. If using Resend instead, configure `EMAIL_PROVIDER=resend`, `RESEND_API_KEY`, and `RESEND_FROM_EMAIL`.

For the controlled WhatsApp test:

```text
WHATSAPP_VERIFY_TOKEN
WHATSAPP_APP_SECRET
WHATSAPP_PHONE_NUMBER_ID
WHATSAPP_ACCESS_TOKEN
WHATSAPP_API_VERSION
WHATSAPP_TEST_RECIPIENTS
WHATSAPP_SEND_ENABLED
WHATSAPP_INTAKE_ENABLED
```

The test implementation is restricted to the allowlisted recipient. Both WhatsApp flags must be `true` for the guided intake and reply test. Do not expose the access token, verify token, app secret or app password in browser variables.

Add variables to the **Production** environment. Add them to Preview only if you intentionally want preview deployments to connect to the same services. Changes to environment variables require a new deployment. Check the full values and flags; copying only the variable names does not configure the app.

## 3. Check Supabase and sign-in

- Apply every migration in `supabase/migrations`, in filename order, to the Supabase project you configured in Vercel.
- Enable anonymous sign-ins for the reviewer demo.
- Confirm the staff email/password user exists in that project and that `CLINIC_OWNER_USER_ID` is its user ID.
- If using email confirmation, password reset, OAuth, or other redirect-based authentication, configure the production Site URL and allowed redirect URLs in Supabase Authentication. Local password sign-in does not itself require an OAuth redirect.
- Rotate any credentials previously exposed in chat before putting replacements into Vercel.

## 4. Deploy and connect WhatsApp

Deploy and wait for Vercel to report that the build is ready. In Meta's app dashboard, update the callback to:

```text
https://YOUR-PROJECT.vercel.app/api/webhooks/whatsapp
```

Use the same private `WHATSAPP_VERIFY_TOKEN` configured in Vercel. Confirm the `messages` field is subscribed and that the WhatsApp Business account is subscribed to the correct Meta app. A Meta app callback points to the configured endpoint; switching it from the temporary tunnel to Vercel means new events go to Vercel instead. Keep both deployments on the same database only if sharing their records is intended.

## 5. Verify the deployed product

Open the public URL in a private browser window and check:

1. `/demo`: start a fresh anonymous demo, generate an AI draft, approve it, simulate a follow-up and reload to verify persistence.
2. `/live`: sign in with the clinic account, inspect the inbox and guidance, then sign out. Check that an expired session returns to sign-in.
3. `/intake`: submit a fictional inquiry and verify it reaches the clinic inbox. Do not enter real patient data.
4. Optional email: explicitly send one approved test reply to an address you control. Check the provider and recipient inbox; acceptance does not guarantee delivery.
5. Optional WhatsApp: from the Meta-registered test recipient, message the test number, complete the guided intake and confirm the inbox receives it. For a later message, check that the acknowledgment arrives. Send an approved staff reply only within the applicable 24-hour window and after confirming the recipient.
6. Check Vercel function logs for errors, and confirm that the production URL is accessible without Vercel deployment protection if it is to be reviewed publicly.

The reviewer demo is synthetic. Appointment slots and bookings are simulated and must not be represented as real calendar availability. Full production healthcare use requires a separate security, privacy, operations and clinical review.
