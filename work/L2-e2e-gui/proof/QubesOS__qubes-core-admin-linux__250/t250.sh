#!/bin/bash
# #250 vmupdate progress parsing: main a2ff2c3 vs PR c8d37420 vmupdate package (from the built RPMs, loaded via PYTHONPATH)
source /root/e2e/L2/lib.sh
hdr "qubes-core-admin-linux#250 head c8d37420d5a8"
rpm -q qubes-core-dom0-linux python3-qubesadmin
for t in cala2ff cal250; do echo "$t RPM: $(ls $B/rpms/$t/qubes-core-dom0-linux-4*.rpm | xargs -n1 basename) vmupdate files sha: $(cd /var/tmp/l2e/vmupd-$t && find . -name '*.py' | sort | xargs cat | sha256sum | cut -c1-16)"; done
echo "-- lab hook in throwaway templates (stands in for a compromised template's update agent output):"
for q in e2e-l2-upd e2e-l2-upd2; do qvm-start -q $q 2>/dev/null; echo "   $q /etc/l2e-progress: $(qvm-run -p -u root $q 'tr "\n" "|" < /etc/l2e-progress')"; done
qvm-shutdown --wait e2e-l2-upd e2e-l2-upd2; sleep 5
VU(){ PYTHONPATH=/var/tmp/l2e/vmupd-$1/usr/lib/python3.13/site-packages timeout 300 python3 -c "import sys; sys.argv[0]='qubes-vm-update'; from vmupdate.vmupdate import main; sys.exit(main())" "${@:2}"; }
for t in cala2ff cal250; do
  echo; echo "######## $t: qubes-vm-update --targets e2e-l2-upd,e2e-l2-upd2 --force-update --just-print-progress (what the updater GUI reads)"
  VU $t --targets e2e-l2-upd,e2e-l2-upd2 --force-update --just-print-progress > $B/logs/250-$t-progress.out 2>&1; echo "exit code $?"
  echo "   $(wc -l < $B/logs/250-$t-progress.out) lines; unique lines:"; sort $B/logs/250-$t-progress.out | uniq -c | sed 's/^/     /'
  grep -h "Traceback\|IndexError\|Error" /var/log/qubes/update-e2e-l2-upd.log | tail -3 | sed 's/^/   update log: /'
  sleep 8
  echo "-- $t: terminal bars (qubes-vm-update --targets ... --force-update, stdout+stderr captured)"
  VU $t --targets e2e-l2-upd,e2e-l2-upd2 --force-update > $B/logs/250-$t-bars.out 2>&1; echo "exit code $?"
  echo "   $(wc -l < $B/logs/250-$t-bars.out) lines, $(wc -c < $B/logs/250-$t-bars.out) bytes; last lines:"; tail -n 6 $B/logs/250-$t-bars.out | sed 's/^/     /'
  sleep 8
done
echo; echo "######## regression: normal progress only (both templates print 25/50/75/100)"
printf "25.0\n50.0\n75.0\n100.0\n<EOF>\n" | qvm-run -p -u root e2e-l2-upd "cat > /etc/l2e-progress.normal"
qvm-run -p -u root e2e-l2-upd "cp /etc/l2e-progress /etc/l2e-progress.weird; cp /etc/l2e-progress.normal /etc/l2e-progress"; qvm-shutdown --wait e2e-l2-upd; sleep 5
VU cal250 --targets e2e-l2-upd,e2e-l2-upd2 --force-update --just-print-progress > $B/logs/250-regress.out 2>&1; echo "exit code $?"; sort $B/logs/250-regress.out | uniq -c | sed 's/^/   /'
qvm-start -q e2e-l2-upd; qvm-run -p -u root e2e-l2-upd "cp /etc/l2e-progress.weird /etc/l2e-progress"; qvm-shutdown --wait e2e-l2-upd e2e-l2-upd2
