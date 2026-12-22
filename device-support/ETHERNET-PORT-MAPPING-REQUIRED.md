# WAN-to-LAN port merge — board mapping required

The first-boot configuration deliberately removes the logical `wan` and `wan6`
interfaces, but it does **not** guess which DSA port or legacy switch VLAN is the
physical WAN socket. On MT7621 boards this varies by PCB and DTS. Guessing a port
can disconnect management or misconfigure the switch.

Before enabling a WAN-to-LAN merge, identify the actual switch/DSA topology from
`/etc/board.json`, `ip -d link`, `bridge link`, `swconfig list` (legacy devices),
`swconfig dev switch0 show` (if supported), and the board DTS. Then update the
board-specific network definition so the physical WAN user port is a member of
`br-lan` (DSA) or the LAN switch VLAN (legacy swconfig). Do not simply add `eth0`
or `wan` without confirming the topology.

The current project is intentionally fail-closed until this mapping is known.
