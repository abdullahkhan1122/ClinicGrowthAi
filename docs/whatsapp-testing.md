# WhatsApp test setup

This is a controlled Meta Cloud API demonstration. Use fictional inquiry details and your own Meta-registered test phone. A patient-initiated message starts a guided intake: name, service, question, optional email, and permission. Completed inquiries appear in the clinic inbox. Staff review drafts and choose one available delivery channel. Email is offered for WhatsApp inquiries only when the sender explicitly agreed to it; a number on a website form alone does not establish WhatsApp consent.

## Configure Meta and the local app

1. In Meta's app dashboard, open WhatsApp API Setup. Select the test business number and add your own WhatsApp number as a permitted recipient. Verify it as instructed there.
2. Put these values in `.env.local`, not in chat: `WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_ACCESS_TOKEN`, `WHATSAPP_APP_SECRET` (from app settings), and `WHATSAPP_API_VERSION` (for example, the version shown in Meta's API request, including the `v`). Put your own allowed test phone in `WHATSAPP_TEST_RECIPIENTS` as international digits including the country code, without spaces. A comma-separated list is supported.
3. Set `WHATSAPP_INTAKE_ENABLED=true` and `WHATSAPP_SEND_ENABLED=true` only for the controlled test, then restart the local server so the environment is reloaded. The generated `WHATSAPP_VERIFY_TOKEN` is already in `.env.local`; use that same value in Meta, and keep it private.
4. In Meta's WhatsApp configuration, enter the temporary HTTPS callback ending in `/api/webhooks/whatsapp` and the verify token. Subscribe the WhatsApp app to the **messages** webhook field. The local-only proxy and Cloudflare tunnel must remain running. A newly started Quick Tunnel has a different URL; update the callback if it changes.
5. From your registered WhatsApp test phone, send the Meta test number a message and follow the prompts. In the clinic inbox, review the inquiry and approve the draft before choosing a channel. The app never automatically sends an AI draft. Reply STOP to opt out.

Meta test access tokens can expire. Replacing one requires a server restart. Only explicitly allowlisted test recipients are permitted. WhatsApp free-form replies require an open 24-hour window after the patient's most recent message. After a new patient message, edit and reapprove an existing draft before sending. Acceptance by Meta is not proof of delivery; an uncertain send is not automatically retried.

The guided intake currently accepts text only and keeps one active intake per phone number. A new message after one minute of inactivity starts a fresh inquiry; earlier records remain available. Clinical cues are routed to staff using conservative checks, which are not comprehensive clinical triage. This demo is not cleared for real patient data or production healthcare use. The temporary tunnel is not the Vercel deployment required for the challenge.

See [Meta's setup guide](https://developers.facebook.com/documentation/business-messaging/whatsapp/get-started), [Meta pricing](https://developers.facebook.com/documentation/business-messaging/whatsapp/pricing), and [Cloudflare Quick Tunnels](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/).
