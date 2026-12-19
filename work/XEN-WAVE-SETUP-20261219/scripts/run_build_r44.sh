set -e
cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8 | tail -n 1
t=r44; rm -rf work/build-$t; cp -a trees/$t work/build-$t
podman run --rm --network=none -e JOBS=24 -e TREE=$t -v /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-$t:/b -v /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts:/s:ro localhost/xenwave-build:f41rpm bash /s/build_hyp.sh > logs/build-hyp-$t.log 2>&1 && echo "BUILD_OK $t" || { grep -nE ': (fatal )?error:|Exception' logs/build-hyp-$t.log | head; echo "BUILD_FAIL $t"; }
grep -E '^CFLAGS=' logs/build-hyp-$t.log | grep -c mtune || true
echo BUILDS_DONE
