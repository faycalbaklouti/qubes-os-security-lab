
set -u
D=/root/completion-20261212/EXP-U27-ver; mkdir -p $D/runs $D/tools
echo "== $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id): lab preparation"
# wait until the autostart of the system qubes has settled, then stop them: the tests use only my own three qubes
for i in $(seq 1 60); do n=$(qvm-ls --raw-data --fields NAME,STATE | grep -c Transient); [ "$n" = 0 ] && break; sleep 5; done
for q in sys-whonix sys-firewall sys-usb sys-net; do qvm-prefs $q autostart False; done
for q in sys-whonix sys-firewall sys-usb sys-net; do qvm-check --running $q >/dev/null 2>&1 && { timeout 120 qvm-shutdown --wait $q || timeout 60 qvm-kill $q; echo "stopped $q rc=$?"; }; done
s=$(date +%s); qvm-clone fedora-44-xfce e2e-u27v-tpl; echo "clone rc=$? $(( $(date +%s)-s ))s"
mk() { # name netvm provides_network
  qvm-check $1 >/dev/null 2>&1 && { echo "$1 exists"; return; }
  qvm-create --class AppVM --template e2e-u27v-tpl --label gray $1 && echo "created $1"
  qvm-prefs $1 provides_network $3
  qvm-prefs $1 netvm "$2"
  qvm-prefs $1 memory 800; qvm-prefs $1 maxmem 0; qvm-prefs $1 vcpus 2
  qvm-prefs $1 qrexec_timeout 600; qvm-prefs $1 autostart False
}
mk e2e-u27v-up "" True
mk e2e-u27v-fw e2e-u27v-up True
mk e2e-u27v-c1 e2e-u27v-fw False
for q in e2e-u27v-up e2e-u27v-fw e2e-u27v-c1; do s=$(date +%s); timeout 500 qvm-start $q; echo "start $q rc=$? $(( $(date +%s)-s ))s"; done
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,IP,MEMORY,VIRT_MODE | grep -E "e2e-u27v|sys-" | tr '|' '\t'
xl info | grep free_memory
echo CREATE_DONE
