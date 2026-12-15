L=/srv/qubes-lab/runs/completion-20261212/L2-e2e-gui
cd $L/src
(cd qubes-desktop-linux-manager; git branch -f dlm-d5ae d5aefb9; git branch -f dlm-e668 e6682af)
(cd qubes-manager; git branch -f qm-main 55a87fe)
(cd qubes-core-admin-client; git branch -f cac-main 9bd168a)
(cd qubes-core-admin-linux; git branch -f cal-a2ff a2ff2c3)
(cd qubes-mgmt-salt-dom0-virtual-machines; git branch -f salt-main e0836d5)
(cd qubes-video-companion; git branch -f vc-main b9a06e9)
run(){ podman run --rm -v $L:/w l2e-f41 bash /w/build/rpmb.sh "$@" > $L/logs/podman-$5.log 2>&1; }
run qubes-desktop-linux-manager dlm-d5ae rpm_spec/qubes-desktop-linux-manager.spec.in qubes-desktop-linux-manager dlmd5ae &
run qubes-desktop-linux-manager dlm-e668 rpm_spec/qubes-desktop-linux-manager.spec.in qubes-desktop-linux-manager dlme668 &
for n in 363 365 366; do run qubes-desktop-linux-manager pr$n rpm_spec/qubes-desktop-linux-manager.spec.in qubes-desktop-linux-manager dlm$n & done
run qubes-manager qm-main rpm_spec/qmgr.spec.in qubes-manager qmmain &
run qubes-manager pr484 rpm_spec/qmgr.spec.in qubes-manager qm484 &
run qubes-core-admin-client cac-main rpm_spec/qubes-core-admin-client.spec.in qubes-core-admin-client cacmain &
run qubes-core-admin-client pr544 rpm_spec/qubes-core-admin-client.spec.in qubes-core-admin-client cac544 &
run qubes-core-admin-linux cal-a2ff rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux cala2ff &
run qubes-core-admin-linux pr250 rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux cal250 &
run qubes-mgmt-salt-dom0-virtual-machines salt-main rpm_spec/qubes-mgmt-salt-dom0-virtual-machines-dom0.spec.in qubes-mgmt-salt-dom0-virtual-machines saltmain &
run qubes-mgmt-salt-dom0-virtual-machines pr101 rpm_spec/qubes-mgmt-salt-dom0-virtual-machines-dom0.spec.in qubes-mgmt-salt-dom0-virtual-machines salt101 &
for t in vc-main pr48 pr49; do run qubes-video-companion $t rpm_spec/qubes-video-companion-dom0.spec.in qubes-video-companion vcd${t#*-} & done
wait
grep -vE "gui-daemon|gui-common" $L/rpms/BUILT.txt
for f in $L/logs/podman-*.log; do if ! grep -q " -> " $f; then echo "FAIL $f"; tail -n 6 $f; fi; done
