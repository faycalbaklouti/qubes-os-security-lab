. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "01-A3 part 1: confirmation dialog for a call from the qube while the change is pending"
Q=e2e-u36v-ws
loginctl list-sessions --no-legend
pgrep -af qrexec-policy-agent | cut -c1-160
st $Q A3
mark > $L/01-A3.t
rm -f $L/01-A3-call.out
setsid bash -c "qvm-run -p --no-gui --no-autostart -u user $Q 'printf %s https://example.org/e2e-u36v | timeout 150 qrexec-client-vm e2e-u36v-peer qubes.OpenURL; echo guest_rc=\$?' > $L/01-A3-call.out 2>&1" < /dev/null > /dev/null 2>&1 &
w=""
for i in $(seq 1 20); do
    w=$(sudo -u user env DISPLAY=:0 xdotool search --onlyvisible --name 'Operation execution' 2>/dev/null | head -1)
    [ -n "$w" ] && break
    sleep 2
done
echo "DIALOG window id: ${w:-none}"
if [ -n "$w" ]; then
    sudo -u user env DISPLAY=:0 xdotool getwindowname "$w"
fi
echo "# END 01-A3 part 1 (take the screenshot now, then run 01-B-prompt2.sh)"
