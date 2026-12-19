# Chatwoot Custom Patches

This patch series targets the official `chatwoot/chatwoot:v4.21.0` image. The `custom-v1.0.0` tag retains the series for `v4.20.1`. The Dockerfile applies the patches in order, runs focused frontend tests, and rebuilds the browser assets. The resulting image is built on the deployment host; no custom image is published.

## Deploy with an existing Compose file

### One-time setup

Merge the settings from [the production example](examples/compose.production-custom.yaml) into the existing Compose file. Keep the existing environment, commands, dependencies, volumes, networks, and ports. Only Rails declares the build, with `pull_policy: build`. Sidekiq and any existing database preparation service reuse the same local image with `pull_policy: never`. No repository checkout, GitHub credentials, or custom registry is needed on the host.

In Dokploy, save the Raw Compose and leave **Pull latest images on deploy** disabled: the custom image is built on the host, not pulled from a registry.

### Subsequent updates

In Dokploy, click **Deploy** (or **Stop → Deploy** if you prefer to stop first). Compose fetches the current head of the `deploy` branch, rebuilds the local image, and reuses cached build layers when possible. No Compose edits are needed. Just restarting existing containers does not fetch updates.

The frontend build gives Vite a 4 GiB Node.js old-generation heap limit. The build host needs headroom beyond the heap for native memory, Docker, and any running services. If the kernel kills the build for lack of memory, raising the heap limit again will not help.

Check the deployment log for a successful build and confirm Rails and Sidekiq are running. Reload the dashboard and verify the expected feature. If the build fails, check the deploy log before retrying; a failed build does not install the new release.

From the command line, use `docker compose up -d --build` in the existing Compose project. Back up persistent data before upgrading and confirm Rails and Sidekiq start with the same image ID.

The `deploy` branch tracks the latest validated patch set. Maintainers fast-forward it after validating updates. For a base-image upgrade, update `CHATWOOT_BASE` in the production Compose only when the build context points at the matching patch series. For a fixed version, point the build context to an immutable release tag or the full commit ID. Before rolling back an update that ran migrations, verify database compatibility or restore a suitable backup.

## Local demo

```bash
printf 'DEMO_SECRET_KEY_BASE=%s\n' "$(openssl rand -hex 64)" > .env  # first run only
docker compose -f compose.demo.yaml up -d --build
```

The demo initializes a separate database and binds only to localhost. It builds from the current directory by default. To test the production build path without a checkout, save just `compose.demo.yaml` in an empty directory, create the demo `.env` as above and run:

```bash
CHATWOOT_CUSTOM_CONTEXT='https://github.com/rjaskonis/chatwoot-custom-patches.git#deploy' \
  docker compose -f compose.demo.yaml up -d --build
```

Set `DEMO_PORT` if port `18099` is in use. Do not use demo credentials or settings in production.

Open [http://localhost:18099](http://localhost:18099) to sign in or create a test account. To search the open conversation, click the magnifying glass to the left of **Resolver**. Enter at least three characters, wait a second, then select a result to jump to the original message. Right-click a message bubble to open its context menu.

In an API inbox, choose **Encaminhar** on a regular text or media message, search for an existing contact in that inbox, and confirm. Chatwoot sends a new outgoing message through the inbox's normal delivery path and opens the recipient's conversation. The *Encaminhada* badge is visible only in the Chatwoot dashboard. Private notes cannot be forwarded. For a local test with no real delivery, use an API inbox without a webhook URL.

In **Settings → Inboxes → [API inbox]**, turn on **Waha Integration** and enter the **URL do Datasette** (the base URL without `/waha.json`). **Testar** queries Datasette using the current URL and WAHA webhook without saving or sending a message. **Update** saves the settings.

In the same API inbox settings, enter **Chave da API do WAHA** below the Datasette URL and click **Update**. The eye button shows or hides the key; only administrators of the account can read or update it. The key is encrypted in the Chatwoot database and scoped to the inbox and the WAHA server derived from its existing `/webhooks/chatwoot/<session>/<app-id>` webhook. Changing the server requires saving a key for the new address. No Super Admin configuration, WAHA environment variable, or Datasette token is required. Keep the existing Rails `SECRET_KEY_BASE` stable across deployments; a change requires re-entering the key.

In marked inboxes, **Encaminhar** asks WAHA to forward the original WhatsApp message and lets the normal integration synchronize the result. It does not create a second outgoing message in Chatwoot. Messages edited through Chatwoot cannot be forwarded in these inboxes: GOWS forwarded the pre-edit text in a live check, and the forward API does not accept replacement text. **Editar** first reads the original WhatsApp message through WAHA. It preserves the original bold author line when present and updates only the message body in Chatwoot after WAHA confirms. If WAHA cannot return the original text or it does not match the Chatwoot message, no edit is sent. GOWS may keep returning the pre-edit text for the original message ID; the patch records its digest after the first confirmed edit so subsequent edits can still verify it. The dashboard hides matching WAHA edit echoes for the pt-BR and en-US app templates without hiding edits made directly in WhatsApp. Outgoing WAHA echoes are not posted back to the inbox webhook, so a loopback webhook error does not overwrite WhatsApp delivery status. This does not change historical records or resend any messages. A missing mapping, unsupported multipart mapping or failed request is reported without resending a copy. In unmarked API inboxes the original Chatwoot forwarding flow is unchanged.

When testing another official version, port the full patch series and update `x-chatwoot-base` in `compose.demo.yaml` before rebuilding. If a patch no longer matches the official image, the build names the failing patch and stops before Compose starts the updated services. A successful build is not a substitute for testing the affected behavior against the new base version.

Stop the demo with `docker compose -f compose.demo.yaml down`.

## Contributing

Read [AGENTS.md](AGENTS.md) for project rules and the [patch development skill](.agents/skills/chatwoot-custom-patches/SKILL.md) for the maintainer workflow.
