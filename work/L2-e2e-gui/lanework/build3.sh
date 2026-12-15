L=/srv/qubes-lab/runs/completion-20261212/L2-e2e-gui
cd $L/src/qubes-desktop-linux-manager; git branch -f dlm-v4326 v4.3.26
cd $L/src/qubes-video-companion; git branch -f vc-r43 origin/release4.3
run(){ podman run --rm -v $L:/w l2e-f41 bash /w/build/rpmb.sh "$@" > $L/logs/podman-$5.log 2>&1; }
for n in 363 365 366; do run qubes-desktop-linux-manager bp$n rpm_spec/qubes-desktop-linux-manager.spec.in qubes-desktop-linux-manager bpdlm$n & done
run qubes-desktop-linux-manager dlm-v4326 rpm_spec/qubes-desktop-linux-manager.spec.in qubes-desktop-linux-manager ctldlm &
run qubes-manager bp484 rpm_spec/qmgr.spec.in qubes-manager bpqm484 &
run qubes-core-admin-client bp544 rpm_spec/qubes-core-admin-client.spec.in qubes-core-admin-client bpcac544 &
run qubes-core-admin-client origin/release4.3 rpm_spec/qubes-core-admin-client.spec.in qubes-core-admin-client ctlcac &
for t in vc-r43 bp48 bp49; do run qubes-video-companion $t rpm_spec/qubes-video-companion-dom0.spec.in qubes-video-companion vcd43${t#bp} & done
wait
grep -E "bp|ctl|vcd43" $L/rpms/BUILT.txt
for f in $L/logs/podman-{bp,ctl,vcd43}*.log; do grep -q " -> " $f || { echo "FAIL $f"; tail -n 5 $f; }; done
