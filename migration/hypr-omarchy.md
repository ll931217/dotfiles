# Omarchy-inspired Hyprland with chezmoi

The current desktop configuration lives in `~/.config/hypr/`. It remains an
alternate session alongside i3. This migration does not change `machine.wm`,
the selected SDDM session, boot configuration or credentials.

## Managed configuration

`home/dot_config/hypr/` restores the Lua profile, keyboard registry, action and
startup helpers, Rofi styling, manual-lock settings and configuration guide.
`home/dot_local/bin/executable_omarchy-inspired-session` restores the session
entrypoint with its executable bit. Its next login uses
`~/.config/hypr/hyprland.lua`.

The `shell/` directory alias exposes the existing app-owned shell preferences.
`generated-theme/` exposes generated theme files for reference. Chezmoi manages
these aliases, not their contents. The aliases require the installed v6 runtime;
repoint `shell/` after a reviewed runtime-generation upgrade.

Deployment is limited to personal Arch amd64 at `/home/ll931217`, independently
of `machine.wm`. The configuration includes host-specific paths and monitor
settings. It is current-host configuration management, not a fresh-machine
installer. Source directories are not `exact_`, so applying reviewed files does
not delete unmanaged assets, local tests or the nested Git repository. The
keymap normalizer's source type annotation and executable permissions remain
intentional source normalization.

## Preserved locations and backups

The previous legacy `~/.config/hypr` configuration is backed up under
`~/.local/state/omarchy-inspired/config-backups/20261101T060905Z/`. Its old
dotfiles source is archived in `migration/archive/hypr-legacy-20261101/`.

The old `~/.config/hypr-omarchy` name remains a compatibility alias for the
running compositor. It is excluded from chezmoi ownership. Do not remove it
while the current session still names it; a future login uses the canonical
`~/.config/hypr` location. No logout is required to organize the files.

Installed integration code stays in `~/.local/share/omarchy-inspired/`.
Generated runtime, private histories, consent, approvals, journals and backups
stay in `~/.local/state/omarchy-inspired/`. Runtime and theme operations check
canonical paths and integrity records. Moving those directories into config or
replacing their canonical roots with links would break those checks.

Never recursively add either runtime root to chezmoi. Both roots, the old
compatibility alias, caches, backup files and local Git metadata are excluded.
The desktop still needs its installed packages, Handy models, terminal, tray
helper, upstream Omarchy checkout, optimized binaries, AI helpers and separately
installed SDDM session entry. Fresh installation requires provisioning and a
reviewed runtime; private state and approvals must not be copied as dotfiles.

## Preview and restore

Inspect and apply only the intended profile paths. Include directory aliases,
keep external refresh disabled and exclude executable chezmoi hooks:

```sh
chezmoi --refresh-externals=never --skip-secrets diff --recursive --include=files,symlinks \
  ~/.config/hypr ~/.local/bin/omarchy-inspired-session
chezmoi --refresh-externals=never --skip-secrets apply --dry-run --recursive --include=files,dirs,symlinks \
  ~/.config/hypr ~/.local/bin/omarchy-inspired-session
```

Review the preview before removing `--dry-run`. Applying files does not run
`startup.py`, restart services or reload the compositor. Avoid broad apply
operations. Changes to manifest-bound integration code require its reviewed
refresh lifecycle, not a chezmoi overwrite.

```sh
chezmoi source-path ~/.config/hypr/startup.py
omarchy-inspired-session --check
python -I -B ~/.config/hypr/startup.py --check
python -I -B ~/.local/share/omarchy-inspired/full-desktop/client.py --status
```

Keep intentional configuration edits with `chezmoi re-add` on individual reviewed
files. Do not add the whole live directory or follow its runtime aliases.
Manual password unlock, dictation and a fresh login remain user-operated checks.

Run the disposable integration checks with:

```sh
python -B -m unittest discover -s tests -p test_hypr_omarchy_chezmoi.py
```
