# Claude Code: hook-registered plugin tools miss the first headless request

[![repro](https://github.com/moritzstoetter/claude-code-seed-first-turn-repro/actions/workflows/repro.yml/badge.svg)](https://github.com/moritzstoetter/claude-code-seed-first-turn-repro/actions/workflows/repro.yml)

The reproduction for [anthropics/claude-code#118150](https://github.com/anthropics/claude-code/issues/118150).

In a headless run (`claude -p`), a plugin whose hooks module registers a tool with `$.tool.register` in `session.start` has that tool in the first `/v1/messages` request only if the plugin was installed before the session.
From a [seed dir](https://code.claude.com/docs/en/plugins/org.md#seed-containers-and-ci), or with `CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1`, the plugin is loaded after startup, and the first request goes out without its tool.

This repository is both the git marketplace and the reproduction:

- `.claude-plugin/marketplace.json` and `plugins/probe/`: the marketplace `probe` with the plugin `probe`, whose hooks module registers `mcp__probe__ping` after one second, standing in for a module that registers many tools.
- `Dockerfile`: Claude Code 2.1.336, managed settings that add this repository as a git marketplace pinned to a commit and enable `probe@probe`, and a seed built as the docs describe.
- `capture.py`: a stand-in for the API that records the tools of each request; no API key is needed.
- `repro.sh`: one headless session per case, each in a fresh container; it exits 1 while any case lacks the tool.
- `.github/workflows/repro.yml`: runs `repro.sh` on every push and weekly, with Claude Code 2.1.336 and the latest release; it is red while the bug is there.

## Run

Needs Docker, git and jq.

```sh
git clone https://github.com/moritzstoetter/claude-code-seed-first-turn-repro.git
cd claude-code-seed-first-turn-repro
./repro.sh
```

## Result with Claude Code 2.1.336

```
case                                                         first request has mcp__probe__ping
installed before the session (expected: true)                true
seed dir (expected: true)                                    false
seed dir + CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1 (expected: true) false
CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1 (expected: true)           false
```

`CLAUDE_CODE_VERSION=<version> ./repro.sh` tries another version, `latest` among them.
