#!/bin/bash
set -u
LANE=EXP-INPUT-DIV-DOM0-TOOLS-20261218-ver
D=/root/e2e/INPDIV-VER
LG=$D/logs
ATT=e2e-inpdivv-att
POL=/etc/qubes/policy.d/10-e2e-inpdivv.policy
SP=$(pgrep -u user -x xfce4-session | head -1)
SESSION_ENV="$(tr '\0' '\n' < /proc/$SP/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | tr '\n' ' ')"
asuser(){ runuser -u user -- env $SESSION_ENV "$@"; }
ts(){ date -u +%FT%TZ; }
note(){ echo "$(ts) $LANE $*" >> /root/e2e/SWAP.log; }
in_vm(){ timeout 120 qvm-run -p -u root "$1" "$2"; }

cleanup(){
  [ -n "${CLEANED:-}" ] && return; CLEANED=1
  rm -f "$POL"
  qvm-shutdown --wait --timeout 60 "$ATT" 2>/dev/null || true
  qvm-remove -f "$ATT" >/dev/null 2>&1 || true
  local left
  left=$(qvm-ls --raw-list | grep -cE "^${ATT}$" || true)
  echo "   throwaway qubes left: $left"
  note "END (V-H2b tablet): policy removed; qubes_left=$left; locks released (boot_id $(cat /proc/sys/kernel/random/boot_id))"
}
trap cleanup EXIT
trap 'exit 143' TERM

echo "== $(ts) V-H2b InputTablet with protocol.h char name[128] (sizeof=1840) + XQueryPointer"
note "START (V-H2b tablet): throwaway qube $ATT, temporary policy $POL, holding LOCK and LOCK.display (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))"

cat > "$POL" <<'EOF'
qubes.InputTablet * e2e-inpdivv-att dom0 allow
qubes.InputMouse  * e2e-inpdivv-att dom0 allow
EOF

qvm-create -q --class AppVM --template fedora-44-xfce --label red "$ATT"
qvm-prefs "$ATT" netvm ''
qvm-prefs "$ATT" maxmem 800
qvm-start -q "$ATT"
sleep 5
in_vm "$ATT" 'cat > /root/gen_input.py' < "$D/gen_input.py"

for pair in "mouse|qubes.InputMouse" "tablet|qubes.InputTablet"; do
  IFS='|' read -r mode svc <<< "$pair"
  echo "-- V-H2b-$mode: $svc"
  echo "   X11 pointer before: $(asuser python3 - < "$D/xstate.py" 2>&1)"
  ( in_vm "$ATT" "qrexec-client-vm dom0 $svc /usr/bin/python3 /root/gen_input.py $mode 3" > "$LG/VH2b-$mode-att.log" 2>&1 ) &
  HP=$!
  EVD=""
  for i in $(seq 1 60); do
    EVD=$(awk -v pat="e2e-ver-fake-$mode" '/^N: Name=/{n=$0} /^H: Handlers=/{ if (index(n, pat) > 0) { for (j=1;j<=NF;j++) if ($j ~ /^event/) print $j } }' /proc/bus/input/devices | head -1)
    [ -n "$EVD" ] && break
    sleep 0.1
  done
  echo "   uinput device: ${EVD:-none}"
  awk -v RS= -v pat="e2e-ver-fake-$mode" 'index($0, pat) > 0' /proc/bus/input/devices | sed 's/^/   /'
  if [ -n "$EVD" ]; then
    timeout 7 python3 "$D/rawev.py" "/dev/input/$EVD" 7 > "$LG/VH2b-$mode-rawev.log" 2>&1 &
    RP1=$!
    timeout 7 libinput debug-events --device "/dev/input/$EVD" --show-keycodes > "$LG/VH2b-$mode-libinput.log" 2>&1 &
    RP2=$!
    sleep 2.2
    echo "   X11 pointer while held: $(asuser python3 - < "$D/xstate.py" 2>&1)"
    wait "$RP1" "$RP2" || true
  fi
  wait "$HP" || true
  sleep 0.5
  echo "   rawev:"; sed 's/^/      /' "$LG/VH2b-$mode-rawev.log"
  echo "   libinput:"; grep -v '^\s*$' "$LG/VH2b-$mode-libinput.log" | cut -c1-160 | sed 's/^/      /'
  echo "   sender:"; sed 's/^/      /' "$LG/VH2b-$mode-att.log"
  echo "   devices left: $(grep -c "e2e-ver-fake-$mode" /proc/bus/input/devices || true)"
  echo "   X11 pointer after EOF: $(asuser python3 - < "$D/xstate.py" 2>&1)"
done
echo "== V-H2b DONE $(ts)"
