#!/bin/bash
# dom0 runner: a throwaway qube exports 16 grant pages with gntalloc; each probe build maps them
# with vm-memory's lazy grant mapping and runs one case per process, so a crash ends one case only.
set -u
VM=work
D=$WORK
cd $D
echo "Date (UTC): $(date -u +%FT%TZ)"
echo "Host: bare-metal Qubes OS $(cut -d' ' -f3 /etc/qubes-release), $(uname -r), $(xl info | grep xen_version | tr -s ' ')"
echo "KSM run: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo absent)"
sha256sum probe-* | sed 's/  / /'
qvm-kill -q $VM >/dev/null 2>&1; qvm-remove -f $VM >/dev/null 2>&1
qvm-create -q --class AppVM --template fedora-44-xfce --label red $VM
qvm-prefs -q $VM netvm ''
qvm-prefs -q $VM memory 800
qvm-prefs -q $VM maxmem 800
qvm-start -q $VM
qvm-run -q --pass-io -u root $VM 'cat > /tmp/gnt_export.py' < gnt_export.py
qvm-run -q -u root $VM "systemd-run -q --unit=gnt-export sh -c 'python3 -u /tmp/gnt_export.py 16 > /tmp/gnt.out 2>&1'"
for i in $(seq 30); do
  READY=$(qvm-run -q --pass-io -u root $VM 'cat /tmp/gnt.out' 2>/dev/null | grep READY)
  [ -n "$READY" ] && break; sleep 1
done
DOMID=$(xl domid $VM)
read -r _ GREF COUNT CONTIG <<< "$READY"
echo "Guest $VM domid=$DOMID exported grants: first_gref=$GREF count=$COUNT contiguous=$CONTIG"
guest_read() { qvm-run -q --pass-io -u root $VM "echo '$1 $2' > /tmp/gq; cat /tmp/gr"; }
for v in stock branch reverted; do
  echo; echo "=== $v ==="
  guest_read reset 0 >/dev/null
  for c in read_magic write_obj copy_out host_address atomic atomic_ref array_cross_page empty_page_aligned overlap_copy; do
    timeout 20 ./probe-$v $c $DOMID $GREF $COUNT > out.txt 2>&1; rc=$?
    out=$(tr -d '\0' < out.txt | grep -v 'dumped core')
    case $rc in 0) st="exit 0";; 139) st="SIGSEGV";; 134) st="SIGABRT";; 101) st="panic";; *) st="exit $rc";; esac
    printf '[%-8s %-18s] %-7s | %s\n' "$v" "$c" "$st" "$(echo "$out" | tr '\n' ' ' | cut -c1-200)"
    case $c in
      atomic) echo "    guest memory at 0x200, 4 bytes: $(guest_read 0x200 4)";;
      array_cross_page) echo "    guest memory at 0xff0, 32 bytes: $(guest_read 0xff0 32)";;
    esac
  done
done
qvm-kill -q $VM; qvm-remove -f $VM >/dev/null 2>&1
qvm-ls --raw-list | grep -c "^$VM$" | sed 's/^/remaining qubes named '$VM': /'
