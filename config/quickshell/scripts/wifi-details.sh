#!/bin/sh
set -u

ifname=$1

nmcli -t -e yes -f GENERAL.CONNECTION,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS device show "$ifname" || exit 1
nmcli -t -e yes -f ACTIVE,SSID,FREQ,RATE,SECURITY device wifi list ifname "$ifname" --rescan no | sed -n 's/^yes:/WIFI:/p'

uuid=$(nmcli -t -f UUID,DEVICE connection show --active | awk -F: -v dev="$ifname" '$2 == dev { print $1; exit }')
[ -n "$uuid" ] || exit 0
echo "UUID:$uuid"
nmcli -t -f connection.autoconnect connection show uuid "$uuid" | sed 's/^connection\.autoconnect:/AUTOCONNECT:/'
