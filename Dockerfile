FROM debian:trixie-slim
ARG CLAUDE_CODE_VERSION=2.1.336
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git jq && rm -rf /var/lib/apt/lists/* \
 && curl -fsSL https://claude.ai/install.sh | bash -s "$CLAUDE_CODE_VERSION" && cp -L /root/.local/bin/claude /usr/local/bin/claude \
 && useradd -m job

ARG MARKETPLACE_URL
ARG MARKETPLACE_REF

# Managed settings: this repository as a git marketplace, pinned to a commit, and its plugin enabled.
RUN mkdir -p /etc/claude-code && jq -n --arg url "$MARKETPLACE_URL" --arg ref "$MARKETPLACE_REF" \
  '{extraKnownMarketplaces: {probe: {source: {source: "git", url: $url, ref: $ref}}}, enabledPlugins: {"probe@probe": true}}' \
  > /etc/claude-code/managed-settings.json

# A seed, built as https://code.claude.com/docs/en/plugins/org.md#seed-containers-and-ci describes.
RUN export CLAUDE_CODE_PLUGIN_CACHE_DIR=/opt/claude-seed \
 && claude plugin marketplace add "$MARKETPLACE_URL#$MARKETPLACE_REF" \
 && claude plugin install probe@probe \
 && chmod -R a+rX /opt/claude-seed

USER job
WORKDIR /home/job
