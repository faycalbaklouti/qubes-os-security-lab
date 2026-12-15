#!/bin/bash
# MV2: reynir/qubes-mirage-ssh-agent#20 reduced branch, bare-metal host dom0.
set -u
D=/root/e2e/MV2/ssh; cd $D; . ../common.sh
mkdir -p out
U=e2e-mv2-ssh C=e2e-mv2-sshcli
{
  echo "boot_id: $(cat /proc/sys/kernel/random/boot_id) host: $(hostname) ksm_run: $(cat /sys/kernel/mm/ksm/run)"
  echo "date_utc: $(date -u +%FT%TZ)"; echo "dom0_uname: $(uname -r)"; xl info | grep xen_version
  rpm -q qubes-core-dom0 xen-hypervisor qubes-core-qrexec-dom0
  install_kernel e2e-mv2-ssh-base $D/ssh-base.xen
  install_kernel e2e-mv2-ssh-new $D/ssh-new.xen
} | tee out/versions.txt
for vm in $C $U; do qvm-kill $vm 2>/dev/null; qvm-remove -f $vm 2>/dev/null; done
echo "qubes.SshAgent * $C $U allow" > /etc/qubes/policy.d/29-e2e-mv2.policy
qvm-create --class StandaloneVM --label black --property virt_mode=pvh --property memory=32 --property maxmem=32 --property vcpus=1 --property netvm="" --property kernelopts="" --property kernel=e2e-mv2-ssh-base $U
qvm-features $U no-default-kernelopts 1; qvm-features $U skip-update 1
qvm-create --class AppVM --template fedora-44-xfce --label yellow --property netvm="" --property memory=400 --property maxmem=400 $C
qvm-start $C
qvm-run -p -u root $C 'rpm -q openssh-clients qubes-core-qrexec python3' | tee -a out/versions.txt
for f in ssh-agent.socket ssh-agent@.service; do qvm-run -p -u root $C "cat > /etc/systemd/system/$f" < $f; done
qvm-run -p -u user $C 'cat > /home/user/sshagent_probe.py' < sshagent_probe.py
qvm-run -p -u root $C 'systemctl daemon-reload && systemctl start ssh-agent.socket && systemctl is-active ssh-agent.socket'
alive() { xl list $U >/dev/null 2>&1 && echo YES || echo NO; }
for k in base new; do
  O=out/$k; mkdir -p $O
  {
  echo "================ PASS: $k (e2e-mv2-ssh-$k) $(date -u +%FT%TZ) ================"
  qvm-shutdown --wait --force $U 2>/dev/null
  qvm-prefs $U kernel e2e-mv2-ssh-$k
  CON=/var/log/xen/console/guest-$U.log; N0=$(cat $CON 2>/dev/null | wc -l)
  qvm-start $U; sleep 3
  xl list -l $U | grep -m1 '"kernel"'
  sha256sum /var/lib/qubes/vm-kernels/e2e-mv2-ssh-$k/vmlinuz
  echo "--- A. Qubes 4.3 client via systemd ssh-agent.socket (qubes.SshAgent+)"
  qvm-run -p -u user $C "SSH_AUTH_SOCK=/var/run/mirage-ssh-agent/qrexec.sock python3 /home/user/sshagent_probe.py $U" 2>&1
  echo "alive_after_A: $(alive)"
  echo "--- B. Legacy prefix (qubes.SshAgent dom0): list identities still works"
  python3 legacy_list.py | timeout 10 /usr/lib/qubes/qrexec-client -d $U "user:QUBESRPC qubes.SshAgent dom0" | od -An -tx1 | head -2
  echo "legacy_list_rc=${PIPESTATUS[1]}"
  echo "--- C. Legacy prefix, 40 MiB length header + 25 MiB streamed"
  python3 bigframe.py 41943040 26214400 | timeout 60 /usr/lib/qubes/qrexec-client -d $U "user:QUBESRPC qubes.SshAgent dom0"
  echo "oversize_rc=${PIPESTATUS[1]} alive_after_oversize: $(alive)"
  echo "--- E. Short command (user:id)"
  timeout 20 /usr/lib/qubes/qrexec-client -d $U "user:id" < /dev/null; echo "short_cmd_rc=$? alive_after_short_cmd=$(alive)"
  echo "--- F. Keys still loaded (client ssh-add -l)"
  qvm-run -p -u user $C 'SSH_AUTH_SOCK=/var/run/mirage-ssh-agent/qrexec.sock ssh-add -l' 2>&1
  echo "--- D. Add a key whose ADD_IDENTITY message is exactly 262144 bytes (the limit), then 262145 bytes"
  for n in 262144 262145; do
    python3 addkey.py $n | timeout 20 /usr/lib/qubes/qrexec-client -d $U "user:QUBESRPC qubes.SshAgent dom0" | python3 replies.py
    echo "len=$n rc=${PIPESTATUS[1]} alive=$(alive)"
  done
  echo "--- G. Unikernel console (new lines)"
  sleep 1; tail -n +$((N0+1)) $CON | tr -d '\r' | grep -v '^\[[^]]*\] *$'
  } > $O/run.txt 2>&1
  tail -n +$((N0+1)) $CON > $O/ssh-unikernel-console.txt
  cat $O/run.txt
done
qvm-shutdown --wait --force $C $U; sleep 2; qvm-kill $U 2>/dev/null
qvm-remove -f $C; qvm-remove -f $U
rm -f /etc/qubes/policy.d/29-e2e-mv2.policy
rm -rf /var/lib/qubes/vm-kernels/e2e-mv2-ssh-base /var/lib/qubes/vm-kernels/e2e-mv2-ssh-new
echo SSH-RUN-DONE
