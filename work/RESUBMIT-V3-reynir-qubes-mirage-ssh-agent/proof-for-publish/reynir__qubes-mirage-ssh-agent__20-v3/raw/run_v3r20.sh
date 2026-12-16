#!/bin/bash
# End-to-end run for reynir/qubes-mirage-ssh-agent#20: master, the previous branch tree and the new tree,
# each booted as the agent qube and used from a Fedora client qube. Run as root in dom0.
set -u
D=/root/e2e/V3R20; cd $D
U=e2e-v3r20-ssh C=e2e-v3r20-sshcli
POL=/etc/qubes/policy.d/29-e2e-v3r20.policy
KINDS="base prev new"
mkdir -p out
install_kernel() {
  local d=/var/lib/qubes/vm-kernels/$1
  mkdir -p "$d"; cp "$2" "$d/vmlinuz"; gzip -n9 < /dev/null > "$d/initramfs"
  sha256sum "$d/vmlinuz"
}
alive() { xl list $U >/dev/null 2>&1 && echo YES || echo NO; }
{
  echo "boot_id: $(cat /proc/sys/kernel/random/boot_id) host: $(hostname) ksm_run: $(cat /sys/kernel/mm/ksm/run)"
  echo "date_utc: $(date -u +%FT%TZ)"; echo "dom0_uname: $(uname -r)"; xl info | grep xen_version
  rpm -q qubes-core-dom0 xen-hypervisor qubes-core-qrexec-dom0
  for k in $KINDS; do install_kernel e2e-v3r20-ssh-$k $D/ssh-$k.xen; done
} | tee out/versions.txt
for vm in $C $U; do qvm-kill $vm 2>/dev/null; qvm-remove -f $vm 2>/dev/null; done
echo "qubes.SshAgent * $C $U allow" > $POL
qvm-create --class StandaloneVM --label black --property virt_mode=pvh --property memory=32 --property maxmem=32 \
  --property vcpus=1 --property netvm="" --property kernelopts="" --property kernel=e2e-v3r20-ssh-base $U
qvm-features $U no-default-kernelopts 1; qvm-features $U skip-update 1
qvm-create --class AppVM --template fedora-44-xfce --label yellow --property netvm="" --property memory=400 --property maxmem=400 $C
qvm-start $C
qvm-run -p -u root $C 'rpm -q openssh-clients qubes-core-qrexec python3' | tee -a out/versions.txt
for f in ssh-agent.socket ssh-agent@.service; do
  sed "s/ mirage-ssh-agent qubes.SshAgent/ $U qubes.SshAgent/" $f | qvm-run -p -u root $C "cat > /etc/systemd/system/$f"
done
qvm-run -p -u root $C 'grep -h qrexec-client-vm /etc/systemd/system/ssh-agent@.service'
qvm-run -p -u user $C 'cat > /home/user/sshagent_probe.py' < sshagent_probe.py
qvm-run -p -u root $C 'systemctl daemon-reload && systemctl start ssh-agent.socket && systemctl is-active ssh-agent.socket'
for k in $KINDS; do
  O=out/$k; mkdir -p $O
  {
  echo "================ PASS: $k (e2e-v3r20-ssh-$k) $(date -u +%FT%TZ) ================"
  qvm-shutdown --wait --force $U 2>/dev/null
  qvm-prefs $U kernel e2e-v3r20-ssh-$k
  CON=/var/log/xen/console/guest-$U.log; N0=$(cat $CON 2>/dev/null | wc -l)
  qvm-start $U; sleep 3
  xl list -l $U | grep -m1 '"kernel"'
  sha256sum /var/lib/qubes/vm-kernels/e2e-v3r20-ssh-$k/vmlinuz
  echo "--- A. Client qube through the repository's ssh-agent.socket (qrexec-client-vm ... qubes.SshAgent)"
  qvm-run -p -u user $C "python3 /home/user/sshagent_probe.py $U" 2>&1
  echo "alive_after_A: $(alive)"
  echo "--- B. Old command form from dom0 (qrexec-client 'user:QUBESRPC qubes.SshAgent dom0'): list identities"
  python3 legacy_list.py | timeout 10 /usr/lib/qubes/qrexec-client -d $U "user:QUBESRPC qubes.SshAgent dom0" | python3 replies.py
  echo "legacy_list_rc=${PIPESTATUS[1]}"
  echo "--- E. Command shorter than the prefix (qrexec-client 'user:id')"
  timeout 20 /usr/lib/qubes/qrexec-client -d $U "user:id" < /dev/null; echo "short_cmd_rc=$? alive_after_short_cmd=$(alive)"
  echo "--- H. Other service sharing the prefix (qrexec-client 'user:QUBESRPC qubes.SshAgentOther+ dom0'): list identities"
  python3 legacy_list.py | timeout 10 /usr/lib/qubes/qrexec-client -d $U "user:QUBESRPC qubes.SshAgentOther+ dom0" | python3 replies.py
  echo "other_service_rc=${PIPESTATUS[1]}"
  echo "--- F. Keys still loaded after E and H (client ssh-add -l)"
  qvm-run -p -u user $C 'SSH_AUTH_SOCK=/var/run/mirage-ssh-agent/qrexec.sock ssh-add -l' 2>&1
  echo "--- G. Unikernel console (new lines)"
  sleep 1; tail -n +$((N0+1)) $CON | tr -d '\r' | grep -v '^\[[^]]*\] *$'
  } > $O/run.txt 2>&1
  tail -n +$((N0+1)) $CON > $O/ssh-unikernel-console.txt
  cat $O/run.txt
done
qvm-shutdown --wait --force $C $U; sleep 2; qvm-kill $U 2>/dev/null
qvm-remove -f $C; qvm-remove -f $U
rm -f $POL
for k in $KINDS; do rm -rf /var/lib/qubes/vm-kernels/e2e-v3r20-ssh-$k; done
qvm-ls --raw-list | grep -c e2e-v3r20 | sed 's/^/leftover_e2e_v3r20_qubes: /'
ls $POL /var/lib/qubes/vm-kernels/e2e-v3r20-* 2>&1 | sed 's/^/leftover_check: /'
echo V3R20-RUN-DONE
