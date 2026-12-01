#!/usr/bin/env bash
# Check whether the installed Glass build matches the running KWin.
# Prints the result; with --notify (used at login), shows a desktop notification only when a rebuild is needed.
source "$(dirname "$(readlink -f "$0")")/lib.sh"

kwin_vr="$(host_kwin_vr)"
expected="$(glass_release_for "$kwin_vr")"
current="$(glass_installed_release)"
here="$(dirname "$(readlink -f "$0")")"

if [[ "$current" == "$expected" ]]; then
  [[ "${1:-}" == "--notify" ]] || ok "Glass matches KWin $kwin_vr"
  exit 0
fi

if [[ "$current" == none ]]; then
  msg="Glass isn't installed in the running system."
elif [[ "$current" != *kwin* ]]; then
  msg="Glass was built without a KWin version tag (e.g. by hand), so it can't be checked. Rebuild it once with these scripts to turn on tracking."
else
  msg="KWin is now $kwin_vr, but Glass was built for a different version, so the glass effect may be off."
fi

if [[ "${1:-}" == "--notify" ]]; then
  sleep 20   # give the notification service time to start after login
  notify "Glass effect needs a rebuild" "$msg Run: $here/rebuild-glass.sh"
else
  warn "$msg"
  echo "   Fix: $here/rebuild-glass.sh, then reboot."
fi
exit 1
