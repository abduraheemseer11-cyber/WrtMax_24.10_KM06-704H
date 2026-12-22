#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/work/openwrt"
OUT="$ROOT/output"
JOBS="${JOBS:-$(nproc)}"
SOURCE_URL="https://github.com/openwrt/openwrt.git"
DEVICE_PATCH_URL="https://github.com/openwrt/openwrt/pull/27519.patch"

mkdir -p "$OUT" "$ROOT/work"
if [[ ! -d "$WORK/.git" ]]; then
  git clone --depth 1 "$SOURCE_URL" "$WORK"
else
  git -C "$WORK" fetch --depth 1 origin main
  git -C "$WORK" reset --hard FETCH_HEAD
fi
cd "$WORK"

# KM06-704H support is currently supplied by the dedicated upstream PR.
# It is intentionally applied as a patch; never substitute another device profile.
curl -fL --retry 4 "$DEVICE_PATCH_URL" -o "$ROOT/work/km06-704h-support.patch"
git apply --check "$ROOT/work/km06-704h-support.patch"
git apply "$ROOT/work/km06-704h-support.patch"

# Add WrtMax's LuCI app and first-boot overlay to the OpenWrt source tree.
rm -rf package/wrtmax-luci-app
cp -a "$ROOT/package/luci-app-quicksetup" package/wrtmax-luci-app
cp -a "$ROOT/files/." .

./scripts/feeds update -a
./scripts/feeds install -a

cat > .config <<'CONFIG'
CONFIG_TARGET_ramips=y
CONFIG_TARGET_ramips_mt7621=y
CONFIG_TARGET_ramips_mt7621_DEVICE_kt_km06-704h=y
CONFIG_PACKAGE_luci=y
CONFIG_PACKAGE_luci-ssl-openssl=y
CONFIG_PACKAGE_luci-theme-argon=y
CONFIG_PACKAGE_luci-app-argon-config=y
CONFIG_PACKAGE_luci-app-uhttpd=y
CONFIG_PACKAGE_rpcd-mod-iwinfo=y
CONFIG_PACKAGE_kmod-mt7615-firmware=y
CONFIG_PACKAGE_luci-app-quicksetup=m
CONFIG_PACKAGE_luci-i18n-base-en=y
# CONFIG_PACKAGE_luci-i18n-base-zh-cn is not set
# CONFIG_PACKAGE_default-settings-chn is not set
CONFIG_PACKAGE_dropbear=y
CONFIG_PACKAGE_dnsmasq=y
CONFIG_PACKAGE_odhcpd-ipv6only=y
CONFIG_PACKAGE_uhttpd=y
CONFIG_PACKAGE_uhttpd-mod-ubus=y
CONFIG_PACKAGE_openssl-util=y
CONFIG_PACKAGE_curl=y
CONFIG_PACKAGE_ca-bundle=y
CONFIG_TARGET_ROOTFS_INITRAMFS=n
CONFIG
make defconfig
make download -j"$JOBS"
make -j"$JOBS" V=s

mkdir -p "$OUT"
find bin/targets/ramips/mt7621 -maxdepth 1 -type f \( -name '*kt-km06-704h*' -o -name '*KM06-704H*' -o -name '*.manifest' -o -name 'sha256sums' \) -exec cp -v {} "$OUT/" \;
if ! compgen -G "$OUT/*km06-704h*" >/dev/null && ! compgen -G "$OUT/*KM06-704H*" >/dev/null; then
  echo 'ERROR: Build completed but no KM06-704H image was found.' >&2
  exit 1
fi
(cd "$OUT" && sha256sum * > SHA256SUMS.local)
printf 'Build artifacts copied to %s\n' "$OUT"
