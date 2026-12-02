#!/usr/bin/env bash
# Bring the liquid-glass setup back after turn-off.sh, including the panel layout it saved.
#
#   ./scripts/turn-on.sh          dark (default)
#   ./scripts/turn-on.sh --light  light
source "$(dirname "$(readlink -f "$0")")/lib.sh"
require_host

here="$(dirname "$(readlink -f "$0")")"
variant_flag=()
for arg in "$@"; do
  case "$arg" in
    --light|--dark) variant_flag=("$arg") ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) die "Unknown option: $arg" ;;
  esac
done

if [[ -f "$STATE_DIR/panels.appletsrc" ]]; then
  info "Restoring the panel layout saved by turn-off.sh"
  restore_layout "$STATE_DIR/panels.appletsrc" "$STATE_DIR/plasmashellrc"
else
  warn "No saved panel layout found; keeping your current panels"
  warn "(use ./scripts/04-apply.sh --reset-layout for MacTahoe's default top bar and dock)"
fi

"$here/04-apply.sh" "${variant_flag[@]}"
"$here/05-flatpaks.sh" "${variant_flag[@]}"
"$here/enable-update-check.sh"

# Tells you if KWin was updated while the effect was off and Glass needs a rebuild.
"$here/check-glass.sh" || true

ok "On. Log out and back in so every app picks up the change."
