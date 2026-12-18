# Chatwoot Custom Patches

`custom-v1.0.0` targets the official `chatwoot/chatwoot:v4.20.1` image. The Dockerfile applies the patches in order, runs focused frontend tests, and rebuilds the browser assets. The resulting image is built on the deployment host; no custom image is published.

## Deploy with an existing Compose file

1. Merge the settings from [the production example](examples/compose.production-custom.yaml) into the existing Compose file. Keep the existing environment, commands, dependencies, volumes, networks, and ports. Use the actual Rails and Sidekiq service names, and use the same local image for the existing database preparation command or service. Only Rails declares the build.
2. Run `docker compose config --quiet` to validate the merged file. Make sure the host can fetch the public Git repository and download the base image and build dependencies. No repository checkout, GitHub credentials, or custom registry is needed on the host.
3. Back up the database and persistent data before upgrading. In the existing Compose project, run `docker compose up -d --build`. Confirm that the app and Sidekiq started, check the database preparation exit status if it is a service, and verify that all Chatwoot services use the same image ID.

Pin the official base image tag and the customization Git ref together. Use a new release tag for each tested change; never move an existing release tag or use `main` in production. For stronger pinning, use the full 40-character Git commit ID in place of the release tag. Use a distinct local image tag for each pair so previous images remain identifiable. To roll back, restore the prior Compose settings and image version; if database migrations ran, verify backward compatibility or restore the appropriate backup before starting the old version.

## Local demo

```bash
printf 'DEMO_SECRET_KEY_BASE=%s\n' "$(openssl rand -hex 64)" > .env  # first run only
docker compose -f compose.demo.yaml up -d --build
```

The demo initializes a separate database and binds only to localhost. It builds from the current directory by default. To test the production build path without a checkout, save just `compose.demo.yaml` in an empty directory, create the demo `.env` as above and run:

```bash
CHATWOOT_CUSTOM_CONTEXT='https://github.com/rjaskonis/chatwoot-custom-patches.git#custom-v1.0.0' \
  docker compose -f compose.demo.yaml up -d --build
```

Set `DEMO_PORT` if port `18099` is in use. Do not use demo credentials or settings in production.

Open [http://localhost:18099](http://localhost:18099) to sign in or create a test account. Right-click a message bubble to open its context menu.

In an API inbox, choose **Encaminhar** on a regular text or media message, search for an existing contact in that inbox, and confirm. Chatwoot sends a new outgoing message through the inbox's normal delivery path and opens the recipient's conversation. The *Encaminhada* badge is visible only in the Chatwoot dashboard. Private notes cannot be forwarded. For a local test with no real delivery, use an API inbox without a webhook URL.

In **Settings → Inboxes → [API inbox]**, turn on **Waha Integration** and enter the **URL do Datasette** (the base URL without `/waha.json`). **Testar** queries Datasette using the current URL and WAHA webhook without saving or sending a message. **Update** saves the settings.

In the same API inbox settings, enter **Chave da API do WAHA** below the Datasette URL and click **Update**. The eye button shows or hides the key; only administrators of the account can read or update it. The key is encrypted in the Chatwoot database and scoped to the inbox and the WAHA server derived from its existing `/webhooks/chatwoot/<session>/<app-id>` webhook. Changing the server requires saving a key for the new address. No Super Admin configuration, WAHA environment variable, or Datasette token is required. Keep the existing Rails `SECRET_KEY_BASE` stable across deployments; a change requires re-entering the key.

In marked inboxes, **Encaminhar** asks WAHA to forward the original WhatsApp message and lets the normal integration synchronize the result. It does not create a second outgoing message in Chatwoot. Messages edited through Chatwoot cannot be forwarded in these inboxes: GOWS forwarded the pre-edit text in a live check, and the forward API does not accept replacement text. **Editar** first reads the original WhatsApp message through WAHA. It preserves the original bold author line when present and updates only the message body in Chatwoot after WAHA confirms. If WAHA cannot return the original text or it does not match the Chatwoot message, no edit is sent. GOWS may keep returning the pre-edit text for the original message ID; the patch records its digest after the first confirmed edit so subsequent edits can still verify it. The dashboard hides matching WAHA edit echoes for the pt-BR and en-US app templates without hiding edits made directly in WhatsApp. Outgoing WAHA echoes are not posted back to the inbox webhook, so a loopback webhook error does not overwrite WhatsApp delivery status. This does not change historical records or resend any messages. A missing mapping, unsupported multipart mapping or failed request is reported without resending a copy. In unmarked API inboxes the original Chatwoot forwarding flow is unchanged.

To test another official version, edit `x-chatwoot-base` in `compose.demo.yaml` and build the demo again. If a patch no longer matches the official image, the build fails before Compose starts the updated services. A successful build is not a substitute for testing the affected behavior against the new base version.

Stop the demo with `docker compose -f compose.demo.yaml down`.
