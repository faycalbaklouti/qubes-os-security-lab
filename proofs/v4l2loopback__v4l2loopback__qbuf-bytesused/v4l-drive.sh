#!/bin/bash
# K1b: one fresh boot of the throwaway Ubuntu 24.04 VM per job; jobs = "name:variant/test,variant/test,..."
cd /srv/qubes-lab/runs/completion-20261212/K1b-e2e-community-kits/work/v4l
L=../../proof/v4l2loopback/logs; mkdir -p $L
S="ssh -q -i vmkey -p 22841 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 t@127.0.0.1"
for job in "$@"; do
  name=${job%%:*}; tests=${job#*:}
  VMTIMEOUT=900 ./run-vm.sh $L/serial-$name.log & Q=$!
  for i in $(seq 60); do $S true 2>/dev/null && break; sleep 3; done
  {
    echo "# boot $name, $(date -u), host qemu $(qemu-system-x86_64 --version | head -1)"
    $S "uname -a; cat /proc/cmdline; grep HARDENED_USERCOPY /boot/config-\$(uname -r); cat /sys/kernel/debug/x 2>/dev/null"
    for t in ${tests//,/ }; do
      echo; echo "################ $t"
      timeout 200 $S "cd ~/w && sudo timeout -k 5 150 ./v4l-guest.sh ${t%%/*} ${t#*/}"; echo "(ssh rc=$?)"
    done
  } > $L/guest-$name.log 2>&1
  $S "sudo poweroff" 2>/dev/null; sleep 5
  for i in $(seq 20); do kill -0 $Q 2>/dev/null || break; sleep 3; done; kill $Q 2>/dev/null; wait $Q 2>/dev/null
  echo "$name: $(grep -E '^POC|poc rc=|usercopy:|kernel BUG|read\(\) reader|identical|DONE' $L/guest-$name.log $L/serial-$name.log | wc -l) result lines"
done
