#!/bin/sh
# Disable HTTPS listener and close TCP/443 on the router firewall.
set -eu
uci -q delete uhttpd.main.listen_https || true
uci -q set firewall.wrtmax_https.enabled='0'
uci commit uhttpd
uci commit firewall
/etc/init.d/uhttpd restart
/etc/init.d/firewall restart
printf '%s\n' 'WrtMax HTTPS disabled; only HTTP TCP/80 remains enabled.'
