#!/bin/sh
# Runs one headless session per case, each in a fresh container, against capture.py in place of the API,
# and reports whether the first /v1/messages request carries the tool the plugin's hooks module registers.
# Exits 1 if any case lacks it. CLAUDE_CODE_VERSION picks the Claude Code version (default: 2.1.336).
set -eu
cd "$(dirname "$0")"

url=https://github.com/moritzstoetter/claude-code-seed-first-turn-repro.git
ref=$(git rev-parse HEAD)
docker build -q -t seed-repro --build-arg "CLAUDE_CODE_VERSION=${CLAUDE_CODE_VERSION:-2.1.336}" \
    --build-arg "MARKETPLACE_URL=$url" --build-arg "MARKETPLACE_REF=$ref" . > /dev/null
echo "Claude Code $(docker run --rm seed-repro claude --version)"
failed=0

check() {
    rm -f requests.jsonl
    docker rm -f capture > /dev/null 2>&1 || true
    docker run -d --name capture --network host -v "$PWD:/s" python:3-alpine python /s/capture.py 18080 /s/requests.jsonl > /dev/null
    sleep 2
    docker run --rm --network host -e ANTHROPIC_BASE_URL=http://127.0.0.1:18080 -e ANTHROPIC_API_KEY=sk-ant-dummy \
        seed-repro sh -c "$2; claude -p hi --max-turns 1 --output-format stream-json --verbose < /dev/null > /dev/null || true"
    docker rm -f capture > /dev/null
    has_tool=$(head -1 requests.jsonl | jq 'index("mcp__probe__ping") != null')
    printf '%-60s %s\n' "$1" "$has_tool"
    if [ "$has_tool" != true ]; then
        failed=1
    fi
}

printf '%-60s %s\n' "case" "first request has mcp__probe__ping"
check "installed before the session (expected: true)" \
    "claude plugin marketplace add '$url#$ref' > /dev/null && claude plugin install probe@probe > /dev/null"
check "seed dir (expected: true)" \
    "export CLAUDE_CODE_PLUGIN_SEED_DIR=/opt/claude-seed"
check "seed dir + CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1 (expected: true)" \
    "export CLAUDE_CODE_PLUGIN_SEED_DIR=/opt/claude-seed CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1"
check "CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1 (expected: true)" \
    "export CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1"
rm -f requests.jsonl
exit "$failed"
