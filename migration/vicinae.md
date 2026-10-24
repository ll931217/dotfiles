# Vicinae with chezmoi

Vicinae settings and the Amp theme are managed on personal Linux machines,
independently of the selected window manager. Work, macOS, and Android profiles
exclude both paths.

| Source | Destination |
| --- | --- |
| `home/dot_config/vicinae/settings.json` | `~/.config/vicinae/settings.json` |
| `home/dot_local/share/vicinae/themes/amp.toml` | `~/.local/share/vicinae/themes/amp.toml` |

The settings keep the launcher open on focus loss, preserve navigation when
closed, make Escape navigate back, disable Vicinae's global toggle shortcut
(the desktop can own it), select Amp, and disable system-info telemetry.

## Restore or apply

Install Vicinae separately; on Arch with yay:

```bash
yay -S --needed vicinae-bin
```

Preview and apply only these files, without running unrelated chezmoi scripts:

```bash
chezmoi diff --include=files --exclude=scripts \
  ~/.config/vicinae/settings.json ~/.local/share/vicinae/themes/amp.toml
chezmoi apply --include=files,dirs --exclude=scripts --parent-dirs \
  ~/.config/vicinae/settings.json ~/.local/share/vicinae/themes/amp.toml
```

Vicinae reloads configuration changes automatically. No service restart is
required for these settings.

## Keep GUI changes

Vicinae may rewrite `settings.json` when preferences change in its GUI. Review
it for sensitive extension preferences before copying those changes back:

```bash
chezmoi re-add ~/.config/vicinae/settings.json
chezmoi re-add ~/.local/share/vicinae/themes/amp.toml
```

Review the source diff before committing. Otherwise, a later `chezmoi apply`
will restore the saved settings and may overwrite GUI-only changes.

Only settings and the theme are managed. Do not add the entire
`~/.local/share/vicinae` directory: it contains extension bundles, clipboard
content, databases, history, caches, and potentially credentials. Install
extensions through Vicinae's store on each machine; these files do not restore
installed extensions or authentication state.
