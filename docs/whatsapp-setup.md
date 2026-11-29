# WhatsApp Cloud API test setup

The current WhatsApp integration is not verified with Meta and must remain disabled until tested. Use a Meta test number and synthetic inquiries, never real patient information. Do not paste credentials in chat or commit them.

1. Register at https://developers.facebook.com/async/registration/ and open https://developers.facebook.com/apps.
2. Choose **Create App**, enter a name and email, and select **Connect with customers through WhatsApp**. Select or create the business portfolio Meta requests.
3. Open **Customize use case → Connect on WhatsApp → Quickstart**, then **Start using the API**. Connect or create the messaging account and use Meta's test setup. Add a permitted test recipient as required by the dashboard.
4. From **API Setup**, obtain the phone number ID and generate an access token. Copy them into `.env.local` as `WHATSAPP_PHONE_NUMBER_ID` and `WHATSAPP_ACCESS_TOKEN`. The token provided for testing can expire; do not assume it is permanent.
5. Obtain the Meta app secret from the app's settings and place it in `.env.local` as `WHATSAPP_APP_SECRET`. Generate a long random `WHATSAPP_VERIFY_TOKEN` yourself. Set `WHATSAPP_API_VERSION` to the version shown by Meta (for example, `vXX.0`, replacing XX with the actual version). Leave `WHATSAPP_SEND_ENABLED=false`.
6. Deploy the application to a public HTTPS Vercel URL. Configure server-side values in Vercel environment settings; do not put a secret in a `NEXT_PUBLIC_` variable. New deployments are needed after updating environment variables.
7. In Meta's WhatsApp Configuration/Webhooks section, set the callback URL to `https://YOUR-VERCEL-DOMAIN/api/webhooks/whatsapp` and enter the same verify token. Subscribe to the message events required by the app. Verification and actual receipt require the deployed URL and the same secret values there.
8. Send a fictional test message from the allowed test recipient. Check that it appears in the staff inbox, then test the review process. Sending remains disabled until a complete test is planned and verified. Provider acceptance is not delivery.

Official Meta quickstart: https://developers.facebook.com/documentation/business-messaging/whatsapp/get-started
