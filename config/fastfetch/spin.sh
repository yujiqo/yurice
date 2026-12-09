#!/bin/sh
frames=$1
rows_above=$2

exec </dev/tty
saved=$(stty -g)
stty raw -echo min 0 time 5
printf '\033[6n' >/dev/tty
reply=
while char=$(dd bs=1 count=1 2>/dev/null) && [ -n "$char" ] && [ "$char" != R ]; do
  reply="$reply$char"
done
stty "$saved"

row=${reply##*[}
row=${row%%;*}
case $row in '' | *[!0-9]*) exit 1 ;; esac
top=$((row - rows_above))
[ "$top" -ge 1 ] || exit 1

while :; do
  while IFS= read -r frame; do
    printf '\0337\033[%d;1H%s\0338' "$top" "$frame" || exit
    sleep 0.05
  done <"$frames"
done >/dev/tty 2>/dev/null </dev/null &
echo $!
