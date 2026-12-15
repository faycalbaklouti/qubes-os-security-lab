#!/bin/bash
# Full ./run-tests in a fedora:41 container (the Fedora release of the R4.3 dom0), on
# upstream main and on the fix commit, as an unprivileged user like the project's CI.
# Fedora 41's gdk-pixbuf loads icons in-process, so the GTK dialog tests can run here;
# in the Fedora 45 CI image they need a bubblewrap sandbox that containers refuse.
set -u
exec 2>&1
OUT=/work/out
head -2 /etc/os-release
dnf install -y -q python3-pip python3-gobject gtk3 python3-pytest python3-coverage \
    python3-devel pam-devel pandoc gcc git make findutils clang xorg-x11-server-Xvfb \
    python3-pytest-asyncio python3-inotify python3-gbulb pkgconf-pkg-config sudo 2>&1 | tail -n 1
git clone -q https://github.com/QubesOS/qubes-core-vchan-socket /root/qubes-core-vchan-socket
make -s -C /root/qubes-core-vchan-socket all > /dev/null
make -s -C /root/qubes-core-vchan-socket install LIBDIR=/usr/lib64 > /dev/null
useradd -m tester
echo 'tester ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/tester
for t in main fixed; do cp -a /work/$t /home/tester/$t; done
chown -R tester:tester /home/tester
chmod 777 $OUT
su - tester -c "pip3 install --user --quiet -r /home/tester/fixed/ci/requirements.txt" 2>&1 | tail -n 1
echo "python $(python3 --version) | $(python3 -m pytest --version) | vchan-socket $(pkg-config --modversion vchan-socket)"
for t in main fixed; do
    su - tester -c "cd /home/tester/$t && git config --global --add safe.directory '*' && timeout 1200 xvfb-run ./run-tests" > $OUT/f41-run-tests-$t.log 2>&1
    rc=$?
    echo "$t ($(git -c safe.directory='*' -C /home/tester/$t log -1 --format=%H)): exit code $rc, $(grep -E '^=+ .*(passed|failed|error)' $OUT/f41-run-tests-$t.log | tail -n 1)"
    grep -E '^(FAILED|ERROR) ' $OUT/f41-run-tests-$t.log | sed 's/ - .*//' | sort > $OUT/f41-run-tests-$t.failed
done
diff $OUT/f41-run-tests-main.failed $OUT/f41-run-tests-fixed.failed > /dev/null && echo "same failing tests on main and fixed: $(wc -l < $OUT/f41-run-tests-main.failed)"
head -20 $OUT/f41-run-tests-fixed.failed
echo "CI_F41_DONE"
