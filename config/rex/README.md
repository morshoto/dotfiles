# Rex configuration

Rex separates server-side Lua configuration (`init.lua`) from client-side macOS
appearance preferences. This repository manages both declaratively without
inventing unsupported Lua keys or editing undocumented macOS preference files.

| File | Owner and purpose |
| --- | --- |
| `config/rex/init.lua` | Server-side Lua configuration (keybindings, e.g., JIS Option+¥ -> `\`). Linked to `~/.config/rex/init.lua` by Home Manager. |
| `config/rex/appearance.json` | Declarative client appearance settings expressed as official `client.setting.*` actions and theme metadata. Linked to `~/.config/rex/appearance.json`. |
| `config/rex/themes/TokyoNight-Ghostty` | Ghostty-format Tokyo Night color theme with Ghostty's `#ff88ff` cursor color override. Linked to `~/.config/rex/themes/TokyoNight-Ghostty`. |
| `ai/skills/rex/SKILL.md` | Rex agent skill stub shared across Codex, Claude Code, and Antigravity. |
| `scripts/sync-rex-appearance.sh` | Idempotent synchronization script that verifies installed Rex actions and applies `config/rex/appearance.json` via `rex do`. |

## Ghostty appearance parity

`config/rex/appearance.json` and `config/rex/themes/TokyoNight-Ghostty` mirror `config/ghostty/config`
and apply the requested Rex interface layout:

| Source / Preference | Rex action | Value |
| --- | --- | --- |
| Ghostty `theme = tokyonight` + `cursor-color = FF88FF` | `client.theme.import` + `client.setting.themes.dark.palette` | `TokyoNight-Ghostty` (`config/rex/themes/TokyoNight-Ghostty`) |
| Always dark Tokyo Night | `client.setting.interface.appearance.scheme` | `"dark"` |
| Classic interface style | `client.setting.interface.appearance.style` | `"classic"` |
| Tint interface chrome with theme | `client.setting.interface.appearance.tint` | `true` |
| Compact panes | `client.setting.interface.panes.density` | `"compact"` |
| Hidden pane headers | `client.setting.interface.panes.headers` | `"hidden"` |
| Disable active pane borders | `client.setting.interface.active_panes.active_border` | `false` |
| Ghostty `window-padding-x = 20` | `client.setting.interface.pane_padding.horizontal` | `20` |
| Ghostty `window-padding-y = 5` | `client.setting.interface.pane_padding.vertical` | `5` |
| Ghostty default font (`JetBrains Mono`, installed via `nix/packages.nix`) | `client.setting.terminal.typography.font` | `"JetBrains Mono"` |
| Ghostty default `font-size = 13` | `client.setting.terminal.typography.size` | `13` |
| Ghostty default `cursor-style = block` | `client.setting.terminal.cursor.style` | `"block"` |
| Ghostty `cursor-style-blink = true` | `client.setting.terminal.cursor.blink` | `"normal"` |

Notes on Ghostty options without a 1:1 `client.setting.*` counterpart:

- `window-padding-balance = true` and granular OpenType feature tags such as
  `font-feature = -dlig` are not exposed as individual `client.setting.*` actions
  (Rex exposes a single boolean `ligatures` toggle for `calt`/`liga`, which
  Ghostty leaves enabled).
- Ghostty window dimensions (`window-width`, `window-height`), custom icon
  colors, and quick-terminal animation duration are Ghostty-specific.
- Unrelated Rex user preferences (notifications, remote hosts, startup command,
  etc.) and `config/rex/init.lua` keybindings are left untouched.

## Applying appearance settings

1. Enable **Remote Control** in Rex.app (`Settings > General > Client Info > Remote Control`).
2. Apply the Home Manager configuration (links `init.lua`, `appearance.json`,
   the theme file, installs `JetBrains Mono`, and runs the appearance sync when
   Rex.app is connected with Remote Control enabled):

   ```bash
   nix run "path:$PWD#switch"
   ```

3. To sync Rex appearance directly (or after opening Rex.app / enabling Remote
   Control):

   ```bash
   nix run "path:$PWD#sync-rex-appearance"
   ```

Useful flags for explicit runs:

```bash
# Verify the connected Rex client supports every configured action and value
nix run "path:$PWD#sync-rex-appearance" -- --verify-only

# Preview planned changes without calling `rex do` or updating sync state
nix run "path:$PWD#sync-rex-appearance" -- --dry-run

# Target a specific connected Rex client by label or ID
nix run "path:$PWD#sync-rex-appearance" -- --client "Mac mini"

# Re-import the theme file (for example after removing it in Rex Settings > Themes)
nix run "path:$PWD#sync-rex-appearance" -- --force-import-theme
```

## Idempotency, action verification, and CI safety

- **Action verification**: Before calling `rex do`, the script runs
  `rex --autostart=false -C <client> actions --json` and checks that every
  configured action and argument schema/enum value is supported by the connected
  Rex version. If any action is missing or incompatible, it aborts before making
  changes.
- **No duplicate theme imports**: Imported theme hashes are recorded per client
  label in `${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/rex-appearance-state.json`
  (mode `0600`). Subsequent runs reuse the already imported theme without
  calling `client.theme.import` again, and automatically recover if the theme
  was manually deleted in Rex UI.
- **Headless CI and build safety**: Home Manager builds do not execute
  activation scripts, and `home.activation.syncRexAppearance` runs with
  `--optional` and `--autostart=false`, skipping cleanly if `rex` is not
  installed, the server/app is not running, or Remote Control is disabled.

## Official references

- [Mac Actions](https://www.superlogical.com/rex/docs/reference/mac-actions)
- [Mac Settings](https://www.superlogical.com/rex/docs/reference/mac-settings)
- [Configuration File](https://www.superlogical.com/rex/docs/customize/config)
