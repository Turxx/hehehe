#!/usr/bin/env bash
# ==============================================================================
# hehehe — One-Line Bootstrap Installer
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Turxx/hehehe/main/bootstrap.sh | bash
# ==============================================================================

set -euo pipefail

REPO_URL="${HEHEHE_REPO:-https://github.com/Turxx/hehehe.git}"
TARGET_DIR="${HEHEHE_DIR:-$HOME/hehehe}"

if ! command -v git &>/dev/null; then
    echo "==> Installing git..."
    sudo pacman -Sy --noconfirm git
fi

if [[ -d "$TARGET_DIR/.git" ]]; then
    echo "==> Updating existing $TARGET_DIR..."
    git -C "$TARGET_DIR" pull --ff-only
else
    echo "==> Cloning hehehe into $TARGET_DIR..."
    git clone "$REPO_URL" "$TARGET_DIR"
fi

chmod +x "$TARGET_DIR/install.sh" "$TARGET_DIR/check-dependencies.sh"
if [[ -r /dev/tty ]]; then
    exec "$TARGET_DIR/install.sh" --yes "$@" </dev/tty
else
    exec "$TARGET_DIR/install.sh" --yes "$@"
fi
