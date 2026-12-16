#!/bin/bash
# Live check in dom0: one throwaway qube from fedora-44-xfce gets the qube
# packages of each build in turn (base, fix, base again). For each build:
# normal use against dom0's stock daemon, then the qube's own daemon with
# failmalloc.so (malloc(2999) returns NULL) and a 2999-byte qubesdb-write.
# usage: live.sh <dir with base/ fix/ rpm dirs and failmalloc.so>
set -u
dir=$1
q=e2e-rv3q89
inq() { qvm-run -q --pass-io -u root "$q" "$1"; }
big=$(head -c 2999 /dev/zero | tr '\0' x)

echo "== setup $(date -u +%FT%TZ)"
echo "dom0: $(rpm -q qubes-db-dom0) $(xl info | awk '/xen_version/ {print "xen", $3}')" \
     "ksm run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
qvm-create -q --class AppVM --template fedora-44-xfce --label red \
    --property netvm= "$q" || exit 1
qvm-start -q "$q" || exit 1
inq 'mkdir -p /root/rv3 /usr/local/lib'
for f in "$dir"/failmalloc.so "$dir"/base/*.rpm "$dir"/fix/*.rpm; do
    sub=$(basename "$(dirname "$f")")
    [ "$sub" = "$(basename "$dir")" ] && sub=.
    inq "mkdir -p /root/rv3/$sub && cat > /root/rv3/$sub/$(basename "$f")" < "$f"
done

arm() {
    local name=$1 rpms=$2
    echo
    echo "== $name: qube packages from $rpms/"
    inq "rpm -Uvh --force --nodeps /root/rv3/$rpms/*.rpm > /dev/null 2>&1; rpm -q qubes-db qubes-db-vm"
    inq "sha256sum /usr/bin/qubesdb-daemon | cut -c1-16; systemctl restart qubes-db; sleep 2; systemctl is-active qubes-db"
    echo "-- normal use"
    qubesdb-write -d "$q" /rv3/dom0 "hello-$name"
    echo "qube reads dom0 write: $(inq 'qubesdb-read /rv3/dom0')"
    inq "qubesdb-write /rv3/vm vm-$name && qubesdb-write /rv3/empty ''"
    echo "dom0 reads qube write: $(qubesdb-read -d "$q" /rv3/vm), empty value: '$(qubesdb-read -d "$q" /rv3/empty)'"
    inq 'timeout 15 qubesdb-watch -n 1 /rv3-w > /root/rv3/watch.out 2>&1 & true'
    sleep 2
    qubesdb-write -d "$q" /rv3-w fired
    sleep 2
    echo "watch fired in qube: $(inq 'cat /root/rv3/watch.out')"
    inq 'qubesdb-rm /rv3/'
    echo "after qube rm: qube $(inq 'qubesdb-list /rv3/ | wc -l') entries, dom0 $(qubesdb-list -d "$q" /rv3/ | wc -l) entries"
    qubesdb-write -d "$q" /rv3/dom0 "again-$name"
    inq 'systemctl restart qubes-db; sleep 2'
    echo "after restarting the qube's qubes-db (resync from dom0): /name=$(inq 'qubesdb-read /name') /rv3/dom0=$(inq 'qubesdb-read /rv3/dom0')"
    echo "-- value allocation fails in the qube's daemon"
    inq "cp /root/rv3/failmalloc.so /usr/local/lib/ && mkdir -p /run/systemd/system/qubes-db.service.d && printf '[Service]\nEnvironment=LD_PRELOAD=/usr/local/lib/failmalloc.so\nRestart=no\n' > /run/systemd/system/qubes-db.service.d/failmalloc.conf && systemctl daemon-reload && systemctl restart qubes-db; sleep 2; systemctl is-active qubes-db"
    inq "qubesdb-write /rv3/big $big; echo qubesdb-write exit=\$?"
    sleep 2
    inq "systemctl show qubes-db -p ActiveState -p ExecMainCode -p ExecMainStatus | tr '\n' ' '; echo; journalctl -q -u qubes-db --since -20s -o cat | grep -E 'failmalloc|malloc\\(3\\)|status=|code=|SEGV|dumped' | tail -6"
    inq 'rm -f /run/systemd/system/qubes-db.service.d/failmalloc.conf; systemctl daemon-reload; systemctl reset-failed qubes-db; systemctl restart qubes-db; sleep 2; systemctl is-active qubes-db'
    echo "recovered: /name=$(inq 'qubesdb-read /name')"
}

arm base base
arm fix fix
arm base-again base

echo
echo "== cleanup"
qvm-shutdown -q --wait --timeout 60 "$q"; echo "shutdown exit=$?"
qvm-remove -q -f "$q"; echo "removed exit=$?"
echo "== done $(date -u +%FT%TZ)"
