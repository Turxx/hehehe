#!/usr/bin/env bash
# ==============================================================================
# hehehe - Dependency & Version Checker (Arch Linux / CachyOS)
# ==============================================================================

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPS_DIR="$DOTFILES_DIR/dependencies"

WITH_APPS=1
WITH_NIRI=1
for arg in "$@"; do
    case "$arg" in
        --no-apps) WITH_APPS=0 ;;
        --no-niri) WITH_NIRI=0 ;;
    esac
done

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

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

pkg_version() {
    pacman -Q "$1" 2>/dev/null | awk '{print $2}' && return 0
    local alt
    for alt in ${PKG_ALTS[$1]:-}; do
        if pacman -Qq "$alt" &>/dev/null; then
            pacman -Q "$alt" 2>/dev/null | awk '{print $2 " (" $1 ")"}'
            return 0
        fi
    done
    return 1
}

read_list() {
    local file="$1"
    [[ -f "$file" ]] || return 0
    grep -vE '^\s*(#|$)' "$file" | awk '{print $1}'
}

echo -e "\n${BOLD}${CYAN}=====================================================${NC}"
echo -e "${BOLD}${CYAN}       hehehe Dependency & Version Check             ${NC}"
echo -e "${BOLD}${CYAN}=====================================================${NC}\n"

MISSING=()
INSTALLED_COUNT=0
TOTAL_COUNT=0

check_group() {
    local label="$1"
    local file="$2"
    echo -e "${BOLD}${CYAN}▸ ${label}${NC}"
    while IFS= read -r pkg; do
        [[ -z "$pkg" ]] && continue
        TOTAL_COUNT=$((TOTAL_COUNT + 1))
        if have_pkg "$pkg"; then
            local ver
            ver="$(pkg_version "$pkg" || echo "installed")"
            printf "  [${GREEN}✔${NC}] %-32s ${DIM}%s${NC}\n" "$pkg" "$ver"
            INSTALLED_COUNT=$((INSTALLED_COUNT + 1))
        else
            printf "  [${RED}✘${NC}] %-32s ${RED}missing${NC}\n" "$pkg"
            MISSING+=("$pkg")
        fi
    done < <(read_list "$file")
    echo
}

check_group "Core (Hyprland, Quickshell, Qt6, Portals, Audio)" "$DEPS_DIR/core.txt"
check_group "Lucid Shell Features" "$DEPS_DIR/lucid-features.txt"
check_group "Terminals, Shells & CLI Tools" "$DEPS_DIR/terminal-shell.txt"
check_group "Theming, Icons, Cursors & Fonts" "$DEPS_DIR/theming-fonts.txt"

if [[ $WITH_NIRI -eq 1 ]]; then
    check_group "Niri Compositor & Noctalia" "$DEPS_DIR/niri.txt"
fi

if [[ $WITH_APPS -eq 1 ]]; then
    check_group "Desktop & Dock Applications" "$DEPS_DIR/apps.txt"
fi

echo -e "${BOLD}${CYAN}▸ Core Binaries${NC}"
for cmd in Hyprland niri qs matugen awww starship kitty zsh hyprpm; do
    if command -v "$cmd" &>/dev/null; then
        echo -e "  [${GREEN}✔${NC}] $cmd ($(command -v "$cmd"))"
    else
        echo -e "  [${YELLOW}!${NC}] $cmd not found in PATH"
    fi
done

echo -e "\n${BOLD}Summary:${NC} ${INSTALLED_COUNT}/${TOTAL_COUNT} packages installed."

if command -v pacman &>/dev/null; then
    OUTDATED=$(pacman -Qu 2>/dev/null | wc -l || true)
    if [[ "$OUTDATED" -gt 0 ]]; then
        echo -e "${YELLOW}Note:${NC} $OUTDATED official package(s) have newer versions available. Run '${BOLD}./install.sh --update${NC}' or '${BOLD}sudo pacman -Syu${NC}' to match latest versions."
    else
        echo -e "${GREEN}System packages are up-to-date with local sync database.${NC}"
    fi
fi

if [[ ${#MISSING[@]} -gt 0 ]]; then
    echo -e "\n${RED}Missing (${#MISSING[@]}):${NC} ${MISSING[*]}"
    exit 1
fi

echo -e "\n${GREEN}${BOLD}All dependencies satisfied!${NC}\n"
exit 0
