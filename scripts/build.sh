#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/work/openwrt"
OUT="$ROOT/output"
JOBS="${JOBS:-$(nproc)}"
SOURCE_URL="https://github.com/openwrt/openwrt.git"
SOURCE_BRANCH="${OPENWRT_BRANCH:-openwrt-24.10}"
DEVICE_PATCH_URL="https://github.com/openwrt/openwrt/pull/27519.patch"

# التوثيق مع GITHUB_TOKEN لرفع حد المعدل وتجنب HTTP 429
CURL_AUTH=()
if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  CURL_AUTH=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
fi

mkdir -p "$OUT" "$ROOT/work"
if [[ ! -d "$WORK/.git" ]]; then
  git clone --depth 1 -b "$SOURCE_BRANCH" "$SOURCE_URL" "$WORK"
else
  git -C "$WORK" fetch --depth 1 origin "$SOURCE_BRANCH"
  git -C "$WORK" reset --hard FETCH_HEAD
fi
cd "$WORK"

# KM06-704H support is currently supplied by the dedicated upstream PR.
# It is intentionally applied as a patch; never substitute another device profile.
PATCH_FILE="$ROOT/work/km06-704h-support.patch"
echo "Downloading device-support patch (authenticated with GITHUB_TOKEN if available)..."
if ! curl -fL --retry 5 --retry-delay 5 "${CURL_AUTH[@]}" "$DEVICE_PATCH_URL" -o "$PATCH_FILE"; then
  echo "ERROR: Could not download the device-support patch from $DEVICE_PATCH_URL" >&2
  exit 1
fi

if git apply --check "$PATCH_FILE" 2>/dev/null; then
  echo "Applying device-support patch cleanly."
  git apply "$PATCH_FILE"
else
  echo "Device-support patch does not apply cleanly on $SOURCE_BRANCH."
  echo "Dropping hunks that no longer match and applying the rest..."
  FILTERED="$ROOT/work/km06-704h-support.filtered.patch"
  if ! python3 - "$PATCH_FILE" "$FILTERED" <<'PY'
import re, sys, subprocess, tempfile, os

src, dst = sys.argv[1], sys.argv[2]
with open(src) as f:
    text = f.read()

sections = re.split(r'(?=^diff --git )', text, flags=re.M)
kept, dropped = [], []

for sec in sections:
    if not sec.strip():
        continue
    if not sec.startswith('diff --git '):
        kept.append(sec)
        continue
    m = re.match(r'^diff --git a/(\S+) b/', sec)
    path = m.group(1) if m else '<unknown>'
    with tempfile.NamedTemporaryFile('w', suffix='.patch', delete=False) as tmp:
        tmp.write(sec)
        tmp_path = tmp.name
    try:
        r = subprocess.run(['git', 'apply', '--check', tmp_path], capture_output=True)
        if r.returncode == 0:
            kept.append(sec)
            print("  + " + path, file=sys.stderr)
        else:
            dropped.append(path)
            print("  - " + path + " (hunk does not apply, skipped)", file=sys.stderr)
    finally:
        os.unlink(tmp_path)

if not kept:
    print("ERROR: no hunks could be applied.", file=sys.stderr)
    sys.exit(1)

with open(dst, 'w') as f:
    f.write(''.join(kept))

print("Kept %d section(s), dropped %d file(s)." % (len(kept), len(dropped)), file=sys.stderr)
PY
  then
    echo "ERROR: Could not filter the device-support patch." >&2
    exit 1
  fi
  if [ ! -s "$FILTERED" ]; then
    echo "ERROR: Filtered patch is empty." >&2
    exit 1
  fi
  git apply "$FILTERED"
  echo "Applied filtered device-support patch."
fi

# Sanity check: the device profile must exist after patching.
if ! grep -q 'kt_km06-704h' target/linux/ramips/image/mt7621.mk 2>/dev/null; then
  echo "ERROR: KM06-704H device profile missing from mt7621.mk after patching." >&2
  echo "Try rerunning with OPENWRT_BRANCH=main or OPENWRT_BRANCH=openwrt-24.10." >&2
  exit 1
fi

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
CONFIG_TARGET_ROOTFS_INITRAMFS=y
CONFIG
make defconfig
make download -j"$JOBS"
make -j"$JOBS" V=s

# Diagnose: show what images were actually produced
echo "=== Images produced in bin/targets/ramips/mt7621 ==="
ls -la bin/targets/ramips/mt7621/

mkdir -p "$OUT"
# Copy all KM06-704H related images, manifests, and checksums
find bin/targets/ramips/mt7621 -maxdepth 1 -type f \
  \( -iname '*km06-704h*' -o -iname '*.manifest' -o -iname 'sha256sums' \) \
  -exec cp -v {} "$OUT/" \;

if ! compgen -G "$OUT/*km06-704h*" >/dev/null && ! compgen -G "$OUT/*KM06-704H*" >/dev/null; then
  echo 'ERROR: Build completed but no KM06-704H image was found.' >&2
  echo 'Check the diagnostic listing above for actual filenames.' >&2
  exit 1
fi
(cd "$OUT" && sha256sum * > SHA256SUMS.local)
printf 'Build artifacts copied to %s\n' "$OUT"
