#!/usr/bin/env bash
# ==============================================================================
# hehehe - Hyprland + Lucid Dotfiles Installer (Arch Linux / CachyOS)
# One-shot setup: syncs latest versions, installs all dependencies, deploys
# configs, builds Hyprland plugins, and configures system/user services.
# ==============================================================================

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPS_DIR="$DOTFILES_DIR/dependencies"
BACKUP_DIR="$HOME/.config/hehehe-backups/$(date +%Y%m%d-%H%M%S)"

MODE="copy"         # copy (default, safe for Lucid live-reload) or symlink
DRY_RUN=false
ASSUME_YES=0
SKIP_DEPS=0
WITH_APPS=1
WITH_HYPR=1
WITH_NIRI=1
WITH_WALLPAPERS=1
WITH_SDDM=1
WITH_PLUGINS=1
DO_UPDATE=0
SELECTED_APPS=()

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

say()  { printf '%b\n' "$*"; }
step() { printf '\n%b==>%b %b%s%b\n' "$GREEN" "$NC" "$BOLD" "$*" "$NC"; }
warn() { printf '%b warning:%b %s\n' "$YELLOW" "$NC" "$*" >&2; }
die()  { printf '%b error:%b %s\n' "$RED" "$NC" "$*" >&2; exit 1; }

usage() {
    cat <<EOF
${BOLD}hehehe${NC} — Hyprland + Lucid Dotfiles Installer

Usage: ./install.sh [OPTIONS]

Options:
  -y, --yes        Unattended mode: accept all defaults and auto-confirm
      --copy       Copy dotfiles into ~/.config and ~ (default)
      --symlink    Symlink dotfiles instead of copying
      --dry-run    Show what would be done without modifying files or packages
      --no-apps       Skip optional desktop/dock apps (Zen, Helium, VSCodium, Spotify, Steam, ...)
      --no-hypr       Skip Hyprland + Lucid packages and configs
      --no-niri       Skip Niri + Noctalia packages and configs
      --no-wallpapers Skip copying default wallpapers to ~/Pictures/wallpapers
      --no-sddm       Skip SDDM theme sync and enabling sddm.service
      --no-plugins Skip building Hyprland plugins (hypr-dynamic-cursors)
      --skip-deps  Skip package installation, only deploy configs and services
      --check-deps Run dependency & version check and exit
      --update     Pull latest hehehe repo, upgrade packages to latest, rebuild plugins, re-deploy
  -h, --help       Show this help message
EOF
    exit 0
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -y|--yes)     ASSUME_YES=1 ;;
        --symlink)    MODE="symlink" ;;
        --copy)       MODE="copy" ;;
        --dry-run)    DRY_RUN=true ;;
        --no-apps)       WITH_APPS=0 ;;
        --no-hypr)       WITH_HYPR=0 ;;
        --no-niri)       WITH_NIRI=0 ;;
        --no-wallpapers) WITH_WALLPAPERS=0 ;;
        --no-sddm)       WITH_SDDM=0 ;;
        --no-plugins) WITH_PLUGINS=0 ;;
        --skip-deps)  SKIP_DEPS=1 ;;
        --check-deps)
            exec "$DOTFILES_DIR/check-dependencies.sh" $([[ $WITH_APPS -eq 0 ]] && echo "--no-apps") $([[ $WITH_NIRI -eq 0 ]] && echo "--no-niri")
            ;;
        --update)     DO_UPDATE=1 ;;
        -h|--help)    usage ;;
        *)            die "Unknown option: $1 (try --help)" ;;
    esac
    shift
done

say "\n${BOLD}${CYAN}=====================================================${NC}"
say "${BOLD}${CYAN}         hehehe — Hyprland + Lucid Setup             ${NC}"
say "${BOLD}${CYAN}=====================================================${NC}\n"
say "${BLUE}Mode:${NC}        ${BOLD}${MODE}${NC}$($DRY_RUN && echo " (dry-run)" || true)"
say "${BLUE}Source:${NC}      ${DOTFILES_DIR}"
say "${BLUE}Backup Dir:${NC}  ${BACKUP_DIR}"

# ------------------------------------------------------------------ preflight

step "Preflight checks"

[[ -f /etc/arch-release ]] || die "This installer targets Arch Linux / CachyOS."
command -v pacman &>/dev/null || die "pacman not found."
[[ $EUID -ne 0 ]] || die "Do not run as root — run as your normal user (sudo is used only when needed)."

# ----------------------------------------------------------- interactive menu

ask_yn() {
    local prompt="$1" default="${2:-y}" reply
    local hint="[Y/n]"
    [[ "$default" == "n" ]] && hint="[y/N]"
    read -rp "  ${prompt} ${hint}: " reply || true
    reply="${reply:-$default}"
    [[ "${reply,,}" == y* ]]
}

if [[ $ASSUME_YES -eq 0 && -t 0 && -t 1 ]]; then
    step "Interactive Setup Options"

    say "  ${BOLD}1. Compositor:${NC}"
    say "     1) Both Hyprland (Lucid) + Niri (Noctalia) ${DIM}[default]${NC}"
    say "     2) Hyprland (Lucid) only"
    say "     3) Niri (Noctalia) only"
    read -rp "  Choose [1-3] (default 1): " comp_choice || true
    case "${comp_choice:-1}" in
        2) WITH_HYPR=1; WITH_NIRI=0 ;;
        3) WITH_HYPR=0; WITH_NIRI=1 ;;
        *) WITH_HYPR=1; WITH_NIRI=1 ;;
    esac

    say "\n  ${BOLD}2. Display Manager (Login Screen):${NC}"
    if ask_yn "Install Lucid SDDM theme & enable sddm.service?" "y"; then
        WITH_SDDM=1
    else
        WITH_SDDM=0
    fi

    say "\n  ${BOLD}3. Wallpapers:${NC}"
    if ask_yn "Install default wallpaper to ~/Pictures/wallpapers?" "y"; then
        WITH_WALLPAPERS=1
    else
        WITH_WALLPAPERS=0
    fi

    if [[ $SKIP_DEPS -eq 0 && -f "$DEPS_DIR/apps.txt" ]]; then
        say "\n  ${BOLD}4. Optional Apps:${NC}"
        say "     1) Install all optional apps ${DIM}[default]${NC}"
        say "     2) Choose specific apps"
        say "     3) Skip all optional apps"
        read -rp "  Choose [1-3] (default 1): " apps_choice || true
        case "${apps_choice:-1}" in
            2)
                WITH_APPS=1
                say "  ${DIM}Select apps to install:${NC}"
                while IFS= read -r app; do
                    [[ -z "$app" ]] && continue
                    if ask_yn "Install ${BOLD}${app}${NC}?" "y"; then
                        SELECTED_APPS+=("$app")
                    fi
                done < <(grep -vE '^\s*(#|$)' "$DEPS_DIR/apps.txt" | awk '{print $1}')
                [[ ${#SELECTED_APPS[@]} -eq 0 ]] && WITH_APPS=0
                ;;
            3) WITH_APPS=0 ;;
            *) WITH_APPS=1 ;;
        esac
    fi
fi

if [[ $DO_UPDATE -eq 1 && -d "$DOTFILES_DIR/.git" ]]; then
    step "Updating hehehe repository"
    if $DRY_RUN; then
        say "  [DRY-RUN] git -C $DOTFILES_DIR pull --ff-only --autostash"
    else
        git -C "$DOTFILES_DIR" pull --ff-only --autostash || warn "Could not fast-forward pull; continuing with local files."
    fi
fi

# ------------------------------------------------------------- AUR helper

AUR=""
detect_aur() {
    for helper in paru yay; do
        if command -v "$helper" &>/dev/null; then
            AUR="$helper"
            return 0
        fi
    done
    return 1
}

ensure_aur_helper() {
    if detect_aur; then
        say "  AUR helper: ${GREEN}${AUR}${NC}"
        return 0
    fi
    say "  No AUR helper found — bootstrapping ${BOLD}yay-bin${NC}..."
    if $DRY_RUN; then
        say "  [DRY-RUN] Install base-devel git and build yay-bin from AUR"
        AUR="yay"
        return 0
    fi
    sudo pacman -S --needed --noconfirm base-devel git
    local tmp_yay="/tmp/yay-bin-hehehe-$$"
    rm -rf "$tmp_yay"
    git clone --depth=1 https://aur.archlinux.org/yay-bin.git "$tmp_yay"
    (cd "$tmp_yay" && makepkg -si --noconfirm)
    rm -rf "$tmp_yay"
    detect_aur || die "Failed to bootstrap yay-bin."
}

# --------------------------------------------------------- package resolution

declare -A PKG_ALTS=(
    [vscodium-bin]="vscodium vscodium-git visual-studio-code-bin code"
    [zen-browser-bin]="zen-browser zen-browser-avx2-bin"
    [helium-browser-bin]="helium-browser"
    [vesktop-bin]="vesktop discord"
    [spotify]="spotify-launcher"
    [ttf-jetbrains-mono-nerd]="nerd-fonts ttf-jetbrains-mono"
    [adw-gtk-theme]="adw-gtk3 adw-gtk3-git"
    [qt6ct]="qt6ct-kde"
    [xdg-desktop-portal-gtk]="xdg-desktop-portal-gnome xdg-desktop-portal-kde"
    [kimageformats]="qt6-avif-image-plugin"
    [matugen]="matugen-bin"
    [awww]="swww"
    [hyprpm]="hyprland"
)

have_pkg() {
    pacman -Qq "$1" &>/dev/null && return 0
    local alt
    for alt in ${PKG_ALTS[$1]:-}; do
        pacman -Qq "$alt" &>/dev/null && return 0
    done
    return 1
}

steam_drivers() {
    local card vendor out="" seen=" " known=0
    for card in /sys/class/drm/card*; do
        [[ ${card##*/} =~ ^card[0-9]+$ && -r $card/device/vendor ]] || continue
        vendor=$(< "$card/device/vendor")
        [[ $seen == *" $vendor "* ]] && continue
        seen+="$vendor "
        case $vendor in
            0x1002) out+=" vulkan-radeon lib32-vulkan-radeon" ;;
            0x8086) out+=" vulkan-intel lib32-vulkan-intel" ;;
            0x1af4) out+=" vulkan-virtio lib32-vulkan-virtio" ;;
            0x10de)
                known=1
                if pacman -Qq nvidia-utils &>/dev/null; then
                    out+=" lib32-nvidia-utils"
                elif [[ ! -r /proc/driver/nvidia/version ]]; then
                    out+=" vulkan-nouveau lib32-vulkan-nouveau"
                fi ;;
        esac
    done
    [[ -n $out || $known -eq 1 ]] || out=" vulkan-swrast lib32-vulkan-swrast"
    printf '%s\n' "${out# }"
}

SPOTIFY_KEY="E1096BCBFF6D418796DE78515384CE82BA52C83A"
aur_prepare() {
    [[ "$1" == spotify ]] || return 0
    gpg --list-keys "$SPOTIFY_KEY" &>/dev/null && return 0
    say "  Importing Spotify package signing key..."
    if curl -fsSL https://download.spotify.com/debian/pubkey_5384CE82BA52C83A.gpg 2>/dev/null | gpg --import - &>/dev/null; then
        return 0
    fi
    gpg --keyserver keyserver.ubuntu.com --recv-keys "$SPOTIFY_KEY" &>/dev/null || warn "Could not import Spotify GPG key."
}

read_pkg_file() {
    local file="$1"
    [[ -f "$file" ]] || return 0
    grep -vE '^\s*(#|$)' "$file" | awk '{print $1}'
}

if [[ $SKIP_DEPS -eq 0 ]]; then
    if ! $DRY_RUN && ! sudo -v 2>/dev/null; then
        warn "No sudo access for $USER — skipping package installation and system services (deploying dotfiles only)."
        SKIP_DEPS=1
        WITH_SDDM=0
    fi
fi

if [[ $SKIP_DEPS -eq 0 ]]; then
    step "Syncing system & matching latest package versions"
    ensure_aur_helper

    PAC_FLAGS=(--needed)
    YAY_FLAGS=(--needed)
    if [[ $ASSUME_YES -eq 1 ]]; then
        PAC_FLAGS+=(--noconfirm)
        YAY_FLAGS+=(--noconfirm --answerclean None --answerdiff None)
    fi

    if $DRY_RUN; then
        say "  [DRY-RUN] sudo pacman -Syu ${PAC_FLAGS[*]}"
    else
        sudo pacman -Syu "${PAC_FLAGS[@]}" || warn "pacman -Syu had errors — continuing with dependency resolution."
    fi

    step "Resolving dependencies"
    WANTED=()
    if [[ $WITH_HYPR -eq 1 ]]; then
        for f in "$DEPS_DIR/core.txt" "$DEPS_DIR/lucid-features.txt"; do
            while IFS= read -r p; do [[ -n "$p" ]] && WANTED+=("$p"); done < <(read_pkg_file "$f")
        done
    fi
    for f in "$DEPS_DIR/terminal-shell.txt" "$DEPS_DIR/theming-fonts.txt"; do
        while IFS= read -r p; do [[ -n "$p" ]] && WANTED+=("$p"); done < <(read_pkg_file "$f")
    done

    if [[ $WITH_NIRI -eq 1 ]]; then
        while IFS= read -r p; do [[ -n "$p" ]] && WANTED+=("$p"); done < <(read_pkg_file "$DEPS_DIR/niri.txt")
    fi

    if [[ $WITH_APPS -eq 1 ]]; then
        app_list=()
        if [[ ${#SELECTED_APPS[@]} -gt 0 ]]; then
            app_list=("${SELECTED_APPS[@]}")
        else
            while IFS= read -r p; do [[ -n "$p" ]] && app_list+=("$p"); done < <(read_pkg_file "$DEPS_DIR/apps.txt")
        fi
        for p in "${app_list[@]}"; do
            [[ -z "$p" ]] && continue
            if [[ "$p" == steam ]] && ! grep -q '^\[multilib\]' /etc/pacman.conf 2>/dev/null; then
                say "  ${DIM}Skipping steam — [multilib] repo is not enabled in /etc/pacman.conf${NC}"
                continue
            fi
            WANTED+=("$p")
        done
    fi

    if [[ " ${WANTED[*]} " == *" steam "* ]]; then
        read -ra STEAM_DRIVERS <<< "$(steam_drivers)"
        WANTED+=("${STEAM_DRIVERS[@]}")
    fi

    OFFICIAL_MISSING=()
    AUR_MISSING=()
    declare -A SEEN_PKGS=()

    for p in "${WANTED[@]}"; do
        [[ -n "${SEEN_PKGS[$p]:-}" ]] && continue
        SEEN_PKGS[$p]=1
        have_pkg "$p" && continue
        if pacman -Si "$p" &>/dev/null; then
            OFFICIAL_MISSING+=("$p")
        else
            AUR_MISSING+=("$p")
        fi
    done

    if [[ ${#OFFICIAL_MISSING[@]} -gt 0 ]]; then
        step "Installing ${#OFFICIAL_MISSING[@]} official repository package(s)"
        say "  ${OFFICIAL_MISSING[*]}"
        if ! $DRY_RUN; then
            sudo pacman -S "${PAC_FLAGS[@]}" "${OFFICIAL_MISSING[@]}" || warn "Some official packages failed to install — continuing."
        fi
    else
        say "  All official repository packages already installed."
    fi

    if [[ ${#AUR_MISSING[@]} -gt 0 ]]; then
        step "Installing ${#AUR_MISSING[@]} AUR package(s) via $AUR"
        say "  ${AUR_MISSING[*]}"
        if ! $DRY_RUN; then
            for p in "${AUR_MISSING[@]}"; do
                aur_prepare "$p"
            done
            "$AUR" -S "${YAY_FLAGS[@]}" "${AUR_MISSING[@]}" || warn "Some AUR packages failed to install — continuing."
        fi
    else
        say "  All AUR packages already installed."
    fi

    if [[ $DO_UPDATE -eq 1 ]]; then
        step "Updating AUR packages to latest"
        if ! $DRY_RUN; then
            "$AUR" -Sua "${YAY_FLAGS[@]}" || warn "AUR update had warnings."
        fi
    fi
fi

# ------------------------------------------------------------- deploy configs

step "Deploying dotfiles ($MODE)"

if ! $DRY_RUN; then
    find "$DOTFILES_DIR" -type f -name "*.sh" -exec chmod +x {} + 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/config/quickshell/lucidlumen/lumen" 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/check-dependencies.sh" 2>/dev/null || true
fi

deploy_item() {
    local src="$1"
    local dest="$2"
    [[ -e "$src" ]] || return 0

    if [[ "$MODE" == "symlink" && -L "$dest" && "$(readlink -f "$dest")" == "$(readlink -f "$src")" ]]; then
        say "  [${GREEN}✔${NC}] $dest"
        return 0
    fi

    if [[ -e "$dest" || -L "$dest" ]]; then
        local rel="${dest#$HOME/}"
        local btarget="$BACKUP_DIR/$rel"
        if $DRY_RUN; then
            say "  [DRY-RUN] Backup $dest -> $btarget"
        else
            mkdir -p "$(dirname "$btarget")"
            mv "$dest" "$btarget"
            say "  [${YELLOW}backup${NC}] $dest -> $btarget"
        fi
    fi

    if $DRY_RUN; then
        say "  [DRY-RUN] $MODE $src -> $dest"
    else
        mkdir -p "$(dirname "$dest")"
        if [[ "$MODE" == "symlink" ]]; then
            ln -s "$src" "$dest"
        else
            cp -a "$src" "$dest"
        fi
        say "  [${GREEN}$MODE${NC}] $dest"
    fi
}

# Deploy ~/.config directories and files
for item in "$DOTFILES_DIR/config/"*; do
    name="$(basename "$item")"
    if [[ $WITH_NIRI -eq 0 && ( "$name" == "niri" || "$name" == "noctalia" ) ]]; then
        continue
    fi
    if [[ $WITH_HYPR -eq 0 && ( "$name" == "hypr" || "$name" == "quickshell" || "$name" == "lucid" || "$name" == "matugen" ) ]]; then
        continue
    fi
    if [[ "$name" == "systemd" ]]; then
        mkdir -p "$HOME/.config/systemd/user"
        for unit in "$item/user/"*; do
            [[ -e "$unit" ]] && deploy_item "$unit" "$HOME/.config/systemd/user/$(basename "$unit")"
        done
    else
        deploy_item "$item" "$HOME/.config/$name"
    fi
done

# Deploy ~/* home files
shopt -s dotglob
for item in "$DOTFILES_DIR/home/"*; do
    name="$(basename "$item")"
    [[ "$name" == "." || "$name" == ".." ]] && continue
    if [[ "$name" == ".icons" ]]; then
        deploy_item "$item/default/index.theme" "$HOME/.icons/default/index.theme"
    else
        deploy_item "$item" "$HOME/$name"
    fi
done
shopt -u dotglob

# Deploy ~/.local/share/icons (e.g. lucid-cursors)
if [[ -d "$DOTFILES_DIR/local/share/icons" ]]; then
    mkdir -p "$HOME/.local/share/icons"
    for icon_dir in "$DOTFILES_DIR/local/share/icons/"*; do
        [[ -e "$icon_dir" ]] && deploy_item "$icon_dir" "$HOME/.local/share/icons/$(basename "$icon_dir")"
    done
fi

# Make hardcoded /home/praxx paths portable when installing under a different user
if [[ "$HOME" != "/home/praxx" ]] && ! $DRY_RUN; then
    for f in \
        "$DOTFILES_DIR/config/quickshell/luciddocks/wallpaper.json" \
        "$DOTFILES_DIR/config/matugen/config.toml" \
        "$DOTFILES_DIR/config/hypr/colors.conf"; do
        [[ -f "$f" ]] && sed -i "s|/home/praxx|$HOME|g" "$f"
    done
fi

# Copy bundled default wallpaper if user has none yet
if [[ $WITH_WALLPAPERS -eq 1 && -d "$DOTFILES_DIR/wallpapers" ]]; then
    if $DRY_RUN; then
        say "  [DRY-RUN] Copy default wallpapers to ~/Pictures/wallpapers"
    else
        mkdir -p "$HOME/Pictures/wallpapers"
        cp -rn "$DOTFILES_DIR/wallpapers/"* "$HOME/Pictures/wallpapers/" 2>/dev/null || true
        say "  [${GREEN}wallpapers${NC}] Ensured default wallpapers in ~/Pictures/wallpapers"
    fi
fi

# --------------------------------------------------------- Hyprland plugins

if [[ $WITH_HYPR -eq 1 && $WITH_PLUGINS -eq 1 ]] && command -v hyprpm &>/dev/null; then
    step "Syncing Hyprland plugins (hyprpm)"
    if $DRY_RUN; then
        say "  [DRY-RUN] hyprpm update && ensure hypr-dynamic-cursors"
    else
        if [[ -x "$HOME/.config/hypr/scripts/cursor-plugin.sh" ]]; then
            "$HOME/.config/hypr/scripts/cursor-plugin.sh" || warn "cursor-plugin.sh returned non-zero (will retry inside Hyprland session)"
        else
            hyprpm update || true
        fi
    fi
fi

# ------------------------------------------------------- themes, SDDM & services

if [[ $WITH_SDDM -eq 1 && -x "$HOME/.config/lucid/sync-sddm.sh" ]]; then
    step "Syncing Lucid SDDM login theme"
    if $DRY_RUN; then
        say "  [DRY-RUN] ~/.config/lucid/sync-sddm.sh"
    else
        "$HOME/.config/lucid/sync-sddm.sh" || warn "SDDM sync skipped or failed."
    fi
fi

step "Enabling system and user services"
if $DRY_RUN; then
    say "  [DRY-RUN] Enable NetworkManager, bluetooth, power-profiles-daemon$([[ $WITH_SDDM -eq 1 ]] && echo ', sddm')"
    say "  [DRY-RUN] Enable user timers: battery-check.timer, updates-check.timer"
else
    if [[ $SKIP_DEPS -eq 0 ]]; then
        SYS_SERVICES=(NetworkManager bluetooth power-profiles-daemon)
        [[ $WITH_SDDM -eq 1 ]] && SYS_SERVICES+=(sddm)
        for svc in "${SYS_SERVICES[@]}"; do
            if systemctl list-unit-files "${svc}.service" &>/dev/null; then
                sudo systemctl enable "${svc}.service" 2>/dev/null || true
            fi
        done
    fi

    mkdir -p "$HOME/.config/systemd/user"
    systemctl --user enable battery-check.timer updates-check.timer 2>/dev/null || true
    if systemctl --user status &>/dev/null; then
        systemctl --user daemon-reload || true
        systemctl --user start battery-check.timer updates-check.timer 2>/dev/null || true
    fi
fi

# Ensure no legacy hyprland.conf shadows hyprland.lua
if [[ $WITH_HYPR -eq 1 && -f "$HOME/.config/hypr/hyprland.conf" ]] && ! $DRY_RUN; then
    mv "$HOME/.config/hypr/hyprland.conf" "$HOME/.config/hypr/hyprland.conf.disabled"
fi

# Verify Hyprland config parses cleanly
if [[ $WITH_HYPR -eq 1 ]] && command -v Hyprland &>/dev/null && ! $DRY_RUN; then
    if Hyprland --verify-config &>/dev/null; then
        say "  [${GREEN}✔${NC}] Hyprland config verified (config ok)"
    else
        warn "Hyprland --verify-config reported issues — run 'Hyprland --verify-config' to inspect."
    fi
fi

# Set default shell to zsh if available
if command -v zsh &>/dev/null && [[ "${SHELL:-}" != "$(command -v zsh)" ]]; then
    if ! $DRY_RUN; then
        if sudo -n chsh -s "$(command -v zsh)" "$USER" 2>/dev/null; then
            say "  [${GREEN}shell${NC}] Default shell set to zsh"
        else
            warn "Run 'chsh -s $(command -v zsh)' to set zsh as your default shell."
        fi
    fi
fi

SESSION_HINT="Hyprland"
[[ $WITH_HYPR -eq 1 && $WITH_NIRI -eq 1 ]] && SESSION_HINT="Hyprland or Niri"
[[ $WITH_HYPR -eq 0 && $WITH_NIRI -eq 1 ]] && SESSION_HINT="Niri"

step "Setup complete!"
say "  ${GREEN}✔${NC} Dotfiles deployed via ${BOLD}${MODE}${NC}"
say "  ${GREEN}✔${NC} Dependencies & desktop versions synced"
say "  ${GREEN}✔${NC} Log out and select ${BOLD}${SESSION_HINT}${NC} in SDDM (or launch from TTY)"
say "  ${DIM}Run './check-dependencies.sh' anytime to verify packages and versions.${NC}\n"
