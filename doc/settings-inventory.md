# Configuration inventory and scope

Reviewed on 2026-10-04. This inventory uses tracked repository sources and
configuration-path presence in the current home directory. Authentication
contents, editor service-state contents, and bulk application preference
contents were not copied or read.

## Currently managed

| Area | Repository source | Apply method |
| --- | --- | --- |
| CLI packages | `nix/packages.nix`, `nix/home/packages.nix` | Home Manager with `nix run "path:$PWD#switch"` |
| Git preferences | `nix/home/git.nix` | Home Manager with `nix run "path:$PWD#switch"` |
| Zsh and Fish | `nix/home/shell.nix`, `config/zsh/`, `config/fish/` | Home Manager with `nix run "path:$PWD#switch"` |
| Powerlevel10k prompt config | `config/zsh/p10k.zsh` | Home Manager links it to `~/.p10k.zsh`; run `nix run "path:$PWD#switch"` |
| Ghostty | `config/ghostty/config` | Home Manager with `nix run "path:$PWD#switch"` |
| Rex | `config/rex/init.lua`, `config/rex/appearance.json`, `config/rex/themes/TokyoNight-Ghostty`, `scripts/sync-rex-appearance.sh` | Home Manager links `~/.config/rex/{init.lua,appearance.json,themes/TokyoNight-Ghostty}`, installs `jetbrains-mono`, and opportunistically syncs client appearance via official `rex do` actions on `nix run "path:$PWD#switch"`; run `nix run "path:$PWD#sync-rex-appearance"` explicitly when Rex.app has Remote Control enabled |
| Codex, Claude, and Antigravity (`agy`) instructions, skills, and portable settings | `ai/`, `codex/`, `config/agy/`, `nix/home/ai.nix`, `nix/home/agy.nix`, `scripts/sync-agy-settings.sh` | Home Manager with `nix run "path:$PWD#switch"` |
| macOS defaults | `nix/darwin/default.nix` | nix-darwin with `nix run "path:$PWD#darwin-switch"` |
| Curated VS Code extensions | `config/vscode/extensions.txt` | Review with `nix run "path:$PWD#export-vscode-extensions"`; add chosen installed IDs with `-- --add publisher.extension`; install missing IDs with `nix run "path:$PWD#install-vscode-extensions"` |

The macOS defaults currently declare `AppleShowAllExtensions` and Dock
auto-hide. The Home Manager switch app backs up conflicting files with the
`hm-backup` extension.

## Intentionally local

- GitHub CLI authentication at `~/.config/gh/hosts.yml` stays local. It contains
  credentials and must never be added to the repository. The adjacent
  `~/.config/gh/config.yml` remains local until its portable preferences can be
  separated from account-specific configuration.
- VS Code user files are present because `code --wait` is the configured
  editor. `settings.json` and `keybindings.json` remain local pending a focused
  portability review. `mcp.json` and `chatLanguageModels.json` are private
  service and model state and stay outside the repository.
- The extension manifest starts empty. The export command shows candidates
  without saving them; add only IDs intended for every Mac. Extension versions
  are not pinned. Neither bootstrap nor Home Manager installs extensions.
- The Powerlevel10k theme checkout at `~/powerlevel10k` remains a locally
  installed dependency. This change manages the prompt preferences; it does not
  vendor or pin the theme code.
- The Antigravity CLI binary at `~/.local/bin/agy` remains locally installed
  via the official self-updating installer so background updates and `agy update`
  work outside the Nix store. Home Manager configures `$HOME/.local/bin` on
  `PATH` declaratively, links shared skills and `AGENTS.md`, and merges portable
  preferences from `config/agy/settings.json` while keeping authentication,
  conversations, caches, `trustedWorkspaces`, `gcp`, and local `mcp_config.json`
  outside the repository.
- Other files under `~/Library/Preferences` are app and machine state. They
  remain local unless individual preferences are explicitly selected and
  expressed declaratively.

## Candidate decisions

| Candidate | Decision | Reason | Source of truth and apply method |
| --- | --- | --- | --- |
| Powerlevel10k | Include | Its config is actively sourced by Zsh and contains portable prompt preferences. | `config/zsh/p10k.zsh`, linked to `~/.p10k.zsh` by Home Manager; apply with `nix run "path:$PWD#switch"`. |
| Antigravity CLI (`agy`) | Include | Portable CLI preferences, shared skills, shared instructions, and `$HOME/.local/bin` PATH can be managed cleanly without tracking auth or runtime state. | `config/agy/settings.json`, `ai/skills/`, `ai/AGENTS.md`, `nix/home/ai.nix`, `nix/home/shell.nix`; apply with `nix run "path:$PWD#switch"`. |
| GitHub CLI (`gh`) | Defer | Its config is separate from authentication, but its preferences have not been curated for portability. | Existing `~/.config/gh/config.yml` remains the local source; manage selected preferences in a later change. |
| VS Code settings and keybindings | Defer | Review portable editor preferences separately from MCP and model state. | Existing VS Code User files remain the local source and are edited in VS Code; no repository apply method is selected. |
| Additional macOS defaults | Defer | Avoid bulk-exporting per-app and machine state; add only named preferences. | Add future selections to `nix/darwin/default.nix` and apply with `nix run "path:$PWD#darwin-switch"`. |

The next addition is limited to the Powerlevel10k prompt configuration. Keep
authentication, generated state, and machine-specific paths out of the repo;
record an explicit decision here before adding another settings area.

## Applying the config directory move

Before switching, move any ignored `zsh/local.zsh` overrides to
`config/zsh/local.zsh`. If both files exist, reconcile them first. Apply from
the checkout configured for the host with `nix run "path:$PWD#switch"`.

Home Manager generations created before the move still point to the old
checkout paths. To roll back, restore the pre-migration checkout at the
configured path, move any local Zsh overrides back, and activate the older
generation.
