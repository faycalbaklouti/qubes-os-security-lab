#!/bin/bash
# REV-1047-BEN, R4.4 lab: listing sessions interleaved, final revision and PR head package, twice each (run as root in dom0).
# Before each session, the test devices sys-usb:sdd and sys-usb:sde are detached from any frontend, so each session starts alike.
set -u
D=/root/r47
R=$D/rpms
cd $D
exec 9>$D/run.lock
flock -n 9 || { echo "another run holds $D/run.lock"; exit 1; }
reset_scene() {
    for q in e2e-p855-f1 e2e-p855-f2 e2e-p855-f3 e2e-p855-f4; do
        for dev in sdd sde; do qvm-block detach "$q" "sys-usb:$dev" 2>/dev/null; done
    done
    echo "scene: $(qvm-block ls | grep -c 'attached') attached block devices; $(qvm-ls --running --raw-list | grep -c e2e-p855) frontends running"
}
echo "== runrev2 start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
for s in "rev2-a $R/qubes-core-dom0-4.4.1-1.r1047rev2.fc41.noarch.rpm" "prhead-c $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm" \
         "rev2-b $R/qubes-core-dom0-4.4.1-1.r1047rev2.fc41.noarch.rpm" "prhead-d $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm"; do
    set -- $s
    reset_scene
    bash session44.sh "$1" "$2"
done
echo "RUNREV2_DONE $(date -u +%FT%TZ) installed $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
