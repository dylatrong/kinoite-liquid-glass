#!/usr/bin/env bash
# Shared settings and helpers. Sourced by the other scripts — not meant to be run directly.
#
# Every setting can be overridden from the environment, e.g.
#   THEME_VARIANT=Light ./scripts/04-apply.sh

# shellcheck disable=SC2034  # variables here are used by the scripts that source this file
set -euo pipefail

FEDORA_RELEASE="$(. /etc/os-release && echo "$VERSION_ID")"

# Toolbox used for building. One per Fedora release so a major upgrade gets a fresh one.
TOOLBOX_NAME="${TOOLBOX_NAME:-glass-build-f${FEDORA_RELEASE}}"

# Where upstream sources are cloned.
SRC_DIR="${SRC_DIR:-$HOME/src}"

# Glass KWin effect (liquid-glass blur/refraction).
GLASS_REPO="${GLASS_REPO:-https://github.com/4v3ngR/kwin-effects-glass}"
GLASS_REF="${GLASS_REF:-origin/HEAD}"   # a tag/commit to pin, or origin/HEAD for latest
GLASS_DIR="$SRC_DIR/kwin-effects-glass"
GLASS_RPM="$GLASS_DIR/build/kwin-glass.rpm"

# MacTahoe themes by vinceliuice.
MACTAHOE_REPOS=(MacTahoe-kde MacTahoe-icon-theme MacTahoe-gtk-theme)

# Dark or Light.
THEME_VARIANT="${THEME_VARIANT:-Dark}"

# Flathub's Kvantum extension branch used as the template when building for newer runtimes.
KVANTUM_BASE_BRANCH="${KVANTUM_BASE_BRANCH:-6.10}"

# Flatpak apps to leave on Fedora's runtime when migrating KDE apps to Flathub.
MIGRATE_EXCLUDE="${MIGRATE_EXCLUDE:-com.obsproject.Studio}"

# Where turn-off.sh keeps your MacTahoe panel layout so turn-on.sh can restore it.
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/kinoite-liquid-glass"
PANEL_LAYOUT="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
PANEL_SETTINGS="$HOME/.config/plasmashellrc"

info() { printf '\033[1;34m::\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m ✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m !\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m ✗\033[0m %s\n' "$*" >&2; exit 1; }

require_host() {
  if [[ -f /run/.containerenv || -f /run/.toolboxenv ]]; then
    die "Run this on the host, not inside a toolbox."
  fi
  command -v rpm-ostree >/dev/null || die "rpm-ostree not found. These scripts are for Fedora Kinoite."
}

# KWin version-release running on the host, e.g. 6.8.3-2.fc44
host_kwin_vr() { rpm -q --qf '%{VERSION}-%{RELEASE}' kwin; }

# RPM release tag recording which KWin the Glass package was built for, e.g. 1.kwin6.8.3.2.fc44
glass_release_for() { printf '1.kwin%s' "${1//-/.}"; }

# Release tag of the Glass package in the running system, or "none".
glass_installed_release() {
  if rpm -q kwin-glass >/dev/null 2>&1; then
    rpm -q --qf '%{RELEASE}' kwin-glass
  else
    echo none
  fi
}

ensure_toolbox() {
  if ! podman container exists "$TOOLBOX_NAME" 2>/dev/null; then
    info "Creating toolbox $TOOLBOX_NAME (Fedora $FEDORA_RELEASE)"
    toolbox --assumeyes create --release "$FEDORA_RELEASE" "$TOOLBOX_NAME"
  fi
}

# Run a command inside the build toolbox (it shares your home folder).
tb() { toolbox run -c "$TOOLBOX_NAME" "$@"; }

# Same, but capture output cleanly (toolbox may add carriage returns).
tb_out() { tb "$@" 2>/dev/null | tr -d '\r'; }

# Clone a repo, or update an existing clone, using git from the toolbox.
clone_or_update() {
  local url="$1" dir="$2" ref="${3:-origin/HEAD}"
  if [[ -d "$dir/.git" ]]; then
    tb git -C "$dir" fetch --tags --quiet origin
  else
    tb git clone --quiet "$url" "$dir"
  fi
  tb git -C "$dir" checkout --quiet --detach "$ref"
}

# Swap in a saved panel layout: restore_layout <appletsrc> [plasmashellrc]
# Plasma has to be stopped while the files are replaced, or it writes its old layout back on exit.
restore_layout() {
  local layout="$1" settings="${2:-}"
  [[ -f "$layout" ]] || die "Layout file not found: $layout"
  if systemctl --user is-active --quiet plasma-plasmashell; then
    systemctl --user stop plasma-plasmashell
    cp "$layout" "$PANEL_LAYOUT"
    [[ -n "$settings" && -f "$settings" ]] && cp "$settings" "$PANEL_SETTINGS"
    systemctl --user start plasma-plasmashell
  else
    kquitapp6 plasmashell || true
    cp "$layout" "$PANEL_LAYOUT"
    [[ -n "$settings" && -f "$settings" ]] && cp "$settings" "$PANEL_SETTINGS"
    kstart plasmashell >/dev/null 2>&1
  fi
}

notify() {
  local title="$1" body="$2"
  if command -v notify-send >/dev/null; then
    notify-send --app-name="Liquid Glass" --icon=dialog-warning "$title" "$body"
  else
    gdbus call --session --dest org.freedesktop.Notifications \
      --object-path /org/freedesktop/Notifications \
      --method org.freedesktop.Notifications.Notify \
      "Liquid Glass" 0 "dialog-warning" "$title" "$body" "[]" "{}" 0 >/dev/null
  fi
}
