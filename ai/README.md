# Shared AI configuration

`ai/skills/` is the canonical source for skills shared by Codex, Claude Code,
and Antigravity (`agy`). Home Manager links that directory to
`~/.codex/skills`, `~/.claude/skills`, and `~/.gemini/config/skills`.

`ai/AGENTS.md` is the canonical source for shared global instructions. Home
Manager links it to `~/.codex/AGENTS.md` and `~/.gemini/config/AGENTS.md`, and
`codex/AGENTS.md` points to the same file for repository compatibility.

Tool-specific configuration stays in its own directory. Codex-specific defaults
and rules live under `codex/`; Antigravity CLI (`agy`) portable settings live
under `config/agy/`; Claude-only configuration can be added under `claude/` without
changing the shared sources.

Authentication, session state, and other private configuration remain local
and are not stored in this repository.
