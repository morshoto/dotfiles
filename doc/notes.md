# Repo Notes

- The repo target is `aarch64-darwin`.
- The primary Home Manager configuration target is `homeConfigurations.apple-silicon`.
- `homeConfigurations.default` remains as a compatibility alias.
- This repo reads machine-specific values from `nix/hosts/apple-silicon.nix`.
- Home Manager and nix-darwin currently expose only the `apple-silicon` host.
- `dotfilesDir` in the host definition is the source of truth for out-of-store
  symlinks to `ai/skills`, `ai/AGENTS.md`, `config/agy/settings.json`, `config/fish`, and
  `config/zsh`; shared skills are linked to Codex, Claude Code, and Antigravity
  (`~/.gemini/config/skills`), and shared instructions are linked to Codex and
  Antigravity (`~/.gemini/config/AGENTS.md`).
- `$HOME/.local/bin` is added declaratively via Home Manager `home.sessionPath`,
  `config/zsh/environment.zsh`, and `config/fish/conf.d/local-bin.fish` for locally installed
  tools such as `agy`.
- `home.packages` is the canonical CLI package list. The `dotfiles-pkg` flake
  package is retained as a compatibility bundle for `nix profile` workflows.
- `nix-darwin` manages macOS system configuration alongside Home Manager and
  exposes `darwinConfigurations.apple-silicon` with the `darwin-switch` app for
  applying changes.
