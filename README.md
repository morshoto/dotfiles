# dotfiles

Personal dotfiles and CLI tooling managed with Nix flakes on macOS Apple Silicon
(`aarch64-darwin`).

This repo now manages:

- CLI packages via Home Manager and a compatibility bundle
- Development-only build tooling via `nix develop`
- Git and shell settings (including declarative `$HOME/.local/bin` PATH)
- Codex / Claude / Antigravity (`agy`) skills, shared instructions, and portable settings

## Common commands

```bash
# Apply this repo to the current user
nix run "path:$PWD#switch"

# Bootstrap a fresh Apple Silicon Mac
./scripts/bootstrap

# Apply macOS system settings and Home Manager
nix run "path:$PWD#darwin-switch"

# Build the Home Manager config without switching
nix run "path:$PWD#build"

# Update flake inputs, then re-apply the config
nix run "path:$PWD#update"

# Run all flake checks locally
nix flake check --all-systems "path:$PWD"

# Format Nix files
nix run "path:$PWD#fmt"

# Enter the development shell
nix develop "path:$PWD"

# Show flake outputs
nix flake show "path:$PWD"

# Review installed VS Code extensions for the curated manifest
nix run "path:$PWD#export-vscode-extensions"

# Install manifest extensions on a Mac with VS Code
nix run "path:$PWD#install-vscode-extensions"

# Sync declarative Rex appearance settings to a connected macOS Rex client
nix run "path:$PWD#sync-rex-appearance"

# Alternative profile install (use instead of Home Manager)
nix profile install "path:$PWD#dotfiles-pkg"
```

## Codex model selection

After applying the Home Manager configuration, choose Astra for a session with:

```bash
codex -m gpt-6-astra
```

## Layout

```txt
.
├── .github/
├── .codex/
├── ai/
│   └── skills/
├── codex/
│   └── rules/
├── config/
│   ├── agy/
│   ├── fish/
│   ├── ghostty/
│   ├── rex/
│   ├── vscode/
│   └── zsh/
├── doc/
├── git/
├── nix/
├── scripts/
├── tests/
└── flake.nix
```

## Notes

- Home Manager and nix-darwin expose the single tracked host
  `apple-silicon` (`aarch64-darwin`).
- `homeConfigurations.default` follows the host selected in `nix/local.nix`,
  which defaults to `apple-silicon`.
- Machine-specific values live in the tracked host definition at
  `nix/hosts/<name>.nix`, with local overrides in ignored `nix/local.nix`.
- Flake commands use `path:$PWD` from the repo root so Nix evaluates the live
  working tree instead of the Git snapshot.
- Shared skills live in `ai/skills` and are linked to `~/.codex/skills`,
  `~/.claude/skills`, and `~/.gemini/config/skills` using out-of-store symlinks,
  so edits here apply directly after `nix run "path:$PWD#switch"`.
- Shared global instructions live in `ai/AGENTS.md` and are linked to
  `~/.codex/AGENTS.md` and `~/.gemini/config/AGENTS.md` (`codex/AGENTS.md`
  points to `../ai/AGENTS.md`).
- Codex-specific settings and rules remain under `codex/`; private
  authentication and session data stay outside the repository.
- Portable Codex defaults live in `codex/portable.config.toml`; see
  [Codex configuration](codex/README.md) for applying and editing them.
- Portable Antigravity CLI (`agy`) preferences live in `config/agy/settings.json` and
  are merged into `~/.gemini/antigravity-cli/settings.json` on `switch`; see
  [Antigravity CLI configuration](config/agy/README.md) for details.
- Rex server-side Lua bindings live in `config/rex/init.lua` and declarative macOS
  client appearance lives in `config/rex/appearance.json` and
  `config/rex/themes/TokyoNight-Ghostty`; see [Rex configuration](config/rex/README.md) for
  details and the Remote Control requirement.
- `dotfiles-pkg` remains available for `nix profile` compatibility, but
  `home.packages` is the primary source of truth.
- VS Code extension IDs are curated in `config/vscode/extensions.txt`; export lists
  candidates, and only explicit `--add` selections change the manifest.

## Docs

- [Nix flake commands](doc/nix-flake-commands.md)
- [Install and switching](doc/nix-install.md)
- [Update flow](doc/update.md)
- [Repo notes](doc/notes.md)
- [Configuration inventory and scope](doc/settings-inventory.md)
