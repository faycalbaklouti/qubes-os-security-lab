L=/srv/qubes-lab/runs/completion-20261212/L2-e2e-gui
cd $L/src/qubes-gui-agent-linux; git branch -f ga-main 2ff799a
run(){ podman run --rm -e PRE=/w/rpms/guicommon/qubes-gui-common-devel-4.4.0-1.guicommon.fc41.noarch.rpm -v $L:/w l2e-f44 bash /w/build/rpmb.sh "$@" > $L/logs/podman-$5.log 2>&1; }
run qubes-gui-agent-linux ga-main rpm_spec/gui-agent.spec.in qubes-gui-agent gamain &
run qubes-gui-agent-linux pr280 rpm_spec/gui-agent.spec.in qubes-gui-agent ga280 &
wait
grep -E "ga-main|pr280" $L/rpms/BUILT.txt | cut -c1-400
for t in gamain ga280; do grep -q " -> " $L/logs/podman-$t.log || { echo FAIL $t; tail -n 15 $L/logs/podman-$t.log; }; done
