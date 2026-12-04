#!/bin/sh
set -u

ssid=$1
ifname=$2
hidden=$3
kind=$4
shift 4

IFS= read -r secret || true

case $kind in
  open)
    key=""
    set --
    ;;
  psk)
    key=802-11-wireless-security.psk
    set -- wifi-sec.key-mgmt wpa-psk wifi-sec.psk-flags 0
    ;;
  sae)
    key=802-11-wireless-security.psk
    set -- wifi-sec.key-mgmt sae wifi-sec.psk-flags 0
    ;;
  wep)
    key=802-11-wireless-security.wep-key0
    set -- wifi-sec.key-mgmt none wifi-sec.wep-key-type 1 wifi-sec.wep-key-flags 0
    ;;
  enterprise)
    eap=$1
    phase2=$2
    identity=$3
    anonymous=$4
    ca=$5
    domain=$6
    key=802-1x.password
    set -- wifi-sec.key-mgmt wpa-eap 802-1x.eap "$eap" 802-1x.phase2-auth "$phase2" 802-1x.identity "$identity" 802-1x.password-flags 0
    if [ -n "$anonymous" ]; then
      set -- "$@" 802-1x.anonymous-identity "$anonymous"
    fi
    if [ -n "$ca" ]; then
      set -- "$@" 802-1x.ca-cert "$ca"
    elif [ -n "$domain" ]; then
      set -- "$@" 802-1x.system-ca-certs yes
    fi
    if [ -n "$domain" ]; then
      set -- "$@" 802-1x.domain-suffix-match "$domain"
    fi
    ;;
  *)
    echo "unknown security type: $kind" >&2
    exit 2
    ;;
esac

added=$(nmcli connection add type wifi con-name "$ssid" ifname "$ifname" ssid "$ssid" 802-11-wireless.hidden "$hidden" "$@") || exit 1
uuid=$(printf '%s\n' "$added" | sed -n 's/.*(\([0-9a-fA-F-]\{36\}\)).*/\1/p')
if [ -z "$uuid" ]; then
  echo "could not read the new connection id" >&2
  exit 1
fi

if [ -n "$key" ]; then
  printf '%s:%s\n' "$key" "$secret" | nmcli --wait 45 connection up uuid "$uuid" passwd-file /dev/stdin
else
  nmcli --wait 45 connection up uuid "$uuid"
fi
status=$?

if [ "$status" -ne 0 ]; then
  nmcli connection delete uuid "$uuid" > /dev/null 2>&1
  exit "$status"
fi

nmcli -t -f UUID,TYPE connection show | while IFS=: read -r other type; do
  [ "$type" = 802-11-wireless ] && [ "$other" != "$uuid" ] || continue
  if [ "$(nmcli -g 802-11-wireless.ssid connection show uuid "$other" 2> /dev/null)" = "$ssid" ]; then
    nmcli connection delete uuid "$other" > /dev/null 2>&1
  fi
done
exit 0
