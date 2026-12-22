# KT KM06-704H board support status — NOT YET VERIFIED

Known hardware details supplied for this project:

- SoC: MediaTek MT7621AT
- WLAN chip: MediaTek MT7615DN (dual-band 802.11ac)
- RAM: 256 MiB DDR3
- Flash: 128 MiB (type and partition map still need physical/software confirmation)

These details identify the broad OpenWrt platform as `ramips/mt7621`; they do **not**
identify a safe device profile or a flashable image format.

## Required before enabling image generation

1. Exact NAND/NOR type, geometry, bad-block behavior, and complete partition map.
2. Bootloader type/version, recovery method, image header/checksum requirements, and
   whether sysupgrade is supported.
3. Ethernet switch/PHY topology, CPU port, WAN/LAN port mapping, and VLAN behavior.
4. Board DTS: compatible strings, GPIOs, LEDs, buttons, regulators, Ethernet PHYs,
   reset lines, and Wi-Fi PCIe/reset wiring.
5. MT7615DN driver support for this exact board and the correct calibration/EEPROM source.
   Never copy calibration data from another router.
6. Verify the resulting initramfs image over a recovery/TFTP/serial method before any
   persistent flash write.

## Evidence to collect without stock firmware

If the router currently runs Linux/OpenWrt, collect:

```sh
ubus call system board
cat /proc/cpuinfo
cat /proc/mtd
cat /proc/partitions
cat /proc/cmdline
cat /etc/board.json 2>/dev/null
cat /etc/config/network
cat /etc/config/wireless
 dmesg | grep -Ei 'nand|spi|mtd|partition|mt7621|mt7615|eeprom|switch|eth'
```

If it does not currently run Linux, inspect the PCB and chip markings, obtain UART boot
logs, and document every flash partition from the bootloader. Do not erase or write flash
while collecting this information.

## Why this repository blocks the build

ImmortalWrt ImageBuilder can only build profiles already present in its target metadata.
A generic MT7621 profile may use a different flash layout and board wiring. The build
script therefore accepts only `kt_km06-704h` and exits if that exact profile is absent.
A proper device definition must first be added to the ImmortalWrt source tree (DTS,
image recipe, packages, and board detection). Once that definition is upstream or carried
as a maintained source patch, the profile can be enabled safely.
