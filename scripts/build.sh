#!/usr/bin/env bash
# Safe, fail-closed ImageBuilder entry point for KT KM06-704H.
# This script intentionally refuses to build until an exact device profile exists.
set -Eeuo pipefail

VERSION="${VERSION:-24.10.6}"
TARGET="ramips"
SUBTARGET="mt7621"
PROFILE="${1:-kt_km06-704h}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/work"
OUT="$ROOT/output"
NAME="immortalwrt-imagebuilder-${VERSION}-${TARGET}-${SUBTARGET}.Linux-x86_64"
BASE="https://downloads.immortalwrt.org/releases/${VERSION}/targets/${TARGET}/${SUBTARGET}"

if [[ "$PROFILE" != "kt_km06-704h" ]]; then
  echo "ERROR: only the exact KT KM06-704H profile is accepted; refusing generic MT7621 profiles." >&2
  exit 2
fi

mkdir -p "$WORK" "$OUT"
cd "$WORK"
if [[ ! -d "$NAME" ]]; then
  curl -fL --retry 5 -o "$NAME.tar.zst" "$BASE/$NAME.tar.zst"
  curl -fL --retry 5 -o sha256sums "$BASE/sha256sums"
  grep -F " *$NAME.tar.zst" sha256sums | sha256sum -c -
  tar --zstd -xf "$NAME.tar.zst"
fi

cd "$NAME"
INFO="$(make info 2>&1)" || { printf '%s\n' "$INFO"; exit 1; }
if ! grep -Fq "$PROFILE" <<<"$INFO"; then
  cat >&2 <<MSG
BLOCKED: ImmortalWrt ${VERSION} ImageBuilder does not advertise profile '${PROFILE}'.
No firmware image was built. Do NOT substitute another MT7621 profile: flash layout,
GPIOs, Ethernet switch mapping, Wi-Fi calibration and image format are board-specific.

Next step: add a verified DTS/image definition for KM06-704H to an ImmortalWrt source
build, then use its exact generated profile here. See device-support/README.md.
MSG
  exit 3
fi

# The board definition must supply its own network/switch configuration. The overlay
# deliberately does not guess Ethernet ports or NAND partition layout.
OVERLAY="$WORK/overlay"
rm -rf "$OVERLAY"
cp -a "$ROOT/files" "$OVERLAY"
APP="$ROOT/package/luci-app-quicksetup"
cp -a "$APP/root/." "$OVERLAY/"
mkdir -p "$OVERLAY/www"
cp -a "$APP/htdocs/." "$OVERLAY/www/"
find "$OVERLAY" -type f \( -path '*/etc/uci-defaults/*' -o -path '*/etc/init.d/*' -o -path '*/usr/libexec/*' \) -exec chmod 0755 {} +

PACKAGES="luci luci-ssl-openssl uhttpd uhttpd-mod-ubus rpcd-mod-iwinfo openssl-util \
 luci-theme-argon luci-app-argon-config luci-app-uhttpd watchcat luci-app-watchcat \
 tcpdump iperf3 iwinfo mtr-nojson ethtool htop curl ca-bundle \
 kmod-mt7615e kmod-mt7615-firmware \
 -luci-i18n-base-zh-cn -luci-i18n-firewall-zh-cn -luci-i18n-package-manager-zh-cn"

make image PROFILE="$PROFILE" PACKAGES="$PACKAGES" FILES="$OVERLAY"

IMAGE_DIR="bin/targets/${TARGET}/${SUBTARGET}"
mkdir -p "$OUT"
cp "$IMAGE_DIR"/*"$PROFILE"* "$OUT/"
cp "$IMAGE_DIR"/*.manifest "$IMAGE_DIR"/sha256sums "$OUT/" 2>/dev/null || true
printf 'Images are in %s\n' "$OUT"
