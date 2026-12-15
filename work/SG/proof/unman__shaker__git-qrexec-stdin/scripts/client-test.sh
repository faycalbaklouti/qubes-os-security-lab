#!/bin/bash
# runs as user in a client qube: client-test.sh <server> <label> <runs>
S=$1; L=$2; N=$3
export PATH=/home/user/bin:$PATH
echo "client $(hostname): /bin/sh -> $(readlink -f /bin/sh) ($(sh -c 'echo ${BASH_VERSION:-not bash}')), $(git --version)"
echo "git-qrexec sha256 $(sha256sum < ~/bin/git-qrexec | cut -c1-16)"
reap() { pkill -u user -f '^git ' ; pkill -u user -f 'qrexec-client-vm' ; pkill -u user -x cat; pkill -u user -x tee; sleep 1; }
rm -rf ~/t; mkdir ~/t; cd ~/t
one() { # one <name> <cmd...>; prints rc, seconds, and bytes the logging line wrote to ~/log2
  local name=$1; shift; local t0=$EPOCHREALTIME
  timeout -k 5 60 "$@" >/tmp/out 2>&1; local rc=$?
  local dt=$(awk "BEGIN{print $EPOCHREALTIME - $t0}")
  local hung=""; [ $rc = 124 ] && hung=" HUNG(timeout 60s)"
  printf '%s %-22s rc=%-3s %5.1fs  ~/log2=%s bytes%s\n' "$(date -u +%T)" "$name" "$rc" "$dt" "$(wc -c < ~/log2 2>/dev/null)" "$hung"
  [ $rc != 0 ] && { tail -2 /tmp/out | sed 's/^/      | /'; reap; }
  return $rc
}
for i in $(seq 1 $N); do
  one "clone big #$i" git clone -q "ext::git-qrexec $S 3 big" big$i && echo "      ok: $(git -C big$i rev-parse --short HEAD), $(ls big$i | wc -l) files, git fsck rc=$(git -C big$i fsck --no-progress >/dev/null 2>&1; echo $?)"
done
for i in $(seq 1 $N); do
  one "clone small #$i" git clone -q "ext::git-qrexec $S 3 small" small$i && echo "      ok: $(cat small$i/README)"
done
# push: a new repo as in the README ("git init; add-remote sg; ... git push --set-upstream sg master"),
# with 4 MB of new random data per push
git init -q -b master p; cd p; git remote add sg "ext::git-qrexec $S 3 push"
for i in $(seq 1 $N); do
  head -c 4000000 /dev/urandom > blob$i.bin; git add blob$i.bin; git -c user.name=cli -c user.email=cli@e2e commit -qm "$L $i"
  one "push 4MB #$i" git push -q sg "master:refs/heads/$L-$i" && echo "      ok: pushed $(git rev-parse --short HEAD)"
done
cd ~/t
# README flow on the small repo: git init, remote, pull, commit, push --set-upstream
one "readme pull small" sh -c "mkdir s && cd s && git init -q -b master && git remote add sg 'ext::git-qrexec $S 3 small' && git pull -q sg master" && echo "      ok: $(cat s/README)"
