#!/usr/bin/env bash
# Make Flatpak apps follow the theme.
#
#   ./scripts/05-flatpaks.sh                      overrides + Kvantum for every KDE runtime you use
#   ./scripts/05-flatpaks.sh --migrate-fedora-kde also move KDE apps from Fedora's Flatpak runtime
#                                                 to their Flathub builds (same app IDs, settings kept)
#   ./scripts/05-flatpaks.sh --no-build           don't build Kvantum for runtimes Flathub doesn't cover
#
# Safe to re-run any time, e.g. after Flathub moves apps to a new KDE runtime.
source "$(dirname "$(readlink -f "$0")")/lib.sh"
require_host

MIGRATE=0
BUILD=1
for arg in "$@"; do
  case "$arg" in
    --migrate-fedora-kde) MIGRATE=1 ;;
    --no-build) BUILD=0 ;;
    --light) THEME_VARIANT=Light ;;
    --dark) THEME_VARIANT=Dark ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) die "Unknown option: $arg" ;;
  esac
done

# 1. Let every Flatpak see the GTK theme, Kvantum settings and KDE colors.
info "Setting global Flatpak overrides"
flatpak override --user \
  --filesystem=xdg-config/gtk-3.0:ro --filesystem=xdg-config/gtk-4.0:ro \
  --filesystem=~/.themes:ro --env=GTK_THEME="MacTahoe-$THEME_VARIANT" \
  --filesystem=xdg-config/Kvantum:ro --filesystem=xdg-config/kdeglobals:ro \
  --env=QT_STYLE_OVERRIDE=kvantum
ok "Overrides set"

# 2. Optionally move KDE apps off Fedora's runtime, which Kvantum can't plug into.
if (( MIGRATE )); then
  mapfile -t fedora_kde < <(
    flatpak list --app --columns=application,runtime \
      | awk '$2 ~ /^org\.fedoraproject\.KDE6Platform\// {print $1}' \
      | grep -vxF -f <(tr ' ' '\n' <<<"$MIGRATE_EXCLUDE") || true
  )
  if (( ${#fedora_kde[@]} == 0 )); then
    ok "No KDE apps on Fedora's runtime to migrate"
  fi
  for app in "${fedora_kde[@]}"; do
    info "Moving $app to Flathub"
    # Uninstalling keeps the app's data in ~/.var/app. Flatpak can refuse a direct
    # --reinstall when Fedora's build is newer ("Update is older than current version").
    flatpak uninstall -y --noninteractive "$app"
    if flatpak install -y --noninteractive flathub "$app"; then
      ok "$app"
    else
      warn "$app isn't installable from Flathub — putting Fedora's version back"
      flatpak install -y --noninteractive fedora "$app" || warn "Couldn't restore $app; reinstall it manually"
    fi
  done
fi

# 3. Kvantum for each KDE runtime branch in use.
build_kvantum() {
  local branch="$1" dir="$SRC_DIR/kvantum-flatpak-$1"
  local base="https://raw.githubusercontent.com/flathub/org.kde.KStyle.Kvantum/branch/$KVANTUM_BASE_BRANCH"
  info "Building Kvantum for KDE runtime $branch (based on Flathub's $KVANTUM_BASE_BRANCH recipe)"
  flatpak install -y --noninteractive flathub org.flatpak.Builder "org.kde.Sdk//$branch"
  mkdir -p "$dir"
  curl -fsSL "$base/org.kde.KStyle.Kvantum.json" -o "$dir/org.kde.KStyle.Kvantum.json"
  curl -fsSL "$base/org.kde.KStyle.Kvantum.appdata.xml" -o "$dir/org.kde.KStyle.Kvantum.appdata.xml"
  sed -i "s/\"${KVANTUM_BASE_BRANCH//./\\.}\"/\"$branch\"/g" "$dir/org.kde.KStyle.Kvantum.json"
  (cd "$dir" && flatpak run org.flatpak.Builder --user --install --force-clean "build-$branch" org.kde.KStyle.Kvantum.json)
}

mapfile -t branches < <(
  flatpak list --app --columns=runtime | awk -F/ '/^org\.kde\.Platform\// {print $3}' | sort -u
)
for branch in "${branches[@]}"; do
  if flatpak info "org.kde.KStyle.Kvantum//$branch" >/dev/null 2>&1; then
    ok "Kvantum for KDE runtime $branch is installed"
  elif flatpak install -y --noninteractive flathub "org.kde.KStyle.Kvantum//$branch" >/dev/null 2>&1; then
    ok "Installed Flathub's Kvantum for KDE runtime $branch"
  elif (( BUILD )); then
    build_kvantum "$branch" && ok "Built Kvantum for KDE runtime $branch"
  else
    warn "No Kvantum for KDE runtime $branch (Flathub has none; re-run without --no-build to build it)"
  fi
done

# Flag KDE apps still on Fedora's runtime (other than ones deliberately excluded).
mapfile -t leftover < <(
  flatpak list --app --columns=application,runtime \
    | awk '$2 ~ /^org\.fedoraproject\.KDE6Platform\// {print $1}' \
    | grep -vxF -f <(tr ' ' '\n' <<<"$MIGRATE_EXCLUDE") || true
)
if (( ${#leftover[@]} > 0 )); then
  warn "These apps use Fedora's KDE runtime, which Kvantum can't style:"
  printf '     %s\n' "${leftover[@]}"
  echo "   Re-run with --migrate-fedora-kde to move them to Flathub."
fi

ok "Done. Restart any open Flatpak apps."
