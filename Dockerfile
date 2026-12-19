ARG CHATWOOT_BASE=chatwoot/chatwoot:v4.21.0
FROM node:24.22.1-alpine AS node-tools
FROM ${CHATWOOT_BASE} AS patched
WORKDIR /app
COPY patches/*.patch /tmp/chatwoot-patches/
RUN set -e; \
    for patch in /tmp/chatwoot-patches/*.patch; do \
      echo "Applying ${patch##*/}"; \
      git apply "$patch"; \
    done; \
    rm -rf /tmp/chatwoot-patches

FROM patched AS frontend
COPY --from=node-tools /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
RUN ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && npm install --global "$(node -p 'require("./package.json").packageManager.split("+")[0]')" \
    && HUSKY=0 pnpm install --frozen-lockfile --prod=false
RUN pnpm test app/javascript/dashboard/modules/conversations/components/specs/MessageContextMenu.spec.js \
    app/javascript/dashboard/components-next/message/specs/MessageList.spec.js \
    app/javascript/dashboard/components-next/message/specs/EditWahaMessageDialog.spec.js \
    app/javascript/dashboard/components/widgets/conversation/specs/ConversationMessageSearchDialog.spec.js \
    app/javascript/dashboard/components/widgets/conversation/specs/MessagesViewSearch.spec.js \
    app/javascript/dashboard/components/widgets/conversation/specs/MoreActions.spec.js \
    && NODE_OPTIONS=--max-old-space-size=4096 SECRET_KEY_BASE=precompile_placeholder pnpm exec vite build

FROM patched
COPY --from=frontend /app/public/vite /app/public/vite
