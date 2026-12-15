#!/bin/bash
# inside the throwaway template (root): apply the upstream diff to the installed script
cd /root
rpm -q qubes-gui-vnc
sha256sum /usr/bin/qubes-run-x11vnc
if ! command -v patch >/dev/null; then
    echo "patch(1) is not in this template; installing it in the throwaway clone"
    dnf -y -q install patch 2>&1 | tail -3
fi
rpm -q patch || exit 1
cp -p /usr/bin/qubes-run-x11vnc /root/qubes-run-x11vnc.stock
cat /root/x11vnc-localhost.diff
patch --no-backup-if-mismatch /usr/bin/qubes-run-x11vnc < /root/x11vnc-localhost.diff || exit 1
restorecon -v /usr/bin/qubes-run-x11vnc
ls -lZ /usr/bin/qubes-run-x11vnc
diff -u /root/qubes-run-x11vnc.stock /usr/bin/qubes-run-x11vnc; echo "diff exit code: $?"
sha256sum /usr/bin/qubes-run-x11vnc
bash -n /usr/bin/qubes-run-x11vnc && echo "bash -n: OK"
rpm -V qubes-gui-vnc; echo "rpm -V qubes-gui-vnc exit code: $?"
grep -q -- '-localhost -forever"' /usr/bin/qubes-run-x11vnc || { echo "PATCH NOT APPLIED"; exit 1; }
rm -f /root/x11vnc-localhost.diff
sync
