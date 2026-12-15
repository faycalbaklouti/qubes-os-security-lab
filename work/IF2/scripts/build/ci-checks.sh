#!/bin/bash
set -e
C=/srv/e2e/if2/build/chk; rm -rf $C; mkdir -p $C
cd /srv/e2e/if2/src/qubes-linux-utils
git archive --prefix=lu-main/ origin/main | tar -x -C $C
git archive --prefix=lu-fix/ fix-unpack-refused-symlink-name | tar -x -C $C
cd /srv/e2e/if2/src/qubes-core-agent-linux
git archive --prefix=ca-main/ origin/main | tar -x -C $C
git archive --prefix=ca-fix/ fix-filecopy-gui-tree-check-error | tar -x -C $C
for t in main fix; do (cd $C/ca-$t && grep -l '^#!/bin/\(ba\)\?sh' $(cd /srv/e2e/if2/src/qubes-core-agent-linux && git ls-files) 2>/dev/null > ../ca-$t.shfiles || true); done
wc -l $C/ca-main.shfiles $C/ca-fix.shfiles
cat > $C/in.sh <<'EOF'
set -e
dnf -y -q install gcc make 'pkgconfig(icu-uc)' ShellCheck >/dev/null
echo "== $(cat /etc/fedora-release); $(shellcheck --version | sed -n 2p)"
for t in main fix; do echo "== qubes-linux-utils $t: make -C qrexec-lib check"; make -s -C /chk/lu-$t/qrexec-lib check NO_REBUILD_TABLE=1 2>&1 | tail -3; echo "exit=$?"; done
for t in main fix; do cd /chk/ca-$t; echo "== qubes-core-agent-linux $t: CI shellcheck over $(wc -l < ../ca-$t.shfiles) scripts"; shellcheck -e SC1117 $(cat ../ca-$t.shfiles) > ../sc-$t.txt 2>&1 && echo "shellcheck clean" || echo "shellcheck findings: $(grep -c '^In ' ../sc-$t.txt)"; shellcheck -e SC1117 qubes-rpc/qvm-copy-to-vm.gnome && echo "qvm-copy-to-vm.gnome: clean"; done
EOF
podman run --rm -v $C:/chk registry.fedoraproject.org/fedora:44 bash /chk/in.sh 2>&1 | tee /srv/e2e/if2/build/logs/ci-checks.log
