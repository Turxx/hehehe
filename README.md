# hehehe

Complete **Hyprland + Lucid (Quickshell)** Arch Linux / CachyOS desktop dotfiles with automatic latest-version dependency resolution, plugin syncing, and a one-line installer.

## One-Line Install (Fresh Machine)

```bash
curl -fsSL https://raw.githubusercontent.com/Turxx/hehehe/main/bootstrap.sh | bash
```

Or clone and run manually:

```bash
git clone https://github.com/Turxx/hehehe.git ~/hehehe
cd ~/hehehe
./install.sh
```

## What's Included

- **Hyprland (Lua config)**: Modular Lua setup (`config/hypr/`) with Lucid Settings integration (`lucid-settings.lua`, `lucid-glass.lua`, `lucid-specials.lua`, `lucid-startup.lua`), custom binds, window/layer rules, shaders, and `hypr-dynamic-cursors` plugin support.
- **Niri + Noctalia (`config/niri/` + `config/noctalia/`)**: Scrollable-tiling Wayland compositor config (`config.kdl` + `cfg/*.kdl`) with Noctalia shell and `xwayland-satellite` (optional skip via `--no-niri`).
- **Lucid Shell (`config/quickshell/` + `config/lucid/`)**: Full Quickshell desktop environment (bar, control center, launcher, lumen file manager/dialog, lockscreen, notifications, OSD, widgets, wallpapers, SDDM sync).
- **Dynamic Theming (`config/matugen/`, `config/gtk-3.0/`, `config/gtk-4.0/`, `config/qt6ct/`)**: Matugen palette generation across GTK3/GTK4, Qt6, Kitty, Starship, and Lucid.
- **Terminals & Shell**: `kitty`, `foot`, `alacritty`, `zsh` (`00-init.zsh`–`40-functions.zsh`), `fish`, `starship`, `fastfetch`, `btop`, `cava`.
- **Services & Timers**: `systemd/user` timers (`battery-check.timer`, `updates-check.timer`), `NetworkManager`, `bluetooth`, `power-profiles-daemon`, `sddm`.

## Installer Options

```text
./install.sh [OPTIONS]
  -y, --yes        Unattended mode: accept all defaults
      --copy          Copy dotfiles into ~/.config and ~ (default)
      --symlink       Symlink dotfiles instead of copying
      --dry-run    Preview actions without modifying files or packages
      --no-apps       Skip optional desktop/dock apps (Zen, Helium, VSCodium, Spotify, Steam, ...)
      --no-hypr       Skip Hyprland + Lucid packages and configs
      --no-niri       Skip Niri + Noctalia packages and configs
      --no-wallpapers Skip copying default wallpapers to ~/Pictures/wallpapers
      --no-sddm       Skip SDDM theme sync and enabling sddm.service
      --no-plugins Skip building Hyprland plugins (hypr-dynamic-cursors)
      --skip-deps  Skip package installation, only deploy configs and services
      --check-deps Run dependency & version check and exit
      --update     Pull latest repo, upgrade packages to latest, rebuild plugins, re-deploy
```

## Automatic Version Matching

- Syncs `pacman -Syu` (and AUR via `yay` / `paru`, bootstrapping `yay-bin` if missing) so all packages match the latest rolling-release versions.
- Automatically detects GPU vendor (`amd`, `intel`, `nvidia`, `virtio`) for 64-bit + 32-bit Vulkan drivers when Steam is installed.
- Runs `hyprpm update` / `cursor-plugin.sh` so Hyprland plugins compile against the exact installed Hyprland version.
- Use `./check-dependencies.sh` anytime to audit installed packages, versions, and pending updates.

## Keybinds (Highlights)

| Shortcut | Action |
| :--- | :--- |
| `SUPER + A` | App launcher |
| `SUPER + P` | Command launcher |
| `SUPER + E` | Lumen file manager |
| `SUPER + B` | Helium browser |
| `SUPER + T` | Theme picker |
| `CTRL + ALT + T` | Wallpaper picker |
| `SUPER + SHIFT + V` | Clipboard history |
| `SUPER + ,` | Lucid Settings |
| `SUPER + /` | Keybinds cheatsheet |
| `SUPER + W` | Workspace overview |
| `SUPER + Escape` | Session menu (lock / sleep / logout / power) |
| `SUPER + Q` | Close active window |
