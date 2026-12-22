#!/bin/sh
# Read-only diagnostic bundle for identifying the KM06-704H board safely.
set -u
OUT="${1:-/tmp/wrtmax-device-info.txt}"
{
  echo '=== board ==='; ubus call system board 2>&1
  echo '=== cpu ==='; cat /proc/cpuinfo 2>&1
  echo '=== mtd ==='; cat /proc/mtd 2>&1
  echo '=== partitions ==='; cat /proc/partitions 2>&1
  echo '=== cmdline ==='; cat /proc/cmdline 2>&1
  echo '=== board.json ==='; cat /etc/board.json 2>&1
  echo '=== network ==='; cat /etc/config/network 2>&1
  echo '=== wireless ==='; cat /etc/config/wireless 2>&1
  echo '=== links ==='; ip -d link 2>&1
  echo '=== bridge ==='; bridge link 2>&1
  echo '=== swconfig ==='; (swconfig list; swconfig dev switch0 show) 2>&1
  echo '=== relevant dmesg ==='; dmesg | grep -Ei 'nand|spi|mtd|partition|mt7621|mt7615|eeprom|switch|eth|wifi|wlan' 2>&1
} > "$OUT"
echo "Saved read-only diagnostics to $OUT"
