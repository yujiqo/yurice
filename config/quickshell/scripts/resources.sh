#!/bin/sh
interval=${1:-2}
disk_every=${2:-15}
tick=0

gpus() {
  for card in /sys/class/drm/card[0-9]*; do
    case ${card##*/} in *-*) continue ;; esac
    dev=$card/device
    [ -r "$dev/vendor" ] || continue
    pdev=$(basename "$(readlink -f "$dev")")
    driver=$(basename "$(readlink "$dev/driver" 2>/dev/null)")
    status=$(cat "$dev/power/runtime_status" 2>/dev/null || echo unsupported)
    busy=-1
    if [ "$status" != suspended ]; then
      if [ -r "$dev/gpu_busy_percent" ]; then
        busy=$(cat "$dev/gpu_busy_percent" 2>/dev/null)
      elif [ "$driver" = nvidia ] && command -v nvidia-smi >/dev/null 2>&1; then
        busy=$(nvidia-smi --query-gpu=pci.bus_id,utilization.gpu --format=csv,noheader,nounits 2>/dev/null |
          awk -F', *' -v id="${pdev#*:}" 'tolower($1) ~ id"$" { print $2 }')
      fi
    fi
    echo "gpu $pdev $(cat "$dev/vendor") ${driver:-none} $status $(cat "$dev/boot_vga" 2>/dev/null || echo 0) ${busy:--1}"
  done
}

clients() {
  grep -s -H -E '^drm-(pdev|client-id|engine-)' /proc/[0-9]*/fdinfo/* | awk '
    function flush(  line, e) {
      if (pdev != "" && id != "" && !((pdev, id) in seen)) {
        seen[pdev, id] = 1
        line = "client " pdev " " id
        for (e in ns)
          line = line " " e "=" ns[e] ":" ((e in cap) ? cap[e] : 1)
        print line
      }
      pdev = ""
      id = ""
      split("", ns)
      split("", cap)
    }
    {
      i = index($0, ":")
      file = substr($0, 1, i - 1)
      rest = substr($0, i + 1)
      if (file != last) {
        flush()
        last = file
      }
      j = index(rest, ":")
      key = substr(rest, 1, j - 1)
      value = substr(rest, j + 1)
      gsub(/^[ \t]+| ns$/, "", value)
      if (key == "drm-pdev")
        pdev = value
      else if (key == "drm-client-id")
        id = value
      else if (key ~ /^drm-engine-capacity-/)
        cap[substr(key, 21)] = value
      else if (key ~ /^drm-engine-/)
        ns[substr(key, 12)] = value
    }
    END { flush() }'
}

fans() {
  for input in /sys/class/hwmon/hwmon*/fan*_input; do
    rpm=$(cat "$input" 2>/dev/null) || continue
    echo "fan $(cat "${input%/*}/name") ${input##*/} $rpm $(cat "${input%_input}_label" 2>/dev/null)"
  done
}

while :; do
  echo "time $(cut -d' ' -f1 /proc/uptime)"
  grep '^cpu' /proc/stat
  awk '/^(MemTotal|MemAvailable|SwapTotal|SwapFree):/ { v[$1] = $2 } END { print "mem", v["MemTotal:"] + 0, v["MemAvailable:"] + 0, v["SwapTotal:"] + 0, v["SwapFree:"] + 0 }' /proc/meminfo
  if [ $((tick % disk_every)) -eq 0 ]; then
    df -kP / | awk 'NR == 2 { print "disk", $3, $4, $2 }'
  fi
  gpus
  clients
  fans
  echo end
  tick=$((tick + 1))
  sleep "$interval"
done
