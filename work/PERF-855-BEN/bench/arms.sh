
cd /root/e2e/PERF-855-BEN
flock -w 900 /root/e2e/LOCK bash -c '
  bash session.sh stock-a
  INTEG=qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce bash session.sh patched /root/e2e/PERF-855-BEN/qubes-core-dom0-4.3.53-1.p855.fc41.noarch.rpm
  bash session.sh stock-b
'
echo ARMS_DONE
