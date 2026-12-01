#!/usr/bin/env bash
# Layer the Glass RPM (and Kvantum, the first time) onto the system image.
# If an older Glass build is already layered, it is swapped for the new one.
# Changes take effect after a reboot.
source "$(dirname "$(readlink -f "$0")")/lib.sh"
require_host

[[ -f "$GLASS_RPM" ]] || die "No Glass build found. Run ./scripts/01-build-glass.sh first."

if rpm -q kwin-glass >/dev/null 2>&1; then
  old="$(rpm -q kwin-glass)"
  info "Removing the currently layered $old"
  # Locally built packages are tracked by full name-version-release.arch; fall back to the bare name.
  sudo rpm-ostree uninstall "$old" || sudo rpm-ostree uninstall kwin-glass
fi

pkgs=("$GLASS_RPM")
rpm -q kvantum >/dev/null 2>&1 || pkgs+=(kvantum)

info "Layering: ${pkgs[*]}"
sudo rpm-ostree install "${pkgs[@]}"

ok "Done. Reboot to use it:  systemctl reboot"
echo "   After the first install, run ./scripts/04-apply.sh once you're logged back in."
