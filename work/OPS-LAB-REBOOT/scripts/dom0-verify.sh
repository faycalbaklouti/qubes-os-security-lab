#!/bin/bash
# OPS-LAB-REBOOT (resume): read-only post-reboot checks in the main lab dom0.
# Runs in dom0 through the LABMUX SSH path. Changes nothing in dom0 or in the qubes;
# the qvm-run part only reads state and makes outbound HTTPS requests.
export LC_ALL=C
sec() { printf '\n### %s\n' "$*"; }

sec "dom0 identity"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "uname -r: $(uname -r)"
echo "now: $(date -u +%FT%TZ)"
uptime
xl info | grep -E '^(xen_version|xen_extra|xen_commandline|nr_cpus|total_memory|free_memory)'
echo "dom0 /proc/cmdline: $(cat /proc/cmdline)"

sec "boot history (journalctl --list-boots, last 3)"
journalctl --list-boots --no-pager | tail -3
sec "kernel of the previous boot and of this boot (kernel journal)"
echo "boot -1: $(journalctl -b -1 -k --no-pager -o cat | grep -m1 'Linux version' | cut -c1-90)"
echo "boot  0: $(journalctl -b 0 -k --no-pager -o cat | grep -m1 'Linux version' | cut -c1-90)"

sec "shutdown of the previous boot (journal from 21:57 UTC, when the reboot was requested)"
since="2026-12-12 21:57:00 UTC"
echo "journal lines in the window: $(journalctl -b -1 --since "$since" --no-pager -o cat | wc -l)"
echo "-- timeouts, kills, failures, emergency in the window (empty = none):"
journalctl -b -1 --since "$since" --no-pager -o short-iso | grep -E -i 'timed out|killing process|sigkill|failed to stop|watchdog|emergency' | head -8
echo "-- qubes-vm@ / qubesd stop lines:"
journalctl -b -1 --since "$since" --no-pager -o short-iso | grep -E 'Stopp(ing|ed) (qubes-vm@|qubesd)' | head -10
echo "-- last lines of the previous boot:"
journalctl -b -1 --no-pager -o short-iso | tail -4

sec "GRUB default and kernels"
grub2-editenv list
grep -n -m2 "Loading Linux" /boot/grub2/grub.cfg
rpm -q kernel kernel-qubes-vm | sort
ls /var/lib/qubes/vm-kernels/
echo "qubes-prefs default_kernel: $(qubes-prefs default_kernel)"
echo "qubes-prefs clockvm: $(qubes-prefs clockvm)"

sec "kernel prefs of the system qubes (D = default value, - = set explicitly)"
for v in sys-net sys-firewall sys-usb sys-whonix; do
  printf '%-13s %s\n' "$v" "$(qvm-prefs "$v" | grep -E '^kernel ' | tr -s ' ')"
done
for p in virt_mode qrexec_timeout memory; do echo "sys-net $p: $(qvm-prefs sys-net $p)"; done

sec "running domains"
qvm-ls --raw-data --fields NAME,STATE,CLASS,KERNEL,NETVM | grep -v '|Halted|'
xl list

sec "lab lock and dom0 package swap log"
if fuser -v /root/e2e/LOCK 2>&1; then :; else echo "no process holds /root/e2e/LOCK"; fi
tail -2 /root/e2e/SWAP.log

sec "systemd state in dom0"
echo "is-system-running: $(systemctl is-system-running)"
systemctl --failed --no-legend --plain
for u in qubesd sshd lab-virtio-sshd serial-getty@hvc1; do echo "$u: $(systemctl is-active $u)"; done

sec "qubes-vm@ units (journal)"
journalctl -b 0 --no-pager -o short-iso -u qubes-vm@sys-net -u qubes-vm@sys-firewall | grep -E 'Starting|Started|Failed|Error' | head -8
for b in -1 0; do
  for u in sys-usb sys-whonix; do
    echo "boot $b qubes-vm@$u: $(journalctl -b $b --no-pager -o cat -u qubes-vm@$u | grep -E '^Error' | tail -1)"
  done
done

sec "sys-net guest console in this boot (xenconsoled timestamps)"
f=/var/log/xen/console/guest-sys-net.log
n=$(grep -a -n 'Linux version' "$f" | tail -1 | cut -d: -f1)
echo "line of the last 'Linux version' in $f: $n"
tail -n +"$n" "$f" | grep -a -E 'Linux version|APIC: Switch to symmetric|Run /init|Reached target .*(Basic|Multi-User)' | head -8 | cut -c1-200

sec "rpm -Va baseline: before vs after the reboot"
ls -l --time-style=+%FT%T%z /root/e2e/rpmVa-pre-reboot-20261212.txt /root/e2e/rpmVa-post-reboot-20261212.txt
sha256sum /root/e2e/rpmVa-pre-reboot-20261212.txt /root/e2e/rpmVa-post-reboot-20261212.txt
wc -l /root/e2e/rpmVa-pre-reboot-20261212.txt /root/e2e/rpmVa-post-reboot-20261212.txt
diff /root/e2e/rpmVa-pre-reboot-20261212.txt /root/e2e/rpmVa-post-reboot-20261212.txt && echo RPMVA_UNCHANGED

for v in sys-net sys-firewall; do
sec "inside $v (qvm-run -u root)"
qvm-run -p --no-gui -u root "$v" 'bash -s' <<'VMEOF' 2>&1
export LC_ALL=C
echo "uname -r: $(uname -r)"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "uptime: $(uptime)"
echo "is-system-running: $(systemctl is-system-running)"
systemctl --failed --no-legend --plain
echo "kernel log lines at err or worse: $(dmesg --level=emerg,alert,crit,err | wc -l)"
dmesg --level=emerg,alert,crit,err | head -5
ip -4 -o addr show scope global | awk '{print "addr:", $2, $4}'
ip -4 route | sed 's/^/route4: /'
ip -6 route show default | sed 's/^/route6: /'
grep -E '^nameserver' /etc/resolv.conf
command -v curl >/dev/null || echo "curl: not installed"
t0=$(date +%s.%N); a=$(getent ahostsv4 deb.debian.org | head -1); t1=$(date +%s.%N)
echo "getent ahostsv4 deb.debian.org: ${a:-<none>} ($(awk -v a="$t0" -v b="$t1" 'BEGIN{printf "%.2f", b-a}')s)"
for fam in -4 -6 default; do
  opt=$fam; [ "$fam" = default ] && opt=
  out=$(curl $opt -sS -o /dev/null --max-time 20 -w 'http=%{http_code} remote=%{remote_ip} time=%{time_total}s' https://deb.debian.org/ 2>&1); rc=$?
  echo "curl $fam https://deb.debian.org/ -> rc=$rc $out"
done
VMEOF
echo "qvm-run rc=$?"
done
