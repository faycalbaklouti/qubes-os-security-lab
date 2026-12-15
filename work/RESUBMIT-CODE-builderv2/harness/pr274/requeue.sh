#!/bin/sh
# Runs in dom0: stop the running CI arm, deny qubes.Notifications (this headless dom0 has no notification daemon, so those calls hang their qrexec connections), then queue build stock, build fixed3, CI on both trees.
cd /root/completion-20261212/RESUBMIT-CODE-builderv2 || exit 1
S=work-qubesos
pkill -f "[r]un-final2.sh"; pkill -f "[a]rms.sh ci"; pkill -f "[q]vm-run --pass-io -u user $S"
qvm-run -q -u root $S 'pkill -9 -f "[p]ytest"; pkill -9 -f "[r]un-tests.sh"' 2>/dev/null
sleep 3
for d in $(qvm-ls --raw-data --fields name,tags | grep "disp-created-by-$S" | cut -d'|' -f1); do qvm-kill "$d" 2>/dev/null; qvm-remove -f "$d" >/dev/null 2>&1; echo "removed $d"; done
printf 'qubes.Notifications * @anyvm @default deny notify=no\n' > /etc/qubes/policy.d/20-lab-no-notifications.policy
cat /etc/qubes/policy.d/20-lab-no-notifications.policy
cat > run-final3.sh <<'EOF'
#!/bin/sh
# Runs in dom0, detached: build on stock and on the final tree, then CI's pytest targets on both, one disposable at a time
cd /root/completion-20261212/RESUBMIT-CODE-builderv2 || exit 1
clean() {
    for d in $(qvm-ls --raw-data --fields name,tags | grep disp-created-by-work-qubesos | cut -d'|' -f1); do qvm-kill "$d" 2>/dev/null; qvm-remove -f "$d" >/dev/null 2>&1; echo "removed leftover $d after $1"; done
    echo "free memory after $1: $(xl info free_memory)"
}
sh arms.sh build "stock" > run-build-stock.log 2>&1; echo "BUILD_STOCK_DONE=$?"; clean build-stock
sh arms.sh build "fixed3" > run-build-fixed3b.log 2>&1; echo "BUILD_FIXED3_DONE=$?"; clean build-fixed3
sh arms.sh ci "basetest3 fixed3" > run-ci-final3.log 2>&1; echo "CI3_DONE=$?"; clean ci
echo ALL_FINAL4_DONE
EOF
rm -f final4.out
(setsid sh run-final3.sh > final4.out 2>&1 < /dev/null &)
sleep 1
ps -eo pid,args | grep -E "[r]un-final3" | cut -c1-60
