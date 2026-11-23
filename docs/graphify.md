# Graphify in the vibe sandbox

[Graphify](https://github.com/Graphify-Labs/graphify) turns a project (code, docs, SQL schemas, configs, PDFs, images) into a **queryable knowledge graph**. Code edges are built locally with tree-sitter (no LLM, nothing leaves the machine). The graph lives under `graphify-out/` inside the mounted project (`HOST_PROJECT_DIR` → `/workspace`).

The CLI is preinstalled in the image (`graphify` / `graphify-mcp` via uv). It is always on `PATH` for every project you point `HOST_PROJECT_DIR` at.

Official package name on PyPI is **`graphifyy`** (double-y); the command remains `graphify`.

---

## One-time: rebuild the image

After pulling these changes:

```bash
cd /path/to/vibe-sandbox
./start.sh
# or: docker compose up -d --build
```

Verify inside the container:

```bash
docker compose exec vibe zsh -c 'graphify --version && which graphify'
```

---

## Wire Graphify into OpenCode (per project)

OpenCode is the primary agent in this sandbox. **Do not run bare `graphify install`** — that targets Claude Code. Use the OpenCode-specific installer **from inside the container**, in the project root (`/workspace`):

```bash
docker compose exec vibe zsh
cd /workspace   # already the default

# Recommended: project-scoped (commit the files with the repo)
graphify opencode install --project
```

What this writes into the **project** (under `HOST_PROJECT_DIR`):

| Path | Purpose |
|------|---------|
| `AGENTS.md` (graphify section) | Always-on rules: prefer the graph, run `graphify update` after code changes |
| `.opencode/plugins/graphify.js` | One-shot reminder before the first bash tool call when `graphify-out/graph.json` exists |
| `.opencode/skills/graphify/SKILL.md` | Skill so `/graphify` works in OpenCode |

Commit those files so the whole team gets the same wiring. Teammates still need the CLI (already in this image) and a built graph.

**Global skill only** (every project, lives under the mounted OpenCode config):

```bash
graphify install --platform opencode
# skill → ~/.config/opencode/skills/graphify/SKILL.md (persisted via .vibe-home/opencode/config)
```

Prefer `--project` for real repos so rules and the plugin travel with the code.

---

## Recommended workflow (graph always current)

**Note**: `graphify` requires OpenAI endpoint. If you use one unsupported by the tool, follow [ai-endpoint-howto.md](./ai-endpoint-howto.md)

### 1. Build the graph once

Inside the container (or via OpenCode):

```bash
# Terminal
graphify .                    # or: graphify extract . --code-only   (AST only, no LLM)
# Optional richer outputs
graphify . --wiki             # agent-crawlable wiki under graphify-out/wiki/
# or later, if the graph already exists:
graphify export wiki
graphify export html
```

Or in an OpenCode session:

```
/graphify .
```

Artifacts (all under the project, so they persist with `HOST_PROJECT_DIR`):

```
graphify-out/
├── graph.json       # the graph agents query
├── graph.html       # interactive view
├── GRAPH_REPORT.md  # god nodes, surprising edges, suggested questions
├── cache/           # SHA256 cache → incremental updates
└── wiki/            # only with --wiki
```

### 2. Prefer the graph in every OpenCode session

With the project install in place:

- `AGENTS.md` tells the agent to answer structural questions with `graphify query` / `path` / `explain` instead of grepping.
- The plugin reminds the agent once per session (before the first bash call) if `graphify-out/graph.json` exists.

Typical queries the agent (or you) should run:

```bash
graphify query "what connects auth to the database?"
graphify path "UserService" "DatabasePool"
graphify explain "RateLimiter"
```

### 3. Update the graph after code changes

| Trigger | Command | Notes |
|---------|---------|--------|
| After you or the agent edit code | `graphify update .` | Re-extracts **only changed files** (AST, no API cost for code) |
| After `git pull` / branch switch | `graphify update .` | Same; or install hooks below |
| Continuous while editing | `graphify . --watch` | Background; code saves update instantly; docs notify for `--update` |
| After every commit | `graphify hook install` | Post-commit + post-checkout hooks |

**AGENTS.md rules** (installed by `graphify opencode install --project`) already instruct OpenCode to run `graphify update .` after modifying code. Enforce that habit in prompts if needed:

> After any non-trivial code edit, run `graphify update .` before the next structural question.

### 4. Git hooks (optional but recommended)

```bash
graphify hook install
```

Rebuilds the graph on commit and checkout. Safe alongside other hooks. After a plain `git pull` that does not checkout a new commit tip in a way the hook sees, still run `graphify update .` once.

---

## Optional: local MCP server

The image includes the `[mcp]` extra (`graphify-mcp`). To expose the **project** graph to OpenCode (or other MCP clients):

```bash
# Absolute path matters for some clients
graphify-mcp /workspace/graphify-out/graph.json
```

Example OpenCode MCP entry (add to `.vibe-home/opencode/config/opencode.jsonc` or project config) — **stdio** style; adjust if your OpenCode version prefers a different shape:

```jsonc
"graphify-local": {
  "type": "local",
  "command": ["graphify-mcp", "/workspace/graphify-out/graph.json"],
  "protocol": "legacy",
  "disabled": false
}
```

Hosted Graphify Cloud MCP (`https://api.graphify.com/mcp`) is also supported if you prefer always-on multi-repo graphs; see [Graphify + OpenCode](https://graphify.com/integrations/opencode).

---

## Switching projects

Point `HOST_PROJECT_DIR` at another tree, recreate/restart the container, then:

1. `graphify opencode install --project` (if not already committed in that repo)
2. `graphify .` (or `/graphify .`) if `graphify-out/graph.json` is missing
3. Use `graphify update .` / hooks as above

The CLI itself never needs reinstalling — it lives in the image.

---

## Quick reference

```bash
# Build / refresh
graphify .                          # full map
graphify update .                   # incremental (changed files only)
graphify . --watch                  # auto-sync on file change
graphify hook install               # post-commit / post-checkout

# Query (after graph exists)
graphify query "…"
graphify path "A" "B"
graphify explain "Concept"

# OpenCode wiring (from /workspace)
graphify opencode install --project
graphify opencode uninstall         # reverse
```

More detail: [docs.graphify.com](https://docs.graphify.com) · [OpenCode integration](https://graphify.com/integrations/opencode) · [CLI reference](https://docs.graphify.com/reference/overview)
