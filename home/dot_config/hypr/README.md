# Desktop configuration

Edit the desktop from `~/.config/hypr/`:

| Path | Purpose |
| --- | --- |
| `hyprland.lua` | Monitors, workspace placement, window rules and startup |
| `keyboard.lua` | Key binding implementation |
| `keys.tsv` | Personal shortcut registry |
| `omarchy-input-env.lua` | Input devices and application environment |
| `hyprlock.conf` | Manual lock-screen configuration |
| `shell/shell.json` | App-owned Quickshell bar, dock and plugin preferences |
| `generated-theme/` | Generated theme files for reference; do not edit |

Choose themes through the desktop's existing theme picker. It regenerates the
theme outputs consumed by Hyprland and the shell. Hand edits to generated files
will be overwritten.

Ordinary bar, dock and plugin preferences in `shell/shell.json` persist. The
session coordinator owns policy under `idle`, `integration` and
`disabledPlugins`; notification and clipboard flags may be reset at login.

`shell/` is a directory alias to the existing runtime's configuration directory.
Editors that save by replacing a file therefore update the original settings.
Chezmoi manages the link, not the app-owned contents. The link currently targets
`full-desktop-runtime-v6/home/.config/omarchy` under
`~/.local/state/omarchy-inspired/`; repoint it after a reviewed runtime upgrade.

## Configuration, installed code and state

| Location | Contents |
| --- | --- |
| `~/.config/hypr/` | Canonical editable desktop configuration |
| `~/.local/share/omarchy-inspired/` | Installed integration code |
| `~/.local/state/omarchy-inspired/` | Generated runtime, private data, journals and historical backups |

Keep generated and private state in its existing location. Startup and theme
synchronization validate canonical paths and runtime integrity. Do not add
runtime directories recursively to chezmoi or move them into configuration.

The previous configuration is backed up at
`~/.local/state/omarchy-inspired/config-backups/20261101T060905Z/`. Legacy
dotfiles source is archived at `migration/archive/hypr-legacy-20261101/` in the
dotfiles repository. `~/.config/hypr-omarchy` remains a compatibility alias while
the current compositor uses that old path. The session launcher uses
`~/.config/hypr/hyprland.lua` for future logins; no forced logout is needed.

## Check changes

Login startup retries the read-only desktop preflight within a 15-second window
before acquiring its lock, importing the activation environment or launching any
helpers. `startup.py --check` remains immediate and read-only. A refusal logs the
startup stage, exception type and failing code location without exception payloads.
The startup log is in the user journal under `hypr-omarchy-startup`.

```sh
chezmoi --refresh-externals=never --skip-secrets diff --recursive --include=files,symlinks ~/.config/hypr
chezmoi --refresh-externals=never --skip-secrets verify ~/.config/hypr
omarchy-inspired-session --check
journalctl --user -b -t hypr-omarchy-startup
```

Use targeted previews and individual `chezmoi re-add` operations for intentional
configuration edits. Avoid broad apply or recursive add operations through
`shell/` or `generated-theme/`. This profile is for the existing personal Arch
desktop at `/home/ll931217`, with its installed runtime and dependencies.
