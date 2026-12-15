#!/bin/bash
set -e
GITID=(-c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com)
P=/srv/e2e/if2/patches
mk() { # repo branch patch msg
  cd /srv/e2e/if2/src/$1
  git checkout -q -B $2 origin/main
  git apply --check $P/$3 && git apply $P/$3
  git "${GITID[@]}" commit -q -a -F $P/$4
  git log -1 --format='%H%n author: %an <%ae>%n committer: %cn <%ce>%n%n%B' ; git show --stat --format= HEAD
  git checkout -q -B $2-r4.3 origin/release4.3
  git "${GITID[@]}" cherry-pick -x $2 >/dev/null && echo "r4.3 cherry-pick: $(git rev-parse HEAD) on $(git rev-parse --short origin/release4.3)"
  git format-patch -1 $2 --stdout > $P/$1-$2.patch; echo "exported $P/$1-$2.patch"
}
mk qubes-core-agent-linux fix-filecopy-gui-tree-check-error 10621.patch 10621.msg
echo; mk qubes-linux-utils fix-unpack-refused-symlink-name 10936.patch 10936.msg
cd /srv/e2e/if2/src/qubes-core-agent-linux && git checkout -q fix-filecopy-gui-tree-check-error && shellcheck --version | head -2 && shellcheck -e SC1117 qubes-rpc/qvm-copy-to-vm.gnome && echo "shellcheck (patched): clean"
git show origin/main:qubes-rpc/qvm-copy-to-vm.gnome > /tmp/if2-orig.gnome && shellcheck -e SC1117 /tmp/if2-orig.gnome && echo "shellcheck (main): clean"; bash -n qubes-rpc/qvm-copy-to-vm.gnome && echo "bash -n: ok"
