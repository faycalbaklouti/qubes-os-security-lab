#!/bin/bash
# Build host driver (lab host). usage: build-all.sh ci | rpm
#   ci   the repository's CI steps in the Qubes CI image, on main, main+tests and the fix commit
#   rpm  dom0 RPMs of 4.3.15 with and without the fix (fedora:41, Qubes R4.3 dom0 repository
#        for build dependencies), and the official 4.3.15-1.fc41 RPMs for the revert arm
set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
cd $W
MODE=${1:?ci or rpm}
exec > $W/logs/build-$MODE.log 2>&1
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
ID="-c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com -c commit.gpgsign=false"
MAIN=af105736920a03d5ad1baa4c0406c67578404d20
mkdir -p work/out work/in && cp in/* work/in/ && cp scripts/ci-inner.sh scripts/rpm-inner.sh work/
[ -d work/upstream ] || git clone -q https://github.com/QubesOS/qubes-core-qrexec work/upstream
cd work

if [ "$MODE" = ci ]; then
    for t in main testsonly fixed; do rm -rf $t; git clone -q upstream $t; git -C $t checkout -q $MAIN; done
    git -C fixed fetch -q $W/in/remotevm-transport-target-main.bundle fix/remotevm-transport-target && git -C fixed checkout -q FETCH_HEAD
    git -C testsonly apply --include='qrexec/tests/*' $W/in/remotevm-transport-target-main.patch
    for t in main testsonly fixed; do echo "$t: $(git -C $t log -1 --format='%H %s') | tree $(git -C $t rev-parse HEAD^{tree}) | changed: $(git -C $t status --short | tr '\n' ' ')"; done
    chmod -R a+rX . ; chmod 777 out; rm -f out/run-tests-*.log
    # gdk-pixbuf loads icons in a bubblewrap sandbox; the default container profile refuses the namespaces it needs
    podman run --rm --cap-add=SYS_ADMIN --security-opt seccomp=unconfined --network=host -v $W/work:/work:Z registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest bash /work/ci-inner.sh > $W/logs/ci.log 2>&1
    echo "ci container exit $?"
fi

if [ "$MODE" = rpm ]; then
    for t in r43stock r43fixed; do rm -rf $t; git clone -q upstream $t; git -C $t checkout -q v4.3.15; done
    git -C r43fixed $ID am -q $W/in/remotevm-transport-target-r43.patch
    for t in r43stock r43fixed; do echo "$t: $(git -C $t log -1 --format='%H %s')"; done
    podman run --rm --network=host -v $W/work:/work:Z registry.fedoraproject.org/fedora:41 bash /work/rpm-inner.sh r43fixed 0adv20fix. rpm-fixed > $W/logs/rpm-fixed.log 2>&1
    echo "rpm fixed exit $?"; tail -n 9 $W/logs/rpm-fixed.log
    podman run --rm --network=host -v $W/work:/work:Z registry.fedoraproject.org/fedora:41 bash /work/rpm-inner.sh r43stock 0adv20stock. rpm-stock > $W/logs/rpm-stock.log 2>&1
    echo "rpm stock exit $?"; tail -n 9 $W/logs/rpm-stock.log
    mkdir -p out/rpm-official
    podman run --rm --network=host -v $W/work:/work:Z registry.fedoraproject.org/fedora:41 bash -c '
rpm --import /work/in/RPM-GPG-KEY-qubes-4.3-primary
printf "[qubes-dom0-current]\nname=q\nbaseurl=https://yum.qubes-os.org/r4.3/current/host/fc41\nenabled=1\ngpgcheck=1\ngpgkey=file:///work/in/RPM-GPG-KEY-qubes-4.3-primary\n" > /etc/yum.repos.d/qubes-dom0.repo
dnf install -y -q dnf-plugins-core 2>&1 | tail -n 1
cd /work/out/rpm-official && dnf download -q qubes-core-qrexec-4.3.15-1.fc41 qubes-core-qrexec-libs-4.3.15-1.fc41 qubes-core-qrexec-dom0-4.3.15-1.fc41 2>&1 | tail -n 3
rpm -K *.rpm; sha256sum *.rpm | tee SHA256SUMS
' > $W/logs/rpm-official.log 2>&1
    echo "official fetch exit $?"; tail -n 8 $W/logs/rpm-official.log
fi
echo "BUILD_${MODE}_DONE $(date -u +%FT%TZ)"
