#!/bin/sh
# Enable HTTPS listener and the matching LAN firewall rule.
set -eu
uci -q set uhttpd.main.listen_https='0.0.0.0:443'
uci -q set uhttpd.main.redirect_https='0'
uci -q set firewall.wrtmax_https.enabled='1'
uci commit uhttpd
uci commit firewall
/etc/init.d/uhttpd restart
/etc/init.d/firewall restart
printf '%s\n' 'WrtMax HTTPS enabled on TCP/443.'
