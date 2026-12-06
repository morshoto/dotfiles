# Antigravity CLI (`agy`) configuration

Antigravity CLI configuration separates tracked portable defaults from
machine-local runtime state:

| File | Owner and purpose |
| --- | --- |
| `config/agy/settings.json` | Tracked source for reviewed, portable CLI preferences (theme, editor, notifications, agent mode, tool permissions, rendering, and TUI noise preferences). |
| `~/.gemini/antigravity-cli/portable.settings.json` | Home Manager out-of-store link to `config/agy/settings.json`, usable directly with `agy --settings`. |
| `~/.gemini/antigravity-cli/settings.json` | Writable (`0600`) machine-local settings file. Home Manager merges `config/agy/settings.json` into it on `switch` while preserving runtime and host-local keys (`trustedWorkspaces`, `model`, `gcp`, `customModelsConfig`, `permissions`). |
| `~/.gemini/config/skills` | Home Manager out-of-store link to `ai/skills`, shared with Codex and Claude Code. |
| `~/.gemini/config/AGENTS.md` | Home Manager out-of-store link to `ai/AGENTS.md`, shared with Codex (`~/.codex/AGENTS.md`). |

Authentication credentials (macOS Keychain, `~/.gemini/oauth_creds.json`,
`~/.gemini/google_accounts.json`), conversations, caches, `trustedWorkspaces`,
and local MCP server configs (`~/.gemini/config/mcp_config.json`) stay local and
must never be committed to this repository.

## Binary and PATH

The `agy` binary is installed locally to `~/.local/bin/agy` via the official
self-updating installer so background updates and `agy update` continue to work
outside the read-only Nix store:

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

`$HOME/.local/bin` is configured declaratively by Home Manager
(`home.sessionPath` in `nix/home/shell.nix`), Zsh (`config/zsh/environment.zsh`), and
Fish (`config/fish/conf.d/local-bin.fish`). If you run `agy install` directly, pass
`--skip-path --skip-aliases` so it does not attempt to modify Home
Manager-managed shell files.

## Apply and edit

Apply Home Manager from the repository root to link the shared skills,
instructions, portable settings file, and sync portable preferences into
`~/.gemini/antigravity-cli/settings.json`:

```bash
nix run "path:$PWD#switch"
```

To run a single session explicitly with only the tracked portable profile
without touching saved settings:

```bash
agy --settings ~/.gemini/antigravity-cli/portable.settings.json
```

## Personalization mapping

`config/agy/settings.json` mirrors preferences from the rest of this dotfiles setup:

- `colorScheme: "tokyo night"` and `altScreenMode: "always"` match `config/ghostty/config` (`theme = tokyonight`).
- `editor: "code --wait"` matches `config/zsh/environment.zsh` and `nix/home/git.nix`.
- `agentMode: "accept-edits"` and `toolPermission: "always-proceed"` auto-approve workspace edits and tool calls without prompting (explicit `ask`/`deny` rules in local `permissions` still apply), matching the non-interactive Codex setup (`approval_policy = "never"`).
- `notifications: true`, `queuedMessages: "queue"`, `verbosity: "medium"`, and `pickerGrouping: "grouped"` match Codex turn notifications, queue mode, command visibility, and multi-repository usage.
- `showTips: false` and `showFeedbackSurvey: false` keep the TUI concise.

Because `agy` atomically rewrites `~/.gemini/antigravity-cli/settings.json` with
mode `0600` on startup and `/config` changes, Home Manager merges portable keys
via `scripts/sync-agy-settings.sh` instead of symlinking `settings.json`
directly. Machine-local `permissions` rules (explicit `allow`, `ask`, or `deny`
rules, where `ask`/`deny` still take precedence over `always-proceed`) can live
in `~/.gemini/antigravity-cli/settings.json` without being overwritten on
future switches.
