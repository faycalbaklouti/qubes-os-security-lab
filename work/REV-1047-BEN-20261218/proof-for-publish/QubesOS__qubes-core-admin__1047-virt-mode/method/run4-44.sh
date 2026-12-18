#!/bin/bash
# REV-1047-BEN, R4.4 lab, run 4: listing sessions on a quiet scene, PR head first, then a probe: f4 killed (as its crashes
# did) and a PR head session right after its restart, to tell a slow session after a disturbance from a slow package.
set -u
D=/root/r47
R=$D/rpms
cd $D
exec 9>$D/run.lock
flock -n 9 || { echo "another run holds $D/run.lock"; exit 1; }
FRONTS="e2e-p855-f1 e2e-p855-f2 e2e-p855-f3 e2e-p855-f4"
quiet_scene() {
    started=0
    for q in $FRONTS; do
        for dev in sdd sde; do qvm-block detach "$q" "sys-usb:$dev" 2>/dev/null; done
        qvm-check -q --running "$q" || { qvm-start "$q" && started=1; }
    done
    [ $started = 1 ] && sleep 60
    echo "scene $(date -u +%T): $(qvm-block ls | grep -c attached) attached, $(qvm-ls --running --raw-list | grep -c e2e-p855) frontends running, started=$started"
}
echo "== run4 start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
for s in "prhead-g $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm" "rev2-e $R/qubes-core-dom0-4.4.1-1.r1047rev2.fc41.noarch.rpm" \
         "prhead-h $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm" "rev2-f $R/qubes-core-dom0-4.4.1-1.r1047rev2.fc41.noarch.rpm"; do
    set -- $s
    quiet_scene
    bash session44q.sh "$1" "$2"
done
echo "== probe: qvm-kill e2e-p855-f4 at $(date -u +%T), then a PR head session right after its restart"
qvm-kill e2e-p855-f4
bash session44q.sh prhead-probe $R/qubes-core-dom0-4.4.1-1.p855pr3.fc41.noarch.rpm
echo "RUN4_DONE $(date -u +%FT%TZ) installed $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
