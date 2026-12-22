# WrtMax — KT KM06-704H (MT7621 NAND)

This repository is a source-build project, not an ImageBuilder profile overlay. It targets the dedicated device definition for `kt,km06-704h` and refuses to substitute another MT7621 router.

## Device support source

The device DTS/image definition is supplied by OpenWrt pull request [#27519](https://github.com/openwrt/openwrt/pull/27519), which adds KT KM06-704H alongside three related MT7621 NAND devices. The PR is **closed and not shown as merged**; the build downloads its patch and checks whether it applies to the current OpenWrt `main` tree. If it no longer applies, the build stops rather than guessing.

The PR describes 128 MiB NAND, MT7615 DBDC Wi-Fi, WAN + four Gigabit LAN ports, and NVMEM-based MAC/EEPROM data. Treat this as proposed upstream support, not a guarantee that every board revision is identical.

## Build on GitHub

1. Upload the *contents* of this folder to a new GitHub repository (keep `.github`).
2. Open **Actions → Build WrtMax for KT KM06-704H → Run workflow**.
3. Wait for the full source build; download the `WrtMax-KT-KM06-704H` artifact.

The workflow builds from OpenWrt source because the released ImmortalWrt 24.10.6 ImageBuilder does not advertise this device profile. The build is pinned to the dedicated device-support patch URL and will fail if that patch no longer applies.

## WrtMax customization

- LuCI Quick Setup app and Argon/WrtMax branding are included as project overlays.
- Wireless defaults are configured for the requested SSIDs, open networks, channels and widths by `files/usr/libexec/wrtmax-wireless`.
- The requested static LAN address and disabled DHCP/RA are configured in `files/etc/uci-defaults/99-wrtmax-setup`.
- Chinese localization package exclusions are applied in the build configuration.

## Important limitations — do not flash blindly

- The upstream device DTS keeps the physical WAN MAC separate from the LAN switch ports. The requested WAN-to-LAN bridge is **not forcibly enabled** by this project because the exact kernel netdev/switch topology must be validated; blindly adding `eth0`/`eth1` to a bridge can break all networking.
- The DTS/partition map and Wi-Fi EEPROM mapping come from PR #27519. They have not been independently verified against your physical board or a full flash dump.
- Open 2.4/5 GHz networks and disabled DHCP are insecure/inconvenient on a standalone router. Set a Wi-Fi password and root password before normal use; use a static client address in `192.168.1.0/24` to reach `192.168.1.20`.
- Country code `CA` does not authorize exceeding regulatory transmit-power limits. The driver/regulatory database controls actual EIRP; the UI must not promise an unrestricted maximum.
- VLAN Quick Setup is a custom feature and requires runtime testing. It creates an 802.1Q device on `br-lan`, a `Pro<VID>` bridge, and a `VLAN<VID>` unmanaged interface, then moves active Wi-Fi interfaces. Applying it can disconnect Wi-Fi management; use wired Ethernet and backup configs.
- HTTPS must be explicitly enabled in uHTTPd before exposing TCP/443. HTTP/80 is the intended default management listener.

## Validation status

The archive includes a source-build workflow and device-support patch integration. It has **not** been built in GitHub Actions in this environment and has not been tested on physical KM06-704H hardware. A successful compile is not proof of safe flashing. Do not flash until the generated image type, NAND layout, recovery path, and board revision are confirmed.
