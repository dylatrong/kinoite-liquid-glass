#!/usr/bin/env bash
# Switch back to a stock KDE look WITHOUT removing anything, so turn-on.sh can bring it all back.
#
#   ./scripts/turn-off.sh                                   Breeze Dark, keeps the MacTahoe panels
#   ./scripts/turn-off.sh --restore-layout ~/old.appletsrc  also put back an older panel layout
#
# Kept as-is: theme files, the layered Glass and Kvantum packages, Kvantum Flatpak extensions,
# and your Glass/Kvantum settings. Optional: RESTORE_LNF=org.kde.breeze.desktop for Breeze Light.
source "$(dirname "$(readlink -f "$0")")/lib.sh"
require_host

OLD_LAYOUT=""
while (( $# )); do
  case "$1" in
    --restore-layout) OLD_LAYOUT="${2:-}"; [[ -n "$OLD_LAYOUT" ]] || die "--restore-layout needs a file"; shift ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
  shift
done
[[ -z "$OLD_LAYOUT" || -f "$OLD_LAYOUT" ]] || die "Layout file not found: $OLD_LAYOUT"

LNF="${RESTORE_LNF:-org.kde.breezedark.desktop}"

info "Saving your current panel layout for turn-on.sh"
mkdir -p "$STATE_DIR"
cp "$PANEL_LAYOUT" "$STATE_DIR/panels.appletsrc"
[[ -f "$PANEL_SETTINGS" ]] && cp "$PANEL_SETTINGS" "$STATE_DIR/plasmashellrc"
ok "Saved to $STATE_DIR"

info "Applying $LNF"
plasma-apply-lookandfeel --apply "$LNF"

info "Switching from Glass back to KWin's normal blur"
kwriteconfig6 --file kwinrc --group Plugins --key glassEnabled false
kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true
kwriteconfig6 --file kwinrc --group Plugins --key translucencyEnabled --delete
dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure || true

info "Switching GTK apps back to Breeze"
gsettings set org.gnome.desktop.interface gtk-theme Breeze
if [[ "$LNF" == *dark* ]]; then
  gsettings set org.gnome.desktop.interface color-scheme prefer-dark
else
  gsettings set org.gnome.desktop.interface color-scheme default
fi

info "Stopping Flatpaks from forcing MacTahoe and Kvantum"
flatpak override --user --unset-env=GTK_THEME --unset-env=QT_STYLE_OVERRIDE

"$(dirname "$(readlink -f "$0")")/enable-update-check.sh" --disable

if [[ -n "$OLD_LAYOUT" ]]; then
  info "Restoring panel layout from $OLD_LAYOUT"
  restore_layout "$OLD_LAYOUT"
fi

ok "Off. Log out and back in so every app picks up the change."
echo "   Bring it all back with: ./scripts/turn-on.sh"
