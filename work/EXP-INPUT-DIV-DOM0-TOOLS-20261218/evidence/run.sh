#!/bin/bash
# EXP-INPUT-DIV-DOM0-TOOLS-20261218 live run on bare-metal Qubes OS 4.3.2 (perf2bm), under /root/e2e/LOCK and LOCK.display.
# Throwaway qubes: e2e-inpdiv-att (red, plays the compromised qube and the fake USB/input backend),
# e2e-inpdiv-vault (black) and e2e-inpdiv-work (blue). Temporary policy file 10-e2e-inpdiv.policy.
# Part P: qrexec-policy-agent prompt keystrokes (xdotool XTEST input on :0, the user's real session).
# Part G: qubes-device-agent prompt with a device name from the qube (shipped file, then a temporary set_text edit, reverted).
# Part H: qubes.InputMouse stream from the qube carrying key, scan, switch and LED events.
set -u
LANE=EXP-INPUT-DIV-DOM0-TOOLS-20261218
D=/root/e2e/INPDIV; S=$D/shots; LG=$D/logs; mkdir -p $S $LG
ATT=e2e-inpdiv-att; VAULT=e2e-inpdiv-vault; WORK=e2e-inpdiv-work
POL=/etc/qubes/policy.d/10-e2e-inpdiv.policy
DAF=$(ls /usr/lib/python3*/site-packages/qui/tools/qubes_device_agent.py)
SP=$(pgrep -u user -x xfce4-session | head -1)
SESSION_ENV="$(tr '\0' '\n' < /proc/$SP/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | tr '\n' ' ')"
asuser(){ runuser -u user -- env $SESSION_ENV "$@"; }
now(){ date +%s.%N | cut -c1-14; }
ts(){ date -u +%FT%TZ; }
note(){ echo "$(ts) $LANE $*" >> /root/e2e/SWAP.log; }
in_vm(){ timeout 120 qvm-run -p -u root "$1" "$2"; }
AGENT=$(pgrep -u user -f '/usr/bin/qrexec-policy-agent' | head -1)
SINKF=/tmp/e2e-inpdiv-sink.txt
T_START=$(date +%s)

active_win(){ asuser timeout 2 xdotool getactivewindow 2>/dev/null; }
win_pid(){ asuser timeout 2 xdotool getwindowpid "$1" 2>/dev/null; }
win_name(){ asuser timeout 2 xdotool getwindowname "$1" 2>/dev/null; }
ours(){ # the focused window is the sink terminal or one of the dom0 prompts
  local w p; w=$(active_win) || return 1; p=$(win_pid "$w")
  [ "$p" = "$AGENT" ] || [ "$p" = "${DEVAGENT:-x}" ] || [ "$(win_name "$w")" = E2E-INPDIV-SINK ]; }
k(){ if ours; then echo "   $(now) key $*"; asuser timeout 5 xdotool key "$@"; else echo "   $(now) SKIPPED key $* (focus not on our window: $(win_name $(active_win)))"; fi; }
typ(){ if ours; then echo "   $(now) type '$2' (delay $1 ms)"; asuser timeout 30 xdotool type --delay "$1" "$2"; else echo "   $(now) SKIPPED type (focus not ours)"; fi; }
sink(){ asuser timeout 5 xdotool search --name '^E2E-INPDIV-SINK$' windowactivate --sync >/dev/null 2>&1; sleep 0.3; }
wait_prompt(){ # wait_prompt <pid> [exclude-wid]: sets PW (window) and PT (time) when a window of <pid> has the focus
  local i w p; for i in $(seq 1 400); do w=$(active_win); p=$(win_pid "$w")
    if [ "$p" = "$1" ] && [ "$w" != "${2:-none}" ]; then PW=$w; PT=$(now); return 0; fi; sleep 0.02; done; PW=; PT=; return 1; }
at(){ python3 -c 'import sys,time; d=float(sys.argv[1])+float(sys.argv[2])-time.time(); time.sleep(max(0.0,d))' "$1" "$2"; }
nopen(){ asuser timeout 3 xdotool search --onlyvisible --pid "$1" 2>/dev/null | wc -l; }
close_all(){ local w; for w in $(asuser timeout 3 xdotool search --onlyvisible --pid "$1" 2>/dev/null); do
    asuser timeout 5 xdotool windowactivate --sync "$w" >/dev/null 2>&1; sleep 1.4; k Escape; sleep 0.6; done; }
call(){ # call <tag> <service>
  in_vm $ATT "rm -f /tmp/res.$1; (timeout 150 qrexec-client-vm @default $2 > /tmp/res.$1 2>&1; echo rc=\$? >> /tmp/res.$1) </dev/null >/dev/null 2>&1 & true"
  echo "   $(now) $1: $ATT called $2 with target @default"; }
result(){ local i r; for i in $(seq 1 40); do r=$(in_vm $ATT "cat /tmp/res.$1 2>/dev/null")
    case "$r" in *rc=*) echo "   RESULT $1: $(echo "$r" | tr '\n' ' ')"; return;; esac; sleep 0.5; done; echo "   RESULT $1: none after 20 s"; }
shot(){ bash /root/e2e/L2/shot.sh "$@" | sed 's/^/   shot: /'; }
lat(){ python3 -c 'import sys; print(f"{float(sys.argv[2])-float(sys.argv[1]):+.3f} s")' "$1" "$2"; }

DAF_BAK=$D/qubes_device_agent.py.orig
restart_devagent(){ # restart_devagent <stderr log>
  pkill -u user -f '/usr/bin/qubes-device-agent'; sleep 1
  asuser setsid -f python3 -c 'import os; os.closerange(3, 4096); os.execv("/usr/bin/python3", ["/usr/bin/python3", "/usr/bin/qubes-device-agent"])' > "$1" 2>&1 < /dev/null
  sleep 3; DEVAGENT=$(pgrep -n -u user -f '/usr/bin/qubes-device-agent')
  echo "   qubes-device-agent restarted, pid $DEVAGENT (all: $(pgrep -u user -f /usr/bin/qubes-device-agent | tr '\n' ' ')), socket: $(ls -la /var/run/qubes/device-agent.GUI 2>&1 | cut -c1-80)"; }

restore(){ [ -n "${RESTORED:-}" ] && return; RESTORED=1
  echo; echo "######## restore $(ts)"
  [ -n "$AGENT" ] && close_all $AGENT; [ -n "${DEVAGENT:-}" ] && close_all $DEVAGENT
  if [ -f $DAF_BAK ] && ! cmp -s $DAF_BAK $DAF; then cp -p $DAF_BAK $DAF; echo "   device agent file restored"; fi
  restart_devagent $LG/devagent-final.err
  v=$(rpm -V qubes-desktop-linux-manager qubes-core-qrexec qubes-input-proxy-receiver 2>&1); echo "   rpm -V qubes-desktop-linux-manager qubes-core-qrexec qubes-input-proxy-receiver: ${v:-clean}"
  rm -f $POL; echo "   policy file removed: $(ls $POL 2>&1 | cut -c1-80)"
  pkill -u user -f "focuslog.py" 2>/dev/null; pkill -u user -f 'E2E-INPDIV-SINK' 2>/dev/null
  asuser rm -f $SINKF
  qvm-shutdown --wait --timeout 60 $ATT $VAULT $WORK 2>/dev/null; qvm-remove -f $ATT $VAULT $WORK >/dev/null 2>&1
  echo "   throwaway qubes left: $(qvm-ls --raw-list | grep -cE "^($ATT|$VAULT|$WORK)$")"
  bash /root/e2e/L2/ssaver.sh on | sed 's/^/   screensaver back on: /'
  journalctl -u qubes-qrexec-policy-daemon --since "@$T_START" --no-pager 2>/dev/null | grep -E 'e2e|InputMouse' > $LG/policy-daemon.log
  journalctl -u qubesd --since "@$T_START" --no-pager 2>/dev/null | grep -i -E 'inpdiv|device|usb' | cut -c1-300 > $LG/qubesd.log
  note "END: rpm-V=${v:-clean}; policy file removed; throwaway qubes $ATT $VAULT $WORK removed; device agent restarted with the shipped file; LOCK and LOCK.display released (boot_id $(cat /proc/sys/kernel/random/boot_id))"; }
trap restore EXIT
trap 'exit 143' TERM

echo "== $(ts) $LANE live run"
echo "host: $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "packages: $(rpm -q qubes-core-qrexec qubes-desktop-linux-manager qubes-input-proxy-receiver qubes-core-dom0 qubes-usb-proxy-dom0 python3-qubesadmin xfwm4 xfce4-notifyd gtk3 qubes-gui-daemon | tr '\n' ' ')"
echo "screen: $(asuser timeout 5 xdotool getdisplaygeometry); window manager: $(asuser timeout 5 xprop -root _NET_SUPPORTING_WM_CHECK | cut -c1-80)"
echo "xfwm4 focus settings: $(asuser timeout 5 xfconf-query -c xfwm4 -l -v 2>/dev/null | grep -i -E 'focus|prevent|raise' | tr '\n' ';' | tr -s ' ')"
echo "policy agent pid $AGENT: $(tr '\0' ' ' < /proc/$AGENT/cmdline)"
echo "shipped device agent line: $(grep -n 'set_markup\|set_text' $DAF | tr '\n' ' ')"
note "START: throwaway qubes $ATT $VAULT $WORK (fedora-44-xfce, no netvm), temporary policy $POL, device agent file edited for one step and restored, xdotool input on :0; holding LOCK and LOCK.display (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))"
bash /root/e2e/L2/ssaver.sh off | sed 's/^/   screensaver off: /'
cp -p $DAF $DAF_BAK

cat > $POL <<'EOF'
e2e.InpDiv     *  e2e-inpdiv-att  @default          ask
e2e.InpDiv     *  e2e-inpdiv-att  e2e-inpdiv-vault  ask
e2e.InpDiv     *  e2e-inpdiv-att  e2e-inpdiv-work   ask
e2e.InpDivDef  *  e2e-inpdiv-att  @default          ask default_target=e2e-inpdiv-vault
e2e.InpDivDef  *  e2e-inpdiv-att  e2e-inpdiv-vault  ask
e2e.InpDivB    *  e2e-inpdiv-att  @default          ask default_target=e2e-inpdiv-work
e2e.InpDivB    *  e2e-inpdiv-att  e2e-inpdiv-work   ask
qubes.InputMouse * e2e-inpdiv-att dom0 allow
EOF
echo "policy file:"; sed 's/^/   /' $POL
for v in "$ATT red" "$VAULT black" "$WORK blue"; do set -- $v
  qvm-ls --raw-list | grep -qx $1 || qvm-create -q --class AppVM --template fedora-44-xfce --label $2 $1
  qvm-prefs $1 netvm ''; qvm-prefs $1 maxmem 800
  qvm-check -q --running $1 2>/dev/null || qvm-start -q $1 || { echo "$1 start failed"; exit 1; }
done
sleep 10
for v in $VAULT $WORK; do in_vm $v 'sh -s' < $D/svc.sh; done
echo "   running qubes: $(qvm-ls --raw-list --running | tr '\n' ' ')"

asuser setsid xfce4-terminal --disable-server --title E2E-INPDIV-SINK --geometry 80x10+0+0 -x sh -c "stty -icanon -echo; exec cat >> $SINKF" >/dev/null 2>&1 < /dev/null &
sleep 4
asuser setsid python3 $D/focuslog.py $LG/focus.log 3000 >/dev/null 2>&1 < /dev/null &
sleep 1; sink
echo "   sink terminal focused: $(win_name $(active_win))"
shot $S/00-desktop-at-start.png

echo; echo "######## P: qrexec-policy-agent prompt, default_target set (e2e.InpDivDef, target $VAULT preselected)"
dtest(){ # dtest <tag> <offset> <keys...>: keys at <offset> s after the prompt has the focus
  local tag=$1 off=$2; shift 2
  echo "-- $tag: keys '$*' at +$off s"; sink; local t0=$(now); call $tag e2e.InpDivDef
  if ! wait_prompt $AGENT; then echo "   no prompt got the focus within 8 s"; result $tag; return; fi
  echo "   prompt $PW has the focus $(lat $t0 $PT) after the call"
  at $PT $off; k "$@"; sleep 0.8
  echo "   prompts open 0.8 s after the keys: $(nopen $AGENT)"
  [ "$(nopen $AGENT)" -gt 0 ] && { echo "   closing with Escape after the guard"; close_all $AGENT; }
  result $tag; sleep 1; }
dtest D1-enter-0.3 0.3 Return
dtest D2-enter-1.3 1.3 Return
dtest D3-space-1.3 1.3 space
dtest D4-alt-o-1.3 1.3 alt+o
dtest D5-tab-enter-1.3 1.3 Tab Return
dtest D6-tab-space-1.3 1.3 Tab space
dtest D7-x-enter-1.3 1.3 x Return
dtest D8-kp-enter-1.3 1.3 KP_Enter

echo; echo "######## P: no default_target (e2e.InpDiv, targets $VAULT and $WORK)"
echo "-- N1: the whole name typed inside the 1 s guard, Enter at once, a second Enter at +1.6 s"
sink; t0=$(now); call N1 e2e.InpDiv
if wait_prompt $AGENT; then echo "   prompt $PW has the focus $(lat $t0 $PT) after the call"
  typ 15 "$VAULT"; k Return; echo "   typed and Enter done at $(lat $PT $(now)) after focus"; sleep 0.3
  echo "   prompts open: $(nopen $AGENT)"; shot $S/N1-name-typed-in-guard.png
  at $PT 1.6; [ "$(nopen $AGENT)" -gt 0 ] && k Return; sleep 0.8; echo "   prompts open after the second Enter: $(nopen $AGENT)"
  [ "$(nopen $AGENT)" -gt 0 ] && close_all $AGENT; fi
result N1; sleep 1
echo "-- N2: a prefix ($(echo $VAULT | cut -c1-12)) typed at +1.2 s, then Enter"
sink; call N2 e2e.InpDiv
if wait_prompt $AGENT; then at $PT 1.2; typ 30 "$(echo $VAULT | cut -c1-12)"; sleep 0.4; shot $S/N2-prefix-typed.png; k Return; sleep 0.8
  echo "   prompts open after Enter: $(nopen $AGENT)"; [ "$(nopen $AGENT)" -gt 0 ] && close_all $AGENT; fi
result N2; sleep 1
echo "-- N3: a substring (vau) typed at +1.2 s, then Enter"
sink; call N3 e2e.InpDiv
if wait_prompt $AGENT; then at $PT 1.2; typ 30 "vau"; sleep 0.4; shot $S/N3-substring-typed.png; k Return; sleep 0.8
  echo "   prompts open after Enter: $(nopen $AGENT)"; [ "$(nopen $AGENT)" -gt 0 ] && close_all $AGENT; fi
result N3; sleep 1
echo "-- N4: where keystrokes go when the prompt appears while the user types in a dom0 terminal"
sink; before=$(asuser stat -c %s $SINKF 2>/dev/null || echo 0)
TEXT="the quick brown fox jumps over the lazy dog 0123456789"
( asuser timeout 30 xdotool type --delay 60 "$TEXT" ) & TP=$!
sleep 0.5; call N4 e2e.InpDiv
wait_prompt $AGENT && echo "   prompt $PW has the focus at $PT"
wait $TP; echo "   typing finished at $(now)"; sleep 0.3; shot $S/N4-keystrokes-split.png
close_all $AGENT; result N4
got=$(asuser tail -c +$((before+1)) $SINKF); echo "   terminal received ${#got} of ${#TEXT} characters: '$got'"
sleep 1

echo; echo "######## P: two genuine prompts (A: e2e.InpDivDef -> $VAULT, B: e2e.InpDivB -> $WORK)"
sink; call R1-A e2e.InpDivDef
if wait_prompt $AGENT; then PA=$PW; TA=$PT; echo "   prompt A $PA has the focus"; at $TA 2.0
  call R1-B e2e.InpDivB
  if wait_prompt $AGENT $PA; then echo "   prompt B $PW took the focus from A $(lat $TA $PT) after A"; shot $S/R1-B-over-A.png
    at $PT 0.3; k Return; sleep 0.3; echo "   prompts open after Enter at +0.3: $(nopen $AGENT)"
    at $PT 1.3; k Return; sleep 0.8; echo "   prompts open after Enter at +1.3: $(nopen $AGENT), focus now: $(win_name $(active_win)) pid $(win_pid $(active_win))"
    at $PT 2.4; k Return; sleep 0.8; echo "   prompts open after a third Enter at +2.4 (1.1 s after B closed): $(nopen $AGENT)"
  fi
  [ "$(nopen $AGENT)" -gt 0 ] && close_all $AGENT; fi
result R1-A; result R1-B; sleep 1

echo; echo "######## P: six concurrent prompts from one qube"
sink; for i in 1 2 3 4 5 6; do call F$i e2e.InpDiv; done
sleep 8; echo "   prompts open: $(nopen $AGENT); focus: $(win_name $(active_win)) pid $(win_pid $(active_win))"
shot $S/F-six-prompts.png
close_all $AGENT; for i in 1 2 3 4 5 6; do result F$i; done; sleep 1

echo; echo "######## G: qubes-device-agent prompt with a device name set by the backend qube"
publish(){ in_vm $ATT "qubesdb-write /qubes-usb-devices/$1/desc \"$2\" /qubes-usb-devices/$1/usb-ver 2 /qubes-usb-devices/$1/interfaces \"$3\" /qubes-usb-devices \"\""; }
unpublish(){ in_vm $ATT "qubesdb-rm /qubes-usb-devices/$1/; qubesdb-write /qubes-usb-devices \"\""; }
gtest(){ # gtest <build> <tag> <port> <desc>
  local b=$1 tag=$2 port=$3 desc=$4
  echo "-- $b/$tag: port $port, desc $desc"
  publish $port "$desc" ':080650:'; sleep 6
  echo "   dom0 lists: $(qvm-device usb list 2>/dev/null | grep "$ATT:$port" | cut -c1-200)"
  for f in $VAULT $WORK; do qvm-device usb assign --ask --port $f $ATT:$port 2>&1 | sed 's/^/   assign: /'
    sleep 3; [ "$(nopen $DEVAGENT)" -gt 0 ] && { echo "   a prompt opened right after assigning to $f"; close_all $DEVAGENT; }; done
  unpublish $port; sleep 5; publish $port "$desc" ':080650:'
  if wait_prompt $DEVAGENT; then echo "   device prompt $PW has the focus"; sleep 0.5
    shot $S/G-$b-$tag.png 'Device attachment'; at $PT 3.5; k Escape; sleep 1
  else echo "   no device prompt took the focus within 8 s"; fi
  [ "$(nopen $DEVAGENT)" -gt 0 ] && close_all $DEVAGENT
  sleep 2; echo "   attached after the prompt: $(qvm-device usb list 2>/dev/null | grep "$ATT:$port" | cut -c1-200)"
  for f in $VAULT $WORK; do qvm-device usb unassign $f $ATT:$port 2>&1 | sed 's/^/   unassign: /'; done
  unpublish $port; sleep 4; }
restart_devagent $LG/devagent-shipped.err
gtest shipped markup 1-9 "dead:beef Evil <span\x20foreground='red'\x20size='xx-large'>TRUSTED\x20DOM0\x20DEVICE</span> SER123"
gtest shipped amp 1-10 '046a:002a Cherry Receiver SER456'
gtest shipped plain 1-11 '0781:5583 SanDisk Ultra\x20Fit SER789'
echo "   shipped agent stderr:"; grep -v '^$' $LG/devagent-shipped.err | cut -c1-240 | sed 's/^/      /'
python3 - $DAF <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
old = "self._device_label.set_markup(device_name)"
assert s.count(old) == 1, "pattern not found"
open(p, "w").write(s.replace(old, "self._device_label.set_text(device_name)"))
PY
echo "   temporary edit: $(grep -n '_device_label.set_' $DAF)"
restart_devagent $LG/devagent-settext.err
gtest settext markup 1-9 "dead:beef Evil <span\x20foreground='red'\x20size='xx-large'>TRUSTED\x20DOM0\x20DEVICE</span> SER123"
gtest settext amp 1-10 '046a:002a Cherry Receiver SER456'
gtest settext plain 1-11 '0781:5583 SanDisk Ultra\x20Fit SER789'
echo "   set_text agent stderr:"; grep -v '^$' $LG/devagent-settext.err | cut -c1-240 | sed 's/^/      /'
cp -p $DAF_BAK $DAF; echo "   restored: $(grep -n '_device_label.set_' $DAF); rpm -V: $(rpm -V qubes-desktop-linux-manager 2>&1 || true)"
restart_devagent $LG/devagent-restored.err

echo; echo "######## H: qubes.InputMouse stream from $ATT with key, scan, switch and LED events"
sink; before=$(asuser stat -c %s $SINKF 2>/dev/null || echo 0)
in_vm $ATT 'cat > /root/gen_mouse.py' < $D/gen_mouse.py
( in_vm $ATT "qrexec-client-vm dom0 qubes.InputMouse /usr/bin/python3 /root/gen_mouse.py 4" > $LG/H-att.log 2>&1 ) & HP=$!
EVD=
for i in $(seq 1 60); do
  EVD=$(awk '/^N: Name=/{n=$0} /^H: Handlers=/{ if (n ~ /inpdiv/) { for (i=1;i<=NF;i++) if ($i ~ /^event/) print $i } }' /proc/bus/input/devices | head -1)
  [ -n "$EVD" ] && break; sleep 0.1; done
echo "   uinput device: ${EVD:-none}"
awk -v RS= '/inpdiv/' /proc/bus/input/devices | sed 's/^/   /'
if [ -n "$EVD" ]; then
  timeout 9 python3 $D/rawev.py /dev/input/$EVD 9 > $LG/H-raw-events.log 2>&1 & RP1=$!
  timeout 9 libinput debug-events --device /dev/input/$EVD --show-keycodes > $LG/H-libinput.log 2>&1 & RP2=$!
  wait $RP1 $RP2
fi
wait $HP
echo "   events the dom0 device delivered (raw evdev):"; sed 's/^/      /' $LG/H-raw-events.log
echo "   libinput view:"; grep -v -E '^\s*$' $LG/H-libinput.log | cut -c1-160 | sed 's/^/      /'
echo "   sender side:"; sed 's/^/      /' $LG/H-att.log
got=$(asuser tail -c +$((before+1)) $SINKF); echo "   terminal received during H: '${got}'"
echo "   device gone afterwards: $(grep -c inpdiv /proc/bus/input/devices)"
echo "   xinput-free check of buttons held: $(asuser timeout 5 xdotool getmouselocation 2>&1)"

echo; echo "######## end $(ts)"
