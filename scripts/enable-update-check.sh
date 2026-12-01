#!/usr/bin/env bash
# Add a login item that warns you when a system update leaves Glass out of date.
#   ./scripts/enable-update-check.sh            enable
#   ./scripts/enable-update-check.sh --disable  remove it
source "$(dirname "$(readlink -f "$0")")/lib.sh"

entry="$HOME/.config/autostart/liquid-glass-check.desktop"

if [[ "${1:-}" == "--disable" ]]; then
  rm -f "$entry"
  ok "Login check removed"
  exit 0
fi

mkdir -p "$(dirname "$entry")"
cat > "$entry" <<EOF
[Desktop Entry]
Type=Application
Name=Liquid Glass update check
Comment=Warns when a system update means the Glass KWin effect needs rebuilding
Exec=$(dirname "$(readlink -f "$0")")/check-glass.sh --notify
NoDisplay=true
X-KDE-autostart-phase=2
EOF
ok "Login check enabled ($entry)"
echo "   It uses this folder's path, so re-run this if you move the repo."
