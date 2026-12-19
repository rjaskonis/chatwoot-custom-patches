---
name: chatwoot-custom-patches
description: Develop, test, package, and release the incremental patches in this repository. Use for Chatwoot feature and bug-fix work, isolated demo validation, and troubleshooting or promoting the Dokploy build channel.
---

# Develop and release Chatwoot patches

Follow the repository [agent guidelines](../../../AGENTS.md). The [README](../../../README.md) is the operator guide; use this skill for maintainer tasks. This workflow uses two worktrees: one for packaging and one for the upstream Chatwoot source.

## 1. Create a baseline that includes the released patches

1. Start from the intended packaging revision in a task worktree. For a new release, make sure it includes the current `deploy` history.
2. Check the official base tag in the Compose files. In a clean upstream worktree at the matching tag, read the upstream project guidelines.
3. Apply the patch series before editing. On a disposable task branch, stage the applied series and commit it as a local baseline. Never publish that baseline to upstream Chatwoot.

```bash
# Run in the clean upstream worktree. PACKAGE_ROOT is the packaging worktree.
for patch in "$PACKAGE_ROOT"/patches/*.patch; do
  git apply --index "$patch" || exit 1
done
git commit -m 'chore: establish local custom patch baseline'
```

If a patch fails to apply, check the base tag and the patch order first. Do not bypass the failing patch or remove tests to get a build through.

## 2. Make the change and package the delta

1. Edit the upstream source and add focused tests. For a bug, reproduce the failure in a test where feasible and show that it passes with the fix. Review unchanged consumers that the change reaches.
2. Stage only the task's source and test files; inspect the staged delta against the local baseline. Generate a new zero-padded patch whose number sorts after the existing series.

```bash
# Run in the upstream worktree after staging the task files.
git diff --cached --check
git diff --cached --binary > "$PACKAGE_ROOT/patches/$PATCH_FILENAME"
```

3. If the new regression spec needs to run as part of the package build, add it to the focused test command in `Dockerfile`. A clean build should apply the entire series, run the tests, and compile the browser assets. Use the matching official image tag for `CHATWOOT_BASE`.

## 3. Validate what will actually run

- Run the relevant lint and tests in the upstream worktree, following its runtime and tooling instructions. Use a local database or mocks for integrations. When Ruby test tools are absent from the production image, report that gap separately from any Rails or HTTP smoke check.
- Build the package from a clean context. Use a distinct Compose project, localhost port, image name, volumes, and disposable credentials for an isolated test stack. After startup, check application HTTP, the database preparation exit status if present, and that Rails and Sidekiq run the same image ID. Remove only the disposable stack and its test volumes when finished.
- Exercise the changed workflow on that image. For search, try `pt_BR`, wait for results, verify the term and date render without closing the dialog, and jump to a message outside the currently loaded timeline. Check access scoping with a separate conversation or an agent without access. For WAHA, use mocked requests and verify that refused actions stop before any send. Do not claim that an accepted mock or HTTP response proves delivery to WhatsApp.

### If a feature is missing from the screen

1. Confirm which environment the browser is loading. If it uses a tunnel, verify the destination from local tunnel metadata rather than assuming it is production or the demo.
2. Check the running Rails container's image ID against the built image. Check the build context ref and, when useful, the compiled assets inside the running container. A commit, a tag, and a running container can all point at different versions.
3. If an authorized local demo still uses the old image, recreate its Rails and Sidekiq containers on the validated image without touching the database or its volumes. Reload the browser after the new image is serving. If the deployment is remote, report the discrepancy and follow the existing authorization boundary.

## 4. Publish and promote separately

- Commit only portable package files. Check the staged diff for real Compose files, secrets, fixtures, local paths, or customer data before pushing. Publishing a commit to `main` does not promote it to the deployment channel.
- When the release is approved, fast-forward `deploy` to the validated revision and verify its remote head. Never force-push the channel or move an existing release tag. For changes to the packaging or build flow, verify a Compose build from the public Git context without using a source checkout as the build context.
- State which revision was validated and promoted, what checks ran, and whether anything remains unverified. Do not access or deploy to the operator's server without separate authorization. The operator deploys from the same Raw Compose file; they do not need to know the revision to update.
