{
  config,
  dotfilesDir,
  lib,
  pkgs,
  ...
}:

let
  mkOutOfStoreSymlink = config.lib.file.mkOutOfStoreSymlink;
in
{
  home.file.".codex/config.toml".source = mkOutOfStoreSymlink "${dotfilesDir}/codex/config.toml";

  home.file.".codex/portable.config.toml".source =
    mkOutOfStoreSymlink "${dotfilesDir}/codex/portable.config.toml";

  home.file.".codex/AGENTS.md".source = mkOutOfStoreSymlink "${dotfilesDir}/ai/AGENTS.md";

  # Manage shared rule files inside the existing directory so local-only rules
  # can coexist without Home Manager needing to replace ~/.codex/rules itself.
  home.file.".codex/rules/README.md".source =
    mkOutOfStoreSymlink "${dotfilesDir}/codex/rules/README.md";

  home.file.".codex/skills".source = mkOutOfStoreSymlink "${dotfilesDir}/ai/skills";

  # Codex, Claude Code, and Antigravity share the same skill set from ai/skills.
  home.file.".claude/skills".source = mkOutOfStoreSymlink "${dotfilesDir}/ai/skills";

  home.file.".gemini/config/skills".source = mkOutOfStoreSymlink "${dotfilesDir}/ai/skills";

  home.file.".gemini/config/AGENTS.md".source = mkOutOfStoreSymlink "${dotfilesDir}/ai/AGENTS.md";

  # Expose the portable Antigravity CLI settings profile for explicit `--settings` runs.
  home.file.".gemini/antigravity-cli/portable.settings.json".source =
    mkOutOfStoreSymlink "${dotfilesDir}/agy/settings.json";

  # Merge portable preferences into ~/.gemini/antigravity-cli/settings.json while
  # preserving machine-local state (trustedWorkspaces, model, gcp, permissions)
  # and keeping the file writable for agy's atomic saves.
  home.activation.syncAgySettings = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    "DRY_RUN=\${DRY_RUN+1} ${pkgs.bash}/bin/bash ${../../scripts/sync-agy-settings.sh} ${pkgs.jq}/bin/jq ${lib.escapeShellArg "${dotfilesDir}/agy/settings.json"} \"$HOME/.gemini/antigravity-cli/settings.json\""
  );
}
