. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "01-A3 part 2: close the dialog without allowing, then record the call result"
Q=e2e-u36v-ws
X="sudo -u user env DISPLAY=:0"
w=$($X xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | head -1)
echo "DIALOG window id before closing: ${w:-none}"
if [ -n "$w" ]; then
    $X xdotool windowactivate --sync "$w"
    sleep 2
    $X xdotool key Escape
    sleep 3
fi
left=$($X xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | wc -l)
echo "DIALOG windows left after Escape: $left"
if [ "$left" != 0 ] && command -v wmctrl > /dev/null; then
    $X wmctrl -c 'Operation execution'
    sleep 3
    echo "DIALOG windows left after wmctrl -c: $($X xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | wc -l)"
fi
for i in $(seq 1 80); do
    grep -q guest_rc= $L/01-A3-call.out 2>/dev/null && break
    sleep 2
done
echo "CALL output:"
cat $L/01-A3-call.out
jpol "$(cat $L/01-A3.t)" "$Q"
st $Q A3-after
echo "# END 01-A3 part 2"
