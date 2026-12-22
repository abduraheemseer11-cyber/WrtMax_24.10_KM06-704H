# WrtMax — KT KM06-704H MT7621 configuration project

This repository contains the WrtMax first-boot configuration, Argon branding
customization, and LuCI Quick Setup application for the hardware description supplied
for the KT KM06-704H:

- SoC: MediaTek MT7621AT
- Wi-Fi: MediaTek MT7615DN (2.4/5 GHz, 802.11ac)
- RAM: 256 MiB DDR3
- Flash: 128 MiB (flash technology and partition map not yet verified)

## Important device-support status

**The repository is configuration/application-ready, but it is not yet a flashable
KM06-704H firmware build.** The exact board DTS/profile, flash partition map, bootloader
image format, Ethernet port topology, and MT7615DN calibration/EEPROM source have not
been verified. The build script intentionally stops unless an exact
`ramips/mt7621` profile named `kt_km06-704h` exists in the selected ImageBuilder.
Do not bypass this check by substituting a different MT7621 router profile.

The supplied prompt originally targeted Qualcomm `ath79/nand` and a Dongwon profile.
Those platform/profile assumptions have been removed; this project targets the MediaTek
`ramips/mt7621` family only.

## Requested defaults implemented in the overlay

- WrtMax hostname and Argon branding assets/patch script.
- LAN IPv4: `192.168.1.20/24`.
- Logical `wan` and `wan6` UCI interfaces removed.
- DHCPv4, DHCPv6, and Router Advertisements disabled on LAN.
- HTTP listener on TCP/80 only by default.
- HTTPS certificate prepared, HTTPS listener absent by default, and TCP/443 firewall
  rule disabled by default. Use `scripts/enable-https.sh` to enable both the listener
  and firewall rule; `scripts/disable-https.sh` disables both.
- English language selected; Chinese `luci-i18n-*-zh-cn` packages found installed on
  first boot are removed.
- 2.4 GHz: enabled, visible, `AbduRaheem_2G`, open security, channel 6, HT20, country CA,
  AP mode.
- 5 GHz: enabled, visible, `AbduRaheem_5G`, open security, channel 36, VHT40, country CA,
  AP+WDS mode.
- TX power is left at the driver's/regulatory-domain maximum by removing a fixed
  `txpower` override. The actual permitted power is determined by the radio, EEPROM,
  driver, antenna gain, and country regulations; software cannot safely force a value
  above those limits.
- LuCI Quick Setup is ordered first and includes LAN IPv4, both radio settings, channel
  and power lists, Save & Apply / Apply unchecked / Save / Reset controls, and VLAN ID
  creation through a restricted rpcd method.

## Ethernet WAN-to-LAN merge: requires the real board mapping

The first-boot script removes the logical `wan` and `wan6` interfaces, but it does not
invent a physical switch-port assignment. The WAN socket can only be merged into the
LAN bridge after confirming whether this board uses DSA or legacy `swconfig`, and which
port is the WAN user port. See
[`device-support/ETHERNET-PORT-MAPPING-REQUIRED.md`](device-support/ETHERNET-PORT-MAPPING-REQUIRED.md).

Do not add `eth0`, `wan`, or a switch port to `br-lan` based only on the MT7621 CPU name.
A wrong port map can disconnect the router or expose the management network unexpectedly.

## Quick Setup VLAN behavior

Quick Setup accepts VLAN IDs 1–4094 and performs the requested UCI device, bridge,
unmanaged interface, and wireless-network assignments. It verifies that the existing
LAN bridge is named `br-lan` before making changes. The checked Apply path stores a
backup and rolls back network/wireless configuration if the browser does not confirm
connectivity. VLAN behavior still requires testing against the verified board network
DTS/switch topology before production use.

## Build

On GitHub, run **Actions → Build WrtMax firmware → Run workflow**. Locally, on Linux
x86_64 with the listed dependencies:

```sh
bash scripts/build.sh kt_km06-704h
```

The script downloads the matching ImmortalWrt 24.10 ImageBuilder, checks its checksum,
and refuses to build if that exact profile is not advertised. It does not produce a
firmware image until a verified KM06-704H device definition exists.

## Safe diagnostics (no flash writes)

If the router currently runs Linux/OpenWrt and SSH is available, copy
`scripts/collect-device-info.sh` to it and run:

```sh
sh collect-device-info.sh /tmp/wrtmax-device-info.txt
```

The script only reads board, MTD, network, wireless, link, switch, and kernel-log data.
Use the resulting text file to complete the board definition. Do not erase or write flash
while collecting information.

## Security notes

The requested default wireless networks are open (no password), and DHCP plus the SSH
service are disabled. Connect through a trusted wired management host, assign a root
password before exposing the device to untrusted networks, and understand that the
static management address is `192.168.1.20`.
