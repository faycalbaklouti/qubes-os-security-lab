
set -u
D=/root/completion-20261212/EXP-U27-ver; mkdir -p $D/runs $D/tools
exec > >(tee -a $D/create.log) 2>&1
echo "== $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) create test qubes"
ps -eo pid,etimes,args | grep -E "qubes-dom0-update|dnf" | grep -v grep | cut -c1-200
for q in sys-usb sys-whonix; do qvm-check --running $q >/dev/null 2>&1 && { timeout 150 qvm-shutdown --wait $q; echo "shutdown $q rc=$?"; }; done
mk() { # name netvm provides_network
  qvm-check $1 >/dev/null 2>&1 && { echo "$1 exists"; return; }
  qvm-create --class AppVM --template fedora-44-xfce --label gray $1 && echo "created $1"
  qvm-prefs $1 provides_network $3
  qvm-prefs $1 netvm "$2"
  qvm-prefs $1 memory 600; qvm-prefs $1 maxmem 0; qvm-prefs $1 vcpus 2
  qvm-prefs $1 qrexec_timeout 600; qvm-prefs $1 autostart False
}
mk e2e-u27v-up "" True
mk e2e-u27v-fw e2e-u27v-up True
mk e2e-u27v-c1 e2e-u27v-fw False
for q in e2e-u27v-up e2e-u27v-fw e2e-u27v-c1; do s=$(date +%s); timeout 500 qvm-start $q; echo "start $q rc=$? $(( $(date +%s)-s ))s"; done
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,IP,MEMORY,VIRT_MODE | grep -E "e2e-u27v|sys-" | tr '|' '\t'
xl info | grep free_memory
echo CREATE_DONE
