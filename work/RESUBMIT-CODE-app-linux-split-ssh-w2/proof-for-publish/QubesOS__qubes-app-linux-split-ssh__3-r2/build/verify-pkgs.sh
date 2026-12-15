#!/bin/bash
set -u
B=./build; P=./pkgs; R=./repo
X=$(mktemp -d ./build/x.XXXXXX); trap 'rm -rf "$X"' EXIT
ex_rpm() { mkdir -p "$X/$2" && (cd "$X/$2" && rpm2cpio "$1" | cpio -idm --quiet 2>/dev/null); }
ex_deb() { mkdir -p "$X/$2" && dpkg-deb -x "$1" "$X/$2"; }
ex_rpm $P/qubes-split-ssh-1.1.0-1.fc44.noarch.rpm stock-rpm
ex_deb $P/qubes-split-ssh_1.1.0-1+deb13u1_all.deb stock-deb
ex_rpm $P/qubes-split-ssh-dom0-1.1.0-1.fc41.noarch.rpm stock-dom0
ex_rpm $B/out/fix/qubes-split-ssh-1.1.0-1.fix.fc44.noarch.rpm fix-rpm
ex_deb $B/out/fix/qubes-split-ssh_1.1.0-1+deb13u1+fix_all.deb fix-deb
ex_rpm $B/out/fix/qubes-split-ssh-dom0-1.1.0-1.fix.fc41.noarch.rpm fix-dom0
ex_rpm $B/out/eonly/qubes-split-ssh-1.1.0-1.eonly.fc44.noarch.rpm eonly-rpm
ex_deb $B/out/eonly/qubes-split-ssh_1.1.0-1+deb13u1+eonly_all.deb eonly-deb
echo "== sha256 of the shipped packages"; (cd $P && sha256sum *.rpm *.deb)
echo "== file lists (relative), stock vs fix"
for k in rpm deb; do diff <(cd $X/stock-$k && find . -type f -o -type l | sort) <(cd $X/fix-$k && find . -type f -o -type l | grep -v 'changelog' | sort) > $X/d.$k; (cd $X/stock-$k && find . -type f | grep -v changelog | sort) > $X/l1; (cd $X/fix-$k && find . -type f | grep -v changelog | sort) > $X/l2; if diff -q $X/l1 $X/l2 >/dev/null; then echo "$k: same file list ($(wc -l < $X/l1) files besides changelogs)"; else echo "$k: file lists differ"; diff $X/l1 $X/l2; fi; done
echo "== scripts: main vs shipped stock packages"
for f in start-agent:usr/lib/split-ssh/start-agent split-ssh:usr/bin/split-ssh start-forwarder:usr/lib/split-ssh/start-forwarder; do s=${f%%:*}; p=${f#*:}; m=$(git -C $R show origin/main:src/$s | sha256sum | cut -c1-16); a=$(sha256sum < $X/stock-rpm/$p | cut -c1-16); b=$(sha256sum < $X/stock-deb/$p | cut -c1-16); echo "$s: main $m, stock rpm $a, stock deb $b $( [ $m = $a ] && [ $m = $b ] && echo SAME || echo DIFFERENT)"; done
echo "== scripts: commit 28bf64a vs fix packages"
for f in start-agent:usr/lib/split-ssh/start-agent split-ssh:usr/bin/split-ssh; do s=${f%%:*}; p=${f#*:}; m=$(git -C $R show selinux-option-files:src/$s | sha256sum | cut -c1-16); a=$(sha256sum < $X/fix-rpm/$p | cut -c1-16); b=$(sha256sum < $X/fix-deb/$p | cut -c1-16); echo "$s: commit $m, fix rpm $a, fix deb $b $( [ $m = $a ] && [ $m = $b ] && echo SAME || echo DIFFERENT)"; done
echo "== the changed line in each variant"
for v in stock-rpm eonly-rpm fix-rpm; do echo "$v: $(grep -h 'ssh-add-option" \]' $X/$v/usr/lib/split-ssh/start-agent | sed 's/^ *//')"; done
echo "== tests in the dom0 packages"
for v in stock-dom0 fix-dom0; do t=$(find $X/$v -name tests.py); echo "$v: $(grep -c 'def test_' $t) tests: $(grep -o 'def test_[0-9a-z_]*' $t | sed 's/def //' | tr '\n' ' ')"; done
m=$(git -C $R show selinux-option-files:tests/splitssh/tests.py | sha256sum | cut -c1-16); a=$(sha256sum < $(find $X/fix-dom0 -name tests.py) | cut -c1-16); echo "tests.py: commit $m, fix dom0 rpm $a"
find $X/fix-dom0 -type f | sed "s|$X/fix-dom0||" | sort
