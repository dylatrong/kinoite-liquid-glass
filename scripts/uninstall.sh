#!/usr/bin/env bash
# Undo everything: back to Breeze Dark, stock blur, no layered packages, no MacTahoe files.
#
#   ./scripts/uninstall.sh                         standard undo (asks before each section)
#   ./scripts/uninstall.sh --reset-flatpak-overrides  also clear ALL global user Flatpak overrides
#   ./scripts/uninstall.sh --keep-kvantum          leave the kvantum package layered
#
# Takes full effect after a reboot (for the layered packages) and a log-out.
source "$(dirname "$(readlink -f "$0")")/lib.sh"
require_host

RESET_OVERRIDES=0
KEEP_KVANTUM=0
for arg in "$@"; do
  case "$arg" in
    --reset-flatpak-overrides) RESET_OVERRIDES=1 ;;
    --keep-kvantum) KEEP_KVANTUM=1 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) die "Unknown option: $arg" ;;
  esac
done

confirm() { read -r -p "$1 [y/N] " reply; [[ "$reply" =~ ^[Yy] ]]; }

if confirm "Switch back to Breeze Dark and KWin's normal blur?"; then
  plasma-apply-lookandfeel --apply org.kde.breezedark.desktop
  kwriteconfig6 --file kwinrc --group Plugins --key glassEnabled false
  kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled --delete
  kwriteconfig6 --file kwinrc --group Plugins --key translucencyEnabled --delete
  kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
  gsettings reset org.gnome.desktop.interface gtk-theme
  gsettings reset org.gnome.desktop.interface color-scheme
  ok "Appearance reset"
fi

if confirm "Remove the MacTahoe theme files from your home folder?"; then
  rm -rf \
    "$HOME"/.local/share/plasma/look-and-feel/com.github.vinceliuice.MacTahoe-* \
    "$HOME"/.local/share/plasma/desktoptheme/MacTahoe-* \
    "$HOME"/.local/share/plasma/layout-templates/org.github.desktop.MacOS* \
    "$HOME"/.local/share/color-schemes/MacTahoe*.colors \
    "$HOME"/.local/share/aurorae/themes/MacTahoe-* \
    "$HOME"/.local/share/wallpapers/MacTahoe* \
    "$HOME"/.local/share/icons/MacTahoe* \
    "$HOME"/.config/Kvantum/MacTahoe \
    "$HOME"/.themes/MacTahoe*
  ok "Theme files removed"
fi

if confirm "Remove Kvantum builds you made for Flatpak runtimes (user installation)?"; then
  mapfile -t built < <(flatpak list --user --runtime --columns=application,branch \
    | awk '$1 == "org.kde.KStyle.Kvantum" {print $2}')
  for branch in "${built[@]}"; do
    flatpak uninstall --user -y --noninteractive "org.kde.KStyle.Kvantum//$branch"
  done
  ok "Removed ${#built[@]} user-built Kvantum extension(s)"
fi

if (( RESET_OVERRIDES )); then
  if confirm "This clears ALL global user Flatpak overrides, including any you set yourself. Continue?"; then
    flatpak override --user --reset
    ok "Flatpak overrides cleared"
  fi
else
  warn "Flatpak overrides were left in place. Remove them by hand with 'flatpak override --user --show',"
  warn "or re-run with --reset-flatpak-overrides to clear all global user overrides."
fi

"$(dirname "$(readlink -f "$0")")/enable-update-check.sh" --disable

pkgs=()
rpm -q kwin-glass >/dev/null 2>&1 && pkgs+=("$(rpm -q kwin-glass)")
(( KEEP_KVANTUM )) || { rpm -q kvantum >/dev/null 2>&1 && pkgs+=(kvantum); }
if (( ${#pkgs[@]} )) && confirm "Remove layered packages (${pkgs[*]})?"; then
  sudo rpm-ostree uninstall "${pkgs[@]}" \
    || sudo rpm-ostree uninstall "${pkgs[@]/#kwin-glass-*/kwin-glass}"
  ok "Packages removed from the next boot. Reboot to finish:  systemctl reboot"
fi

echo "   Your old panel layout backups (if any) are in ~/plasma-layout-backup-*.appletsrc"
