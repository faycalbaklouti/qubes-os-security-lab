#!/bin/bash
# K1b e2e: unman/shaker sys-git, real qrexec + dom0 policy on bare-metal Qubes OS 4.3.2 (bare-metal host).
# usage: git-run.sh setup | apply stock|patched | test stock|patched | cleanup
set -u
D=/root/e2e/K1b/git; S=e2e-k1b-git; C=e2e-k1b-gitc; POL=/etc/qubes/policy.d/29-e2e-k1b-git.policy
run() { echo "+ [$1] $2"; qvm-run -q --pass-io --no-gui -u "${3:-user}" "$1" "$2"; echo "  (rc=$?)"; }
case "$1" in
setup)
  for q in $S $C; do qvm-create -q --class AppVM --template fedora-44-xfce --label gray $q; qvm-prefs -q $q netvm ''; qvm-prefs -q $q management_dispvm default-dvm; done
  qvm-start -q $S; qvm-start -q $C
  for q in $S $C; do qvm-run -q --pass-io -u root $q "cat > /tmp/deps.tar && tar xf /tmp/deps.tar -C /tmp" < /root/e2e/K1b/pass/deps.tar; done
  for q in $S $C; do run $q 'git --version || (cd /tmp/deps && dnf -q -y --disablerepo="*" install ./git-core-*.rpm ./less-*.rpm ./openssh-clients-*.rpm ./openssh-1*.rpm ./libedit-*.rpm >/dev/null 2>&1; git --version)' root; done
  # The shipped git-qrexec logs with a background "( ...; exec cat) | tee &" line. Under bash 5.3 (Fedora 44's /bin/sh)
  # that background cat also reads git's stdin and the clone hangs (see fedora-client-hang-trace.log). The formula's
  # own template is Debian, where /bin/sh is dash; make the throwaway client's /bin/sh dash to match.
  qvm-run -q --pass-io -u root $C 'cat > /tmp/dash.rpm' < $D/dash-0.5.13.6-1.fc44.x86_64.rpm
  run $C 'rpm -i /tmp/dash.rpm && rpm -q dash' root
  cat > $POL <<P
# temporary, lane K1b: README "Access control" example, limited to the test qubes
qubes.Git  +public  $C  @anyvm  allow target=$S
qubes.Git  *        $C  @anyvm  deny
P
  cat $POL
  ;;
apply)
  K=$2
  test -e /srv/salt/git && { echo "/srv/salt/git exists, refusing"; exit 1; }
  cp -a $D/xfer-git/$K /srv/salt/git
  echo "+ qubesctl --skip-dom0 --targets=$S state.apply git.install   ($K files)"
  qubesctl --skip-dom0 --show-output --targets=$S state.apply git.install 2>&1 | grep -E "Succeeded|Failed|Result|ID:|Total|^$S" | head -30
  qvm-run -q -u root $C 'ln -sf bash /usr/bin/sh' < /dev/null   # Salt's shim needs the stock /bin/sh
  echo "+ qubesctl --skip-dom0 --targets=$C state.apply git.install_client"
  qubesctl --skip-dom0 --show-output --targets=$C state.apply git.install_client 2>&1 | grep -E "Succeeded|Failed|Total|^$C" | head -10
  rm -rf /srv/salt/git
  run $C 'ln -sf dash /usr/bin/sh && readlink -f /bin/sh' root
  run $S 'sha256sum /etc/qubes-rpc/qubes.Git; grep -c QREXEC_SERVICE_ARGUMENT /etc/qubes-rpc/qubes.Git' root
  run $C 'ls -l ~/bin; tail -3 ~/.gitconfig'
  ;;
repos)
  run $S 'set -e; cd ~; for r in public secret; do rm -rf repos/$r; git init -q --bare -b master repos/$r; rm -rf /tmp/seed; git init -q -b master /tmp/seed; cd /tmp/seed; echo "$r contents" > README; [ $r = secret ] && echo "TOKEN=only-for-trusted-qubes" > key.txt; git add -A; git -c user.name=srv -c user.email=srv@e2e commit -qm "$r initial"; git push -q ~/repos/$r master; cd ~; done; for r in public secret; do echo "$r: $(git -C repos/$r log --oneline master | tr "\n" " ")"; done'
  ;;
test)
  K=$2
  run $C 'cat > ~/bin/evil-qrexec <<"X"
#!/bin/sh
# same as git-qrexec, but names repository "public" in the qrexec call and "secret" on stdin
(echo $GIT_EXT_SERVICE 3 secret; exec cat) | qrexec-client-vm e2e-k1b-git qubes.Git+public
X
chmod +x ~/bin/evil-qrexec; rm -rf ~/t; mkdir ~/t'
  echo "=== [$K] normal use: clone, commit, push public with the shipped git-qrexec (remote as add-remote sets it, VM name $S)"
  run $C "export PATH=~/bin:\$PATH; cd ~/t && git clone -q 'ext::git-qrexec $S 3 public' public && cd public && cat README && echo $K >> README && git -c user.name=cli -c user.email=cli@e2e commit -qam 'client $K' && git push -q origin master && git log --oneline -1"
  run $S "git -C ~/repos/public log --oneline -2"
  echo "=== [$K] normal use: fetch public in a second repo set up like the README (git init + remote + pull)"
  run $C "export PATH=~/bin:\$PATH; mkdir ~/t/p2 && cd ~/t/p2 && git init -q && git remote add sg 'ext::git-qrexec $S 3 public' && git pull -q sg master && git log --oneline -1"
  echo "=== [$K] policy: clone secret with the shipped git-qrexec (qubes.Git+secret is denied)"
  run $C "export PATH=~/bin:\$PATH; cd ~/t && timeout 30 git clone -q 'ext::git-qrexec $S 3 secret' secret-direct 2>&1 | tail -2; ls secret-direct 2>&1"
  echo "=== [$K] one-line reproducer: ask for qubes.Git+public, name secret on stdin"
  run $C "printf 'git-upload-pack 3 secret\n0000' | timeout 30 qrexec-client-vm $S qubes.Git+public | head -c 200; echo; echo \"pipe rc=\${PIPESTATUS[1]}\""
  echo "=== [$K] attack: clone secret through the public grant"
  run $C "export PATH=~/bin:\$PATH; cd ~/t && timeout 30 git clone -q ext::evil-qrexec stolen 2>&1 | tail -2; cat stolen/key.txt 2>&1"
  echo "=== [$K] attack: force-push into secret through the public grant"
  run $C "export PATH=~/bin:\$PATH; cd ~/t && rm -rf x && git init -q -b master x && cd x && echo overwritten > README && git add README && git -c user.name=evil -c user.email=evil@e2e commit -qm 'overwritten by client' && timeout 30 git push -q --force ext::evil-qrexec master:master 2>&1 | tail -2; echo push-done"
  run $S "git -C ~/repos/secret log --oneline master; tail -4 /tmp/log2"
  ;;
cleanup)
  for q in $S $C; do qvm-kill -q $q 2>/dev/null; qvm-remove -q -f $q; done
  rm -f $POL; rm -rf /srv/salt/git
  ;;
esac
