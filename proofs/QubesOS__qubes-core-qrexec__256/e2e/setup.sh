#!/bin/bash
# dom0 (bare-metal host 2): throwaway qubes, policy and services for QubesOS/qubes-core-qrexec#256
set -eu
P=e2e-rv3qr1
echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-qrexec START: throwaway qubes $P-{tgt,gui,s,p,r} (AppVMs of fedora-44-xfce, no netvm), policy file 30-$P.policy naming only them, dom0 service test.Rv3Sleep; dom0 qrexec packages swapped briefly to start $P-p and $P-r (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
for v in tgt gui s p r; do
  qvm-create -q --class AppVM --template fedora-44-xfce --label red $P-$v
  qvm-prefs -q $P-$v netvm ''
  qvm-prefs -q $P-$v memory 400
  qvm-prefs -q $P-$v maxmem 800
  qvm-tags $P-$v add $P
done
for v in s p r; do qvm-prefs -q $P-$v guivm $P-gui; done
cat > /etc/qubes/policy.d/30-$P.policy <<EOF
test.Rv3Ask * @tag:$P @tag:$P ask
test.Rv3Echo * @tag:$P @tag:$P allow
test.Rv3Sleep * @tag:$P dom0 allow
EOF
printf '#!/bin/sh\nexec sleep 37\n' > /etc/qubes-rpc/test.Rv3Sleep
chmod +x /etc/qubes-rpc/test.Rv3Sleep
qvm-start -q $P-tgt $P-gui
qvm-run -q -u root --pass-io $P-tgt 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\necho ok\n" > /usr/local/etc/qubes-rpc/test.Rv3Echo; chmod +x /usr/local/etc/qubes-rpc/test.Rv3Echo'
qvm-run -q -u root --pass-io $P-gui 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\nexec sleep 900\n" > /usr/local/etc/qubes-rpc/policy.Ask; chmod +x /usr/local/etc/qubes-rpc/policy.Ask'
echo setup done
