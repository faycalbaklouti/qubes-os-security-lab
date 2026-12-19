set -e
cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8 | tail -n 1
mkdir -p work/img2 && cd work/img2
printf 'FROM localhost/xenwave-build:f41\nRUN dnf -y install redhat-rpm-config rpm-build && dnf clean all\n' > Containerfile
podman build -t localhost/xenwave-build:f41rpm . > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/image2-build.log 2>&1 || { tail -n 20 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/image2-build.log; echo BUILD_FAIL image; exit 1; }
cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219
for t in r43 r44; do
  rm -rf work/build-$t; cp -a trees/$t work/build-$t
  podman run --rm --network=none -e JOBS=24 -v /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-$t:/b -v /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts:/s:ro localhost/xenwave-build:f41rpm bash /s/build_hyp.sh > logs/build-hyp-$t.log 2>&1 && echo "BUILD_OK $t" || { tail -n 30 logs/build-hyp-$t.log; echo "BUILD_FAIL $t"; }
done
echo BUILDS_DONE
