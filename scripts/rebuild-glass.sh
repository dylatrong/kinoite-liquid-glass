#!/usr/bin/env bash
# Rebuild Glass for the KWin you're running now and swap it into the system image.
# Run this after booting into a system update that changed KWin (check-glass.sh tells you when).
#
#   ./scripts/rebuild-glass.sh          only rebuilds if KWin changed
#   ./scripts/rebuild-glass.sh --force  rebuild anyway (e.g. to pick up a newer Glass)
source "$(dirname "$(readlink -f "$0")")/lib.sh"
require_host

here="$(dirname "$(readlink -f "$0")")"
expected="$(glass_release_for "$(host_kwin_vr)")"
current="$(glass_installed_release)"

if [[ "$current" == "$expected" && "${1:-}" != "--force" ]]; then
  ok "Glass is already built for KWin $(host_kwin_vr). Nothing to do (use --force to rebuild anyway)."
  exit 0
fi

if rpm-ostree status --json 2>/dev/null | grep -q '"staged" *: *true'; then
  warn "An update is already staged for the next boot. Glass is built for the KWin you're running now,"
  warn "so if that update changes KWin you'll need to rebuild again after rebooting."
fi

"$here/01-build-glass.sh"
"$here/03-install.sh"
