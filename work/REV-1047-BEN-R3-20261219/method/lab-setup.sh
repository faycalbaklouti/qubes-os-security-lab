set -eu
V=/srv/e2e/r1047r3/vm
mkdir -p $V/mux
[ -f $V/r1047r3.qcow2 ] || qemu-img create -q -f qcow2 -b /srv/e2e/p855/vm/p855.qcow2 -F qcow2 $V/r1047r3.qcow2
cp /srv/e2e/p855/vm/mux/id_ed25519 /srv/e2e/p855/vm/mux/id_ed25519.pub $V/mux/; chmod 600 $V/mux/id_ed25519
sed -e "s#/srv/e2e/p855/vm#$V#g" -e "s#p855-dom0#r1047r3-dom0#" /srv/e2e/p855/vm/mux/ssh_config > $V/mux/ssh_config
sed -e "s#/srv/e2e/p855/scripts/unlock-wait-r44dev.py#/srv/e2e/p855/scripts/unlock-wait-r44dev.py#" /srv/e2e/p855/scripts/boot-lab-p855.sh > /srv/e2e/r1047r3/boot.sh
echo "REV-1047-BEN-R3-20261219 uses p855.qcow2 read-only as the backing file of /srv/e2e/r1047r3/vm/r1047r3.qcow2 since $(date -u +%FT%TZ); do not boot or write p855.qcow2 until this note is gone" > /srv/e2e/p855/vm/BACKING-IN-USE-REV-1047-BEN-R3.txt
cat /sys/kernel/mm/ksm/run; qemu-img info $V/r1047r3.qcow2 | head -6; ls /srv/e2e/p855/vm/*.txt