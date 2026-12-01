#!/usr/bin/env bash
# Install the MacTahoe KDE, icon, cursor and GTK themes into your home folder.
# The installers run inside the toolbox because the GTK one needs sassc, which Kinoite doesn't ship.
source "$(dirname "$(readlink -f "$0")")/lib.sh"
require_host
ensure_toolbox

info "Installing theme build tools in $TOOLBOX_NAME"
tb sudo dnf -y install git sassc glib2-devel libxml2

mkdir -p "$SRC_DIR"
for repo in "${MACTAHOE_REPOS[@]}"; do
  info "Fetching $repo"
  clone_or_update "https://github.com/vinceliuice/$repo" "$SRC_DIR/$repo"
done

info "Installing MacTahoe KDE theme (global theme, Plasma style, colors, Kvantum, window decorations)"
tb "$SRC_DIR/MacTahoe-kde/install.sh"

info "Installing MacTahoe icons and cursors"
tb "$SRC_DIR/MacTahoe-icon-theme/install.sh"
tb "$SRC_DIR/MacTahoe-icon-theme/cursors/install.sh"

info "Installing MacTahoe GTK theme"
tb "$SRC_DIR/MacTahoe-gtk-theme/install.sh"

ok "Themes installed under ~/.local/share, ~/.config/Kvantum and ~/.themes"
