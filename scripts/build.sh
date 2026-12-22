#!/bin/bash
# Build WrtMax with the ImmortalWrt ImageBuilder (x86_64 Linux).
# Usage: scripts/build.sh [profile]
set -euo pipefail

VERSION="${VERSION:-24.10.7}"
PROFILE="${1:-dongwon_dw02-412h-128m}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/work"
NAME="immortalwrt-imagebuilder-${VERSION}-ath79-nand.Linux-x86_64"
BASE="https://downloads.immortalwrt.org/releases/${VERSION}/targets/ath79/nand"

mkdir -p "$WORK" "$ROOT/output"
cd "$WORK"
if [ ! -d "$NAME" ]; then
	curl -fL --retry 5 -o "$NAME.tar.zst" "$BASE/$NAME.tar.zst"
	curl -fL --retry 5 -o sha256sums "$BASE/sha256sums"
	grep -F " *$NAME.tar.zst" sha256sums | sha256sum -c -
	tar --zstd -xf "$NAME.tar.zst"
fi

# Overlay = files/ plus the Quick Setup app (single source in package/)
rm -rf overlay && cp -a "$ROOT/files" overlay
APP="$ROOT/package/luci-app-quicksetup"
cp -a "$APP/root/." overlay/
mkdir -p overlay/www && cp -a "$APP/htdocs/." overlay/www/
# Uploading through the GitHub web page drops the executable bit, so set it here
chmod 0755 overlay/etc/init.d/* overlay/etc/uci-defaults/* overlay/usr/libexec/wrtmax-* overlay/usr/libexec/rpcd/*

PACKAGES="luci luci-ssl-openssl uhttpd uhttpd-mod-ubus rpcd-mod-iwinfo openssl-util \
 luci-theme-argon luci-app-argon-config luci-app-uhttpd default-settings \
 watchcat luci-app-watchcat tcpdump iperf3 iwinfo mtr-nojson ethtool htop curl ca-bundle \
 -default-settings-chn -luci-i18n-base-zh-cn -luci-i18n-firewall-zh-cn -luci-i18n-package-manager-zh-cn"

cd "$NAME"
make image PROFILE="$PROFILE" PACKAGES="$PACKAGES" FILES="$WORK/overlay" DISABLED_SERVICES="dropbear dnsmasq odhcpd"

OUT="bin/targets/ath79/nand"
cp "$OUT"/*"$PROFILE"* "$ROOT/output/"
cp "$OUT"/*.manifest "$OUT"/sha256sums "$ROOT/output/"

# Fail the build if a Chinese pack slipped in or something required is missing
M=$(ls "$ROOT"/output/*.manifest | head -1)
if grep -E 'zh-cn|default-settings-chn' "$M"; then echo "Chinese packages present" >&2; exit 1; fi
for p in luci-theme-argon luci-app-argon-config luci-app-watchcat tcpdump mtr-nojson; do
	grep -q "^$p " "$M" || { echo "Missing package: $p" >&2; exit 1; }
done
echo "Images are in $ROOT/output"
