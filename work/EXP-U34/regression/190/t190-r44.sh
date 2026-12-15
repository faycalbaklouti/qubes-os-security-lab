#!/bin/bash
K=/root/completion-20261212/EXP-U34/190; L=$K/t190-r44.log
A=e2e-u34-ca; Bq=e2e-u34-cb; XA=/run/lightdm/user/xauthority
asuser(){ runuser -u user -- env DISPLAY=:0 XAUTHORITY=$XA "$@"; }
act_key(){ local W; W=$(asuser timeout 5 xdotool search --name "$1" | head -1); asuser timeout 5 xdotool windowactivate --sync $W; sleep 0.5; asuser timeout 5 xdotool key --clearmodifiers $2; }
clipfiles(){ ls -la /var/run/qubes/qubes-clipboard.* | awk '{print "    ", $1, $5, $NF}'; echo "     metadata: $(tr '\n' ' ' < /var/run/qubes/qubes-clipboard.bin.metadata 2>/dev/null | cut -c1-300)"; }
start_guid(){ asuser /usr/bin/qvm-start-daemon $1 >/dev/null 2>&1; sleep 3; echo "   guid $1 pid $(pgrep -f "qubes-guid -N $1 " | head -1)"; }
shot_point(){ echo "SHOT_POINT $1"; sleep 12; }
case_run(){ # $1 tag, $2.. source args
  qvm-run -p -q $A 'pkill -f l2e_clip.py'; qvm-run -p -q $Bq 'pkill -f l2e_clip.py'; sleep 1
  qvm-run -p -q $A "(python3 /home/user/l2e_clip.py ${*:2} > /tmp/src.log 2>&1 &)"
  qvm-run -p -q $Bq "(python3 /home/user/l2e_clip.py dst > /tmp/dst.log 2>&1 &)"; sleep 15
  echo "   source: $(qvm-run -p $A 'cat /tmp/src.log')"
  rm -f /var/run/qubes/qubes-clipboard.bin /var/run/qubes/qubes-clipboard.bin.*
  act_key L2E-SRC ctrl+shift+c
  for i in $(seq 1 45); do [ -s /var/run/qubes/qubes-clipboard.bin.source ] && break; sleep 1; done
  sleep 2; echo "   after Ctrl+Shift+C in $A:"; clipfiles
  GB=$(pgrep -f "qubes-guid -N $Bq " | head -1)
  act_key L2E-DST ctrl+shift+v
  for i in $(seq 1 30); do kill -0 $GB 2>/dev/null || break; [ ! -s /var/run/qubes/qubes-clipboard.bin.source ] && sleep 3 && break; sleep 1; done
  sleep 2
  echo "   after Ctrl+Shift+V in $Bq: guid of $Bq (pid $GB) alive: $(kill -0 $GB 2>/dev/null && echo yes || echo NO)"
  echo "   $Bq clipboard log:"; qvm-run -p $Bq 'tail -n 3 /tmp/dst.log' | sed 's/^/     /'
  grep -h "qubes-guid\|$Bq\|rror" /var/log/qubes/guid.$Bq.log 2>/dev/null | tail -n 4 | sed 's/^/   guid.log: /'
  shot_point 190-r44-$1
}
{
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) (nested lab u34, KSM on at L0) qubes-gui-daemon#190 large clipboard image paste"
rpm -q qubes-gui-daemon qubes-gui-dom0; sha256sum /usr/bin/qubes-guid
grep -rhE 'max_clipboard_image_size|max_clipboard_size' /etc/qubes/guid.conf 2>/dev/null | grep -v '^\s*#' || echo "guid.conf: clipboard limits at their defaults"
for v in $A $Bq; do qvm-check -q $v 2>/dev/null || qvm-create -q -t fedora-44-xfce -l red --prop netvm= --prop memory=800 --prop maxmem=800 $v; done
qvm-start -q $A; qvm-start -q $Bq
for v in $A $Bq; do qvm-run -p $v "cat > /home/user/l2e_clip.py" < $K/l2e_clip.py; echo "$v: $(qvm-run -p $v 'rpm -q qubes-gui-agent')"; done
for v in $A $Bq; do start_guid $v; done
echo; echo "######## installed build (R4.4 stock)"
echo "-- 2560x1600 image (16,384,000 bytes RGBA)"; case_run stock-2560x1600 src 2560 1600
echo; echo "######## normal use on the installed build: small image and text"
pkill -f "qubes-guid -N $Bq "; sleep 1; start_guid $Bq
echo "-- 400x300 image"; case_run stock-400x300 src 400 300
echo "-- text"; case_run stock-text srct "hello from e2e-u34-ca"
for v in $A $Bq; do qvm-kill $v >/dev/null 2>&1; done; sleep 3; for v in $A $Bq; do qvm-remove -f $v >/dev/null 2>&1; done
echo "== done $(date -u +%FT%TZ); qubes left: $(qvm-ls --raw-list | grep -cE "^($A|$Bq)$")"
} > $L 2>&1
