#!/usr/bin/env bash
# Apply the MacTahoe look and turn on the Glass effect. Run after rebooting into the layered image.
#
#   ./scripts/04-apply.sh                 dark theme, keeps your panels
#   ./scripts/04-apply.sh --light         light theme
#   ./scripts/04-apply.sh --reset-layout  also replace your panels with MacTahoe's top bar + dock
#
# Optional: DOCK_HIDING=none|autohide|dodgewindows|windowsbelow sets the dock's visibility.
source "$(dirname "$(readlink -f "$0")")/lib.sh"
require_host

RESET_LAYOUT=0
for arg in "$@"; do
  case "$arg" in
    --light) THEME_VARIANT=Light ;;
    --dark) THEME_VARIANT=Dark ;;
    --reset-layout) RESET_LAYOUT=1 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) die "Unknown option: $arg" ;;
  esac
done

rpm -q kwin-glass >/dev/null 2>&1 || die "kwin-glass isn't installed in the running system. Run 03-install.sh and reboot first."
rpm -q kvantum >/dev/null 2>&1 || die "kvantum isn't installed in the running system. Run 03-install.sh and reboot first."

LNF="com.github.vinceliuice.MacTahoe-$THEME_VARIANT"
[[ -d "$HOME/.local/share/plasma/look-and-feel/$LNF" ]] || die "MacTahoe isn't installed. Run ./scripts/02-install-themes.sh first."

if [[ "$THEME_VARIANT" == Dark ]]; then
  KVANTUM_THEME=MacTahoeDark; COLOR_SCHEME=prefer-dark
else
  KVANTUM_THEME=MacTahoe; COLOR_SCHEME=default
fi

if (( RESET_LAYOUT )); then
  backup="$HOME/plasma-layout-backup-$(date +%Y%m%d-%H%M%S).appletsrc"
  cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$backup"
  ok "Backed up your current panel layout to $backup"
  info "Applying MacTahoe-$THEME_VARIANT with its panel layout"
  plasma-apply-lookandfeel --apply "$LNF" --resetLayout
else
  info "Applying MacTahoe-$THEME_VARIANT"
  plasma-apply-lookandfeel --apply "$LNF"
fi

info "Setting Kvantum theme to $KVANTUM_THEME"
kvantummanager --set "$KVANTUM_THEME"

info "Swapping KWin's blur for Glass"
kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled false
kwriteconfig6 --file kwinrc --group Plugins --key translucencyEnabled false
kwriteconfig6 --file kwinrc --group Plugins --key glassEnabled true

info "Setting GTK theme"
gsettings set org.gnome.desktop.interface gtk-theme "MacTahoe-$THEME_VARIANT"
gsettings set org.gnome.desktop.interface color-scheme "$COLOR_SCHEME"

if [[ -n "${DOCK_HIDING:-}" ]]; then
  info "Setting dock visibility to $DOCK_HIDING"
  dbus-send --session --type=method_call --dest=org.kde.plasmashell /PlasmaShell \
    org.kde.PlasmaShell.evaluateScript \
    "string:panels().forEach(function (p) { if (p.location == \"bottom\") p.hiding = \"$DOCK_HIDING\"; })"
fi

ok "Done. Log out and back in so every app picks up the new style."
echo "   Then fine-tune in: systemsettings kcm_kwin_effects  (Glass settings, Magic Lamp)"
