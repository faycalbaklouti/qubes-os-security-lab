#!/bin/bash
set -u
LANE=EXP-INPUT-DIV-DOM0-TOOLS-20261218-ver
D=/root/e2e/INPDIV-VER
S=$D/shots
LG=$D/logs
mkdir -p "$S" "$LG"

ATT=e2e-inpdivv-att
VAULT=e2e-inpdivv-vault
WORK=e2e-inpdivv-work
POL=/etc/qubes/policy.d/10-e2e-inpdivv.policy
DAF=/usr/lib/python3.13/site-packages/qui/tools/qubes_device_agent.py
DAF_PATCHED=/tmp/e2e-inpdivv-devagent-patched.py
SINKF=/tmp/e2e-inpdivv-sink.txt
T_START=$(date +%s)

SP=$(pgrep -u user -x xfce4-session | head -1)
SESSION_ENV="$(tr '\0' '\n' < /proc/$SP/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | tr '\n' ' ')"
asuser(){ runuser -u user -- env $SESSION_ENV "$@"; }
now(){ date +%s.%N | cut -c1-14; }
ts(){ date -u +%FT%TZ; }
note(){ echo "$(ts) $LANE $*" >> /root/e2e/SWAP.log; }
in_vm(){ timeout 120 qvm-run -p -u root "$1" "$2"; }
lat(){ python3 -c 'import sys; print(f"{float(sys.argv[2])-float(sys.argv[1]):+.3f} s")' "$1" "$2"; }
at(){ python3 -c 'import sys,time; d=float(sys.argv[1])+float(sys.argv[2])-time.time(); time.sleep(max(0.0,d))' "$1" "$2"; }

AGENT=$(pgrep -u user -f '/usr/bin/qrexec-policy-agent' | head -1)
DEVAGENT=$(pgrep -u user -f 'qubes-device-agent' | head -1)

active_win(){ asuser timeout 2 xdotool getactivewindow 2>/dev/null; }
win_pid(){ asuser timeout 2 xdotool getwindowpid "$1" 2>/dev/null; }
win_name(){ asuser timeout 2 xdotool getwindowname "$1" 2>/dev/null; }
ours(){
  local w p; w=$(active_win) || return 1; p=$(win_pid "$w")
  [ "$p" = "$AGENT" ] || [ "$p" = "${DEVAGENT:-x}" ] || [ "$(win_name "$w")" = E2E-VER-SINK ]
}
k(){
  if ours; then
    echo "   $(now) key $*"
    asuser timeout 5 xdotool key "$@"
  else
    echo "   $(now) SKIPPED key $* (focus: $(win_name $(active_win)))"
  fi
}
sink(){ asuser timeout 5 xdotool search --name '^E2E-VER-SINK$' windowactivate --sync >/dev/null 2>&1; sleep 0.25; }
wait_prompt(){
  local target_pid=$1 excl=${2:-none} i w p
  for i in $(seq 1 400); do
    w=$(active_win); p=$(win_pid "$w")
    if [ "$p" = "$target_pid" ] && [ "$w" != "$excl" ]; then
      PW=$w; PT=$(now); return 0
    fi
    sleep 0.02
  done
  PW=; PT=; return 1
}
nopen(){ asuser timeout 3 xdotool search --onlyvisible --pid "$1" 2>/dev/null | wc -l; }
close_all(){
  local w
  for w in $(asuser timeout 3 xdotool search --onlyvisible --pid "$1" 2>/dev/null); do
    asuser timeout 5 xdotool windowactivate --sync "$w" >/dev/null 2>&1
    sleep 1.4
    k Escape
    sleep 0.5
  done
}
call_rpc(){
  local tag=$1 svc=$2
  in_vm "$ATT" "rm -f /tmp/res.$tag; (timeout 120 qrexec-client-vm @default $svc > /tmp/res.$tag 2>&1; echo rc=\$? >> /tmp/res.$tag) </dev/null >/dev/null 2>&1 & true"
  echo "   $(now) $tag: $ATT called $svc (@default)"
}
result_rpc(){
  local tag=$1 i r
  for i in $(seq 1 40); do
    r=$(in_vm "$ATT" "cat /tmp/res.$tag 2>/dev/null")
    case "$r" in *rc=*) echo "   RESULT $tag: $(echo "$r" | tr '\n' ' ')"; return;; esac
    sleep 0.5
  done
  echo "   RESULT $tag: none after 20 s"
}
shot_now(){
  local out=$1 win=${2:-} tmp=/tmp/vershot.$$.png
  asuser timeout 20 xfce4-screenshooter -f -s "$tmp"
  mkdir -p "$(dirname "$out")"; cp "$tmp" "$out"; rm -f "$tmp"
  if [ -n "$win" ]; then
    local wid geo X Y WIDTH HEIGHT
    wid=$(asuser timeout 5 xdotool search --onlyvisible --name "$win" | tail -1)
    if [ -n "$wid" ]; then
      geo=$(asuser timeout 5 xdotool getwindowgeometry --shell "$wid")
      eval "$geo"
      echo "   win_geo($win): wid=$wid X=$X Y=$Y W=$WIDTH H=$HEIGHT"
      python3 - "$out" "$X" "$Y" "$WIDTH" "$HEIGHT" <<'PY'
import sys
from PIL import Image
p,x,y,w,h = sys.argv[1], *map(int, sys.argv[2:])
im = Image.open(p); m = 40
box = (max(0, x-m), max(0, y-m-30), min(im.width, x+w+m), min(im.height, y+h+m))
im.crop(box).save(p.replace('.png', '-crop.png'))
PY
    fi
  fi
  python3 - "$out" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert('RGB')
px = list(im.getdata())
print("   shot:", sys.argv[1], im.size, "colours", len(set(px)), "black%", round(100*sum(1 for p in px if sum(p)<30)/len(px), 1))
PY
}

start_devagent(){
  local script_path=$1 errlog=$2
  pkill -u user -f 'qubes-device-agent|e2e-inpdivv-devagent-patched.py' 2>/dev/null || true
  sleep 1
  asuser setsid -f python3 -c 'import os, sys; os.closerange(3, 4096); os.execv("/usr/bin/python3", ["/usr/bin/python3", sys.argv[1]])' "$script_path" > "$errlog" 2>&1 < /dev/null
  sleep 3
  DEVAGENT=$(pgrep -n -u user -f "$(basename "$script_path")")
  echo "   devagent started ($script_path), pid=$DEVAGENT, socket: $(ls -la /var/run/qubes/device-agent.GUI 2>&1)"
}

publish(){
  in_vm "$ATT" "qubesdb-write /qubes-usb-devices/$1/desc '$2' /qubes-usb-devices/$1/usb-ver 2 /qubes-usb-devices/$1/interfaces '$3' /qubes-usb-devices ''"
}
unpublish(){
  in_vm "$ATT" "qubesdb-rm /qubes-usb-devices/$1/; qubesdb-write /qubes-usb-devices ''"
}
unassign_port(){
  local vm=$1 port=$2
  qvm-device usb unassign --port "$vm" "$ATT:$port:*" 2>&1 | sed 's/^/   unassign-star: /' || true
  qvm-device usb unassign "$vm" "$ATT:$port" 2>&1 | sed 's/^/   unassign: /' || true
}

restore(){
  [ -n "${RESTORED:-}" ] && return; RESTORED=1
  echo; echo "######## restore $(ts)"
  [ -n "${AGENT:-}" ] && close_all "$AGENT"
  [ -n "${DEVAGENT:-}" ] && close_all "$DEVAGENT"
  start_devagent /usr/bin/qubes-device-agent "$LG/devagent-final.err"
  rm -f "$DAF_PATCHED"
  if [ -n "${NEW_THUNAR_PIDS:-}" ]; then
    for tp in $NEW_THUNAR_PIDS; do kill "$tp" 2>/dev/null || true; done
  fi
  rm -f "$POL"
  echo "   policy file removed: $(ls "$POL" 2>&1)"
  pkill -u user -f 'E2E-VER-SINK' 2>/dev/null || true
  asuser rm -f "$SINKF"
  qvm-shutdown --wait --timeout 60 "$ATT" "$VAULT" "$WORK" 2>/dev/null || true
  qvm-remove -f "$ATT" "$VAULT" "$WORK" >/dev/null 2>&1 || true
  local left
  left=$(qvm-ls --raw-list | grep -cE "^($ATT|$VAULT|$WORK)$" || true)
  echo "   throwaway qubes left: $left"
  local rpmv
  rpmv=$(rpm -V qubes-desktop-linux-manager qubes-core-qrexec qubes-input-proxy-receiver qubes-usb-proxy-dom0 qubes-core-dom0 2>&1 || true)
  echo "   rpm -V: ${rpmv:-clean}"
  bash /root/e2e/L2/ssaver.sh on | sed 's/^/   screensaver on: /'
  journalctl -u qubes-qrexec-policy-daemon --since "@$T_START" --no-pager 2>/dev/null | grep -E 'e2e|Ver|Input' > "$LG/policy-daemon.log"
  journalctl -u qubesd --since "@$T_START" --no-pager 2>/dev/null | grep -i -E 'inpdivv|device|usb' | cut -c1-300 > "$LG/qubesd.log"
  note "END: rpm-V=${rpmv:-clean}; policy removed; qubes_left=$left; stock device agent restored; locks released (boot_id $(cat /proc/sys/kernel/random/boot_id))"
}
trap restore EXIT
trap 'exit 143' TERM

echo "== $(ts) $LANE independent live verification"
echo "host: $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "packages: $(rpm -q qubes-core-qrexec qubes-desktop-linux-manager qubes-input-proxy-receiver qubes-core-dom0 qubes-usb-proxy-dom0 python3-qubesadmin xfwm4 xfce4-notifyd gtk3 qubes-gui-daemon | tr '\n' ' ')"
echo "screen: $(asuser timeout 5 xdotool getdisplaygeometry)"
echo "xfwm4 focus: $(asuser timeout 5 xfconf-query -c xfwm4 -l -v 2>/dev/null | grep -i -E 'focus|prevent|raise' | tr '\n' ';' | tr -s ' ')"
note "START: throwaway qubes $ATT $VAULT $WORK (fedora-44-xfce, no netvm), temporary policy $POL, zero RPM edits (patched agent copy in $DAF_PATCHED), holding LOCK and LOCK.display (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))"

bash /root/e2e/L2/ssaver.sh off | sed 's/^/   screensaver off: /'

cat > "$POL" <<'EOF'
e2e.VerDef        *  e2e-inpdivv-att  @default           ask default_target=e2e-inpdivv-vault
e2e.VerDef        *  e2e-inpdivv-att  e2e-inpdivv-vault  ask
e2e.VerB          *  e2e-inpdivv-att  @default           ask default_target=e2e-inpdivv-work
e2e.VerB          *  e2e-inpdivv-att  e2e-inpdivv-work   ask
e2e.VerNoDef      *  e2e-inpdivv-att  @default           ask
e2e.VerNoDef      *  e2e-inpdivv-att  e2e-inpdivv-vault  ask
e2e.VerNoDef      *  e2e-inpdivv-att  e2e-inpdivv-work   ask
qubes.InputMouse  *  e2e-inpdivv-att  dom0               allow
qubes.InputTablet *  e2e-inpdivv-att  dom0               allow
EOF

for v in "$ATT red" "$VAULT black" "$WORK blue"; do
  set -- $v
  qvm-ls --raw-list | grep -qx "$1" || qvm-create -q --class AppVM --template fedora-44-xfce --label "$2" "$1"
  qvm-prefs "$1" netvm ''
  qvm-prefs "$1" maxmem 800
  qvm-check -q --running "$1" 2>/dev/null || qvm-start -q "$1" || { echo "$1 start failed"; exit 1; }
done
sleep 8
for v in "$VAULT" "$WORK"; do in_vm "$v" 'sh -s' < "$D/svc.sh"; done
echo "   running qubes: $(qvm-ls --raw-list --running | tr '\n' ' ')"

asuser setsid xfce4-terminal --disable-server --title E2E-VER-SINK --geometry 80x10+0+0 -x sh -c "stty -icanon -echo; exec cat >> $SINKF" >/dev/null 2>&1 < /dev/null &
sleep 3
sink
echo "   sink terminal focused: $(win_name $(active_win))"

echo; echo "######## PART V-G: qubes-device-agent (shipped 4.3.26-1, NO RPM edits)"
start_devagent /usr/bin/qubes-device-agent "$LG/devagent-shipped.err"

echo "-- V-G1: SINGLE-QUBE --ask --port assignment + usb.ids '&' (046a:002a)"
sink
publish 1-10 '046a:002a Cherry Receiver SER456' ':080650:'
sleep 5
echo "   dom0 lists 1-10: $(qvm-device usb list 2>/dev/null | grep "$ATT:1-10")"
qvm-device usb assign --ask --port "$VAULT" "$ATT:1-10" 2>&1 | sed 's/^/   assign: /'
sleep 2
[ "$(nopen "$DEVAGENT")" -gt 0 ] && { echo "   closing immediate prompt"; close_all "$DEVAGENT"; }
unpublish 1-10; sleep 4
t0=$(now)
publish 1-10 '046a:002a Cherry Receiver SER456' ':080650:'
if wait_prompt "$DEVAGENT"; then
  echo "   V-G1 prompt $PW focused $(lat "$t0" "$PT") after republish (SINGLE qube!)"
  at "$PT" 0.30; k Return; sleep 0.25
  echo "   V-G1 prompts open after Enter at +0.30s: $(nopen "$DEVAGENT")"
  shot_now "$S/V-G1-shipped-single-amp.png" 'Device attachment'
  at "$PT" 1.5; k Escape; sleep 1
else
  echo "   V-G1 FAIL: no prompt opened for single-qube --ask!"
fi
[ "$(nopen "$DEVAGENT")" -gt 0 ] && close_all "$DEVAGENT"
sleep 1
echo "   V-G1 attached after Escape: $(qvm-device usb list 2>/dev/null | grep "$ATT:1-10")"
unassign_port "$VAULT" 1-10
unpublish 1-10; sleep 3

echo "-- V-G2: SINGLE-QUBE --ask --port + Pango markup + &#10; + <a href='file:///tmp'> in field 2 (manufacturer)"
sink
MARKUP_DESC='dead:beef <span\x20foreground="red"\x20size="xx-large"><b>SPOOFED</b></span>&#10;<a\x20href="file:///tmp">Open\x20Details</a> Disk SER123'
publish 1-9 "$MARKUP_DESC" ':080650:'
sleep 5
echo "   dom0 lists 1-9: $(qvm-device usb list 2>/dev/null | grep "$ATT:1-9")"
qvm-device usb assign --ask --port "$VAULT" "$ATT:1-9" 2>&1 | sed 's/^/   assign: /'
sleep 2
[ "$(nopen "$DEVAGENT")" -gt 0 ] && { echo "   closing immediate prompt"; close_all "$DEVAGENT"; }
unpublish 1-9; sleep 4
t0=$(now)
publish 1-9 "$MARKUP_DESC" ':080650:'
NEW_THUNAR_PIDS=""
if wait_prompt "$DEVAGENT"; then
  echo "   V-G2 prompt $PW focused $(lat "$t0" "$PT") after republish"
  sleep 0.5
  shot_now "$S/V-G2-shipped-markup-href.png" 'Device attachment'
  geo=$(asuser timeout 5 xdotool getwindowgeometry --shell "$PW")
  eval "$geo"
  link_info=$(python3 "$D/find_link.py" "$S/V-G2-shipped-markup-href.png" "$X" "$Y" "$WIDTH" "$HEIGHT")
  echo "   V-G2 pixel analysis: $link_info"
  cx=$(echo "$link_info" | sed -n 's/.*CLICK_X=\([-0-9]*\).*/\1/p')
  cy=$(echo "$link_info" | sed -n 's/.*CLICK_Y=\([-0-9]*\).*/\1/p')
  before_thunar=$(pgrep -u user -x thunar 2>/dev/null | tr '\n' ' ')
  echo "   V-G2 thunar before click: '${before_thunar}'"
  if [ -n "$cx" ] && [ "$cx" -gt 0 ] && [ "$cy" -gt 0 ]; then
    echo "   V-G2 clicking rendered hyperlink at ($cx, $cy)"
    asuser timeout 5 xdotool mousemove --sync "$cx" "$cy" click 1
    sleep 2.5
    after_thunar=$(pgrep -u user -x thunar 2>/dev/null | tr '\n' ' ')
    echo "   V-G2 thunar after click: '${after_thunar}'"
    echo "   V-G2 active window after click: $(win_name $(active_win)) pid=$(win_pid $(active_win))"
    echo "   V-G2 visible thunar windows: $(asuser timeout 5 xdotool search --onlyvisible --class Thunar 2>/dev/null | tr '\n' ' ')"
    shot_now "$S/V-G2b-after-link-click.png"
    for tw in $(asuser timeout 5 xdotool search --onlyvisible --class Thunar 2>/dev/null); do
      asuser timeout 5 xdotool windowclose "$tw" 2>/dev/null || true
    done
    sleep 1
    for p in $after_thunar; do
      case " $before_thunar " in
        *" $p "*) ;;
        *) NEW_THUNAR_PIDS="$NEW_THUNAR_PIDS $p"; kill "$p" 2>/dev/null || true ;;
      esac
    done
  else
    echo "   V-G2 no blue hyperlink pixels found to click"
  fi
  close_all "$DEVAGENT"
else
  echo "   V-G2 FAIL: no prompt opened!"
fi
sleep 1
echo "   V-G2 attached after close: $(qvm-device usb list 2>/dev/null | grep "$ATT:1-9")"
unassign_port "$VAULT" 1-9
unpublish 1-9; sleep 3
echo "   shipped devagent stderr:"; sed 's/^/      /' "$LG/devagent-shipped.err"

echo "-- V-G3: Patched copy (set_text) in $DAF_PATCHED (RPM file untouched)"
python3 - "$DAF" "$DAF_PATCHED" <<'PY'
import sys
src = open(sys.argv[1]).read()
old = "self._device_label.set_markup(device_name)"
assert src.count(old) == 1
open(sys.argv[2], "w").write(src.replace(old, "self._device_label.set_text(device_name)"))
PY
chmod 0644 "$DAF_PATCHED"
start_devagent "$DAF_PATCHED" "$LG/devagent-patched.err"

for pair in "1-10|amp|046a:002a Cherry Receiver SER456" "1-9|markup|$MARKUP_DESC"; do
  IFS='|' read -r port tag desc <<< "$pair"
  echo "   -- V-G3-$tag: port $port"
  sink
  publish "$port" "$desc" ':080650:'
  sleep 5
  qvm-device usb assign --ask --port "$VAULT" "$ATT:$port" 2>&1 | sed 's/^/   assign: /'
  sleep 2
  [ "$(nopen "$DEVAGENT")" -gt 0 ] && close_all "$DEVAGENT"
  unpublish "$port"; sleep 4
  publish "$port" "$desc" ':080650:'
  if wait_prompt "$DEVAGENT"; then
    sleep 0.5
    shot_now "$S/V-G3-patched-$tag.png" 'Device attachment'
    close_all "$DEVAGENT"
  else
    echo "   V-G3-$tag FAIL: no prompt!"
  fi
  unassign_port "$VAULT" "$port"
  unpublish "$port"; sleep 3
done
echo "   patched devagent stderr (expect empty):"; sed 's/^/      /' "$LG/devagent-patched.err"
start_devagent /usr/bin/qubes-device-agent "$LG/devagent-restored.err"

echo; echo "######## PART V-P: qrexec-policy-agent (true R1 timing + Down-arrow edge case)"
echo "-- V-P1: Prompt B over Prompt A with TRUE +0.30s Enter (no shot.sh sleep!)"
sink
call_rpc VP1-A e2e.VerDef
if wait_prompt "$AGENT"; then
  PA=$PW; TA=$PT
  echo "   A ($PA) focused at $TA; waiting until TA+2.0s"
  at "$TA" 2.0
  call_rpc VP1-B e2e.VerB
  if wait_prompt "$AGENT" "$PA"; then
    PB=$PW; TB=$PT
    echo "   B ($PB) took focus at $TB (delta from A: $(lat "$TA" "$TB"))"
    at "$TB" 0.30
    T_K1=$(now); k Return
    echo "   Sent Enter#1 at $(lat "$TB" "$T_K1") after B focus"
    sleep 0.25
    echo "   prompts open after Enter#1 (+0.30s): $(nopen "$AGENT") (expect 2!)"
    at "$TB" 1.35
    T_K2=$(now); k Return
    echo "   Sent Enter#2 at $(lat "$TB" "$T_K2") after B focus"
    sleep 0.30
    TA2=$(now)
    echo "   prompts open after Enter#2 (+1.35s): $(nopen "$AGENT") (expect 1!), active=$(active_win) (PA=$PA)"
    T_K3=$(now); k Return
    echo "   Sent Enter#3 at $(lat "$TA2" "$T_K3") after A regained focus (~+0.30s after B closed)"
    sleep 0.30
    echo "   prompts open after Enter#3: $(nopen "$AGENT") (expect 1!)"
    at "$TA2" 1.45
    T_K4=$(now); k Escape
    echo "   Sent Escape at $(lat "$TA2" "$T_K4") after A regained focus"
    sleep 0.5
    echo "   prompts open after Escape: $(nopen "$AGENT") (expect 0)"
  else
    echo "   V-P1 FAIL: prompt B did not take focus"
  fi
  [ "$(nopen "$AGENT")" -gt 0 ] && close_all "$AGENT"
else
  echo "   V-P1 FAIL: prompt A did not take focus"
fi
result_rpc VP1-A
result_rpc VP1-B
sleep 1

echo "-- V-P2: No-default-target prompt + Down + Return inside 1s guard"
sink
call_rpc VP2 e2e.VerNoDef
if wait_prompt "$AGENT"; then
  echo "   VP2 ($PW) focused at $PT"
  at "$PT" 0.25; k Down
  at "$PT" 0.45; T_K=$(now); k Return
  echo "   Sent Down+Return at $(lat "$PT" "$T_K") after focus"
  sleep 0.25
  echo "   prompts open after Down+Return inside guard: $(nopen "$AGENT") (expect 1)"
  at "$PT" 1.45; k Escape; sleep 0.5
  echo "   prompts open after Escape: $(nopen "$AGENT")"
  [ "$(nopen "$AGENT")" -gt 0 ] && close_all "$AGENT"
fi
result_rpc VP2
sleep 1

echo; echo "######## PART V-H: qubes-app-linux-input-proxy (InputMouse & InputTablet + EOF release)"
in_vm "$ATT" 'cat > /root/gen_input.py' < "$D/gen_input.py"

run_input_test(){
  local mode=$1 svc=$2
  echo "-- V-H-$mode: $svc"
  sink
  local before_sz before_mask after_mask
  before_sz=$(asuser stat -c %s "$SINKF" 2>/dev/null || echo 0)
  before_mask=$(asuser python3 - < "$D/xstate.py" 2>&1)
  echo "   X11 pointer state before: $before_mask"
  ( in_vm "$ATT" "qrexec-client-vm dom0 $svc /usr/bin/python3 /root/gen_input.py $mode 4" > "$LG/VH-$mode-att.log" 2>&1 ) &
  local HP=$!
  local EVD="" i
  for i in $(seq 1 60); do
    EVD=$(awk -v pat="e2e-ver-fake-$mode" '/^N: Name=/{n=$0} /^H: Handlers=/{ if (index(n, pat) > 0) { for (j=1;j<=NF;j++) if ($j ~ /^event/) print $j } }' /proc/bus/input/devices | head -1)
    [ -n "$EVD" ] && break
    sleep 0.1
  done
  echo "   uinput device: ${EVD:-none}"
  awk -v RS= -v pat="e2e-ver-fake-$mode" 'index($0, pat) > 0' /proc/bus/input/devices | sed 's/^/   /'
  if [ -n "$EVD" ]; then
    timeout 8 python3 "$D/rawev.py" "/dev/input/$EVD" 8 > "$LG/VH-$mode-rawev.log" 2>&1 &
    local RP1=$!
    timeout 8 libinput debug-events --device "/dev/input/$EVD" --show-keycodes > "$LG/VH-$mode-libinput.log" 2>&1 &
    local RP2=$!
    wait "$RP1" "$RP2" || true
  fi
  wait "$HP" || true
  sleep 0.5
  after_mask=$(asuser python3 - < "$D/xstate.py" 2>&1)
  local got
  got=$(asuser tail -c +$((before_sz+1)) "$SINKF" 2>/dev/null || true)
  echo "   rawev:"; sed 's/^/      /' "$LG/VH-$mode-rawev.log"
  echo "   libinput:"; grep -v '^\s*$' "$LG/VH-$mode-libinput.log" | cut -c1-160 | sed 's/^/      /'
  echo "   sender:"; sed 's/^/      /' "$LG/VH-$mode-att.log"
  echo "   sink terminal chars received: '${got}'"
  echo "   devices matching after EOF: $(grep -c "e2e-ver-fake-$mode" /proc/bus/input/devices || true)"
  echo "   X11 pointer state after EOF: $after_mask"
}

run_input_test mouse qubes.InputMouse
run_input_test tablet qubes.InputTablet

echo; echo "######## DONE $(ts)"
