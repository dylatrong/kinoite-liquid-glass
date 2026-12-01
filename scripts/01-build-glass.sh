#!/usr/bin/env bash
# Build the Glass KWin effect as an RPM inside a toolbox, against the exact KWin you're running.
# Nothing on the host changes; the result is $GLASS_RPM, ready for 03-install.sh.
source "$(dirname "$(readlink -f "$0")")/lib.sh"
require_host

KWIN_VR="$(host_kwin_vr)"
RELEASE="$(glass_release_for "$KWIN_VR")"
info "Host KWin is $KWIN_VR"

ensure_toolbox

BUILD_DEPS=(
  git cmake extra-cmake-modules gcc-c++ gettext rpm-build
  kdecoration-devel plasma-workspace-devel libplasma-devel
  qt6-qtbase-devel qt6-qtbase-private-devel qt6-qtdeclarative-devel
  kf6-ki18n-devel kf6-kguiaddons-devel kf6-kcmutils-devel kf6-kconfigwidgets-devel
  kf6-kwindowsystem-devel kf6-knotifications-devel kf6-kio-devel kf6-kcrash-devel
  kf6-kglobalaccel-devel kf6-kdeclarative-devel
  libepoxy-devel wayland-devel libdrm-devel vulkan-headers
)

info "Installing build dependencies in $TOOLBOX_NAME"
tb sudo dnf -y --refresh install "${BUILD_DEPS[@]}"

# kwin-devel must match the host's KWin exactly, or the effect won't load.
tb_kwin() { tb_out rpm -q --qf '%{VERSION}-%{RELEASE}' kwin-devel || true; }
if [[ "$(tb_kwin)" != "$KWIN_VR" ]]; then
  tb sudo dnf -y install "kwin-devel-$KWIN_VR" \
    || tb sudo dnf -y upgrade "kwin-devel-$KWIN_VR" \
    || tb sudo dnf -y downgrade "kwin-devel-$KWIN_VR" \
    || true
fi
if [[ "$(tb_kwin)" != "$KWIN_VR" ]]; then
  die "Couldn't get kwin-devel-$KWIN_VR in the toolbox (it has '$(tb_kwin)').
   Your system is probably behind Fedora's repos. Run 'sudo rpm-ostree upgrade', reboot, and try again."
fi
ok "kwin-devel matches ($KWIN_VR)"

mkdir -p "$SRC_DIR"
info "Fetching Glass ($GLASS_REF)"
clone_or_update "$GLASS_REPO" "$GLASS_DIR" "$GLASS_REF"

info "Building Glass (takes a few minutes)"
# shellcheck disable=SC2016  # expanded inside the toolbox, not here
tb bash -c '
  set -e
  cd "$1"
  rm -rf build
  cmake -B build -DCMAKE_INSTALL_PREFIX=/usr -DCPACK_RPM_PACKAGE_RELEASE="$2"
  cmake --build build -j"$(nproc)"
  cd build && cpack -G RPM
' _ "$GLASS_DIR" "$RELEASE"

[[ -f "$GLASS_RPM" ]] || die "The build didn't produce $GLASS_RPM."
if ! rpm -qlp "$GLASS_RPM" 2>/dev/null | grep -q '/kwin/effects/plugins/.*\.so$'; then
  die "The RPM has no KWin effect inside — KWin's development files weren't found during the build."
fi
ok "Built $(rpm -qp "$GLASS_RPM" 2>/dev/null)"
echo "   Next: ./scripts/03-install.sh"
