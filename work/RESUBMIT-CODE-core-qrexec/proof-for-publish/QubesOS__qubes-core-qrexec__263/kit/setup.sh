#!/bin/bash
. kit/lib.sh
mkdir -p "$LOGS"
exec > "$LOGS/setup.txt" 2>&1
header
swaplog "START throwaway qubes $P-* (4 AppVMs, 1 disposable template, 3 RemoteVMs), /etc/qubes/policy.d/29-$P.policy, /etc/qubes-rpc/$WHO; dom0 package swap of qubes-core-qrexec follows under LOCK"
echo "free Xen memory before: $(xl info | awk '/free_memory/{print $3}') MiB"

P=$P TEMPLATE=$TPL timeout 900 bash "$K/repro-setup.sh"
echo "kit setup exit code $?"

qvm-check -q "$P-dvm" 2> /dev/null || qvm-create --class AppVM --template "$TPL" --label red \
    --property template_for_dispvms=True --property memory=500 --property maxmem=500 \
    --property vcpus=1 --property netvm='' "$P-dvm"
qvm-start --skip-if-running "$P-dvm"
printf '#!/bin/sh\necho "ran-in=$(hostname) source-seen=$QREXEC_REMOTE_DOMAIN"\n' | qvm-run -q -u root -p --no-gui "$P-dvm" \
    'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/test.Where && chmod 755 /usr/local/etc/qubes-rpc/test.Where'
qvm-shutdown --wait --timeout 120 "$P-dvm"
qvm-prefs "$P-work" default_dispvm "$P-dvm"

qvm-run -q -p --no-gui "$P-work" "echo 'note written in the calling qube' > $NOTE; cat $NOTE" < /dev/null

install_policy

echo "--- qubes"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,MEMORY | grep "^$P-"
echo "--- RemoteVM properties"
for r in vault drop work; do
    echo "$P-$r-remote: relayvm=$(qvm-prefs "$P-$r-remote" relayvm) transport_rpc=$(qvm-prefs "$P-$r-remote" transport_rpc)"
done
echo "--- template packages"
qvm-run -q -p --no-gui "$P-relay" 'rpm -q qubes-core-qrexec qubes-core-agent' < /dev/null
echo "--- policy file"
cat "/etc/qubes/policy.d/29-$P.policy"
echo "free Xen memory after: $(xl info | awk '/free_memory/{print $3}') MiB"
echo "SETUP_DONE $(ts)"
