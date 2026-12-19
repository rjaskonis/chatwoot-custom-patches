# Chatwoot Custom Patches: Agent Guidelines

This repository packages an ordered patch series on top of the official Chatwoot image. It is not a fork of the application. For the workflow, use the [patch development skill](.agents/skills/chatwoot-custom-patches/SKILL.md). For operator instructions, see [README.md](README.md).

## Develop and validate patches

- Use a separate worktree and branch for each task. Match the upstream source to the official image tag declared in Compose. Read the upstream `AGENTS.md` and any relevant subtree instructions before editing application code.
- Apply the existing patches in filename order to a clean upstream worktree. Edit and test the application source there, then generate the next numbered patch against the already-patched baseline. For fixes on the same base, append a new patch rather than rewriting published patches. When upgrading the base, port the full ordered series in the upgrade branch and leave the old release tag intact. Keep externally visible labels approved for this project, with repository documentation and code in English.
- Keep changes scoped. Reuse Chatwoot's components, permissions, APIs, and helpers. Check affected OSS and Enterprise paths and relevant dashboard, API, job, or integration behavior. Avoid migrations and new dependencies unless the feature requires them.
- Add a regression test for the actual failure or new behavior and run focused checks. Validate the full patch stack and Docker build on the official base, including the frontend tests and asset compilation. Where applicable, verify the packaged image against an isolated local Compose stack. Record anything that could not be tested; a successful build does not validate real WhatsApp delivery or replace missing Ruby specs.

## Deploy without per-release Compose edits

- `main` is for development; `deploy` is the operator-facing channel. Fast-forward `deploy` only to a validated revision intended for release. Do not move an existing release tag. Treat a Chatwoot base-image upgrade as a coordinated change with its own validation and rollout plan.
- The production example uses a fixed Git branch URL and a stable local image name. Rails builds the image on Deploy; Sidekiq and any existing database preparation service reuse it. Do not introduce a manual clone, separate deployment script, custom registry, or per-release YAML hash edits for the operator.
- Keep the deployment host's environment, `SECRET_KEY_BASE`, database, Redis, storage, networks, fixed IPs, and proxy settings intact. Do not commit the real production Compose, customer data, or credentials. Publish only generic examples. A request to implement, commit, or push code does not authorize access to production or a deployment.
- When the feature is missing from the UI, confirm the running image and its assets before changing code. A patch in Git or a successful build elsewhere does not update an existing container.

## Preserve existing behavior

### WAHA

- Use native WAHA forwarding to preserve the WhatsApp forwarding label. Use the read-only Datasette mapping to verify the original message, inbox, app, and session. Stop on missing or ambiguous mappings. Do not silently copy, resend, or fall back to another inbox's credentials. Keep the ordinary forwarding flow for inboxes without WAHA enabled.
- Store WAHA credentials per API inbox, encrypted and masked, visible only to authorized administrators, and never sent to Datasette or written to logs. Derive the WAHA destination from the inbox webhook. Do not add a separate base URL, session field, global secret, or environment-variable fallback. **Testar** must not save anything or send a message.
- Preserve the verified original author header and sender when editing. Do not invent a header or substitute the editor's name. Keep only one visible message bubble for an edit initiated in Chatwoot, without hiding unrelated WhatsApp edits. Update the local message after WAHA accepts the edit, but do not infer delivery from HTTP success. Keep edited-message forwarding blocked unless the updated body and native forwarding label are both verified at the destination.
- Do not send real messages, invoke live WAHA edit or forward actions, or run tests against an external service without specific authorization covering the target and action. Use local mocks by default.

### Conversation search

- Search only the open conversation, in both directions, subject to its access policy. Exclude private notes, activities, deleted messages, and hidden WAHA edit echoes. Do not mix in earlier conversations with the same contact.
- Keep the icon to the left of the conversation action, the three-character threshold, the one-second debounce, and literal highlighting. Ignore superseded responses. Clicking a result must find and highlight the original bubble, even when old history is not loaded. Test with the dashboard locale `pt_BR` and use the existing timestamp helper for display dates.
