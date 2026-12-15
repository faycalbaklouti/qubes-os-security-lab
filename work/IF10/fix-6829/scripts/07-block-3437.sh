#!/bin/bash
# IF10 / qubes-issues#3437 on Qubes OS 4.3: does a required block assignment follow the port name or the device?
L=/root/completion-20261212/IF10/block-3437-${1:-run}; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
ts() { date -u +%H:%M:%S; }
echo "== block-3437 start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0 qubes-core-admin-client
VM=e2e-if10-pvh
qvm-check -q $VM 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label green --prop memory=400 --prop maxmem=600 --prop vcpus=1 --prop netvm= --prop qrexec_timeout=600 $VM
qvm-shutdown --wait --timeout 120 $VM 2>/dev/null
D=/var/tmp/blocktest; rm -rf $D; mkdir -p $D
for n in A B; do truncate -s 16M $D/image-$n.img; printf 'this is IMAGE-%s\n' $n | dd of=$D/image-$n.img conv=notrunc status=none; done
LA=$(losetup -f --show $D/image-A.img); LB=$(losetup -f --show $D/image-B.img)
echo "$(ts) image-A.img on $LA, image-B.img on $LB"
sleep 3
echo "-- qvm-block list dom0 (loop devices)"; qvm-block list dom0 2>&1 | grep -E 'loop|BACKEND'
PA=${LA#/dev/}
echo "### $(ts) qvm-block assign --required $VM dom0:$PA   (image-A)"
qvm-block assign --required $VM dom0:$PA; echo "    exit code $?"
echo "-- assignment as stored in qubes.xml:"; python3 - <<'PY'
import lxml.etree as E
t = E.parse('/var/lib/qubes/qubes.xml')
for d in t.xpath("//domain[properties/property[@name='name' and text()='e2e-if10-pvh']]//devices[@class='block']/device"):
    print('   ', E.tostring(d).decode().strip())
PY
echo "### $(ts) the images are set up again in the other order (as after a reboot with a different setup order)"
losetup -d $LA $LB; sleep 2
LB2=$(losetup -f --show $D/image-B.img); LA2=$(losetup -f --show $D/image-A.img)
echo "    image-B.img now on $LB2, image-A.img now on $LA2"
sleep 3
qvm-block list dom0 2>&1 | grep -E 'loop|BACKEND'
echo "### $(ts) qvm-start $VM"
qvm-start $VM; echo "    exit code $?"
echo "-- qvm-block list $VM:"; qvm-block list $VM 2>&1
echo "-- what the qube sees on its extra disk:"
qvm-run -p -u root $VM 'for d in /dev/xvdi /dev/xvdj; do [ -b $d ] && echo "    $d: $(head -c 40 $d | tr -d "\0")"; done' 2>&1
qvm-shutdown --wait --timeout 120 $VM
qvm-block unassign $VM dom0:$PA; echo "unassign exit $?"
losetup -d $LA2 $LB2; rm -rf $D
echo "== block-3437 end $(date -u +%FT%TZ)"
