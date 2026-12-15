#!/bin/bash
set -u
J=/srv/qubes-lab/runs/completion-20261212/JQ-ADV20-REMOTEVM
L=/srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM
mkdir -p $J/work $J/logs && cd $J/work
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
rm -rf qrexec && git clone -q https://github.com/QubesOS/qubes-core-qrexec qrexec && cd qrexec || exit 1
echo "== origin/main: $(git rev-parse origin/main)"
echo "== bundle heads"; git bundle list-heads $L/patches/remotevm-transport-target-main.bundle
git bundle verify $L/patches/remotevm-transport-target-main.bundle 2>&1 | tail -2
git fetch -q $L/patches/remotevm-transport-target-main.bundle 'refs/heads/*:refs/remotes/bundle/*'
git branch -r
C=96ed05148b42072ef10149eb2f5e29e8a523aab0
echo "== commit object"; git cat-file -p $C | head -6
echo "== tree $(git rev-parse $C^{tree}) parent $(git rev-parse $C^)"
echo "== stat"; git diff --stat $C^ $C
echo "== patch file vs format-patch (diff lines)"; git format-patch -1 $C --stdout | diff <(sed '/^-- $/,$d' $L/patches/remotevm-transport-target-main.patch) <(git format-patch -1 $C --stdout | sed '/^-- $/,$d') && echo IDENTICAL
echo "== uuid_to_name in parser.py"; grep -n "uuid_to_name\|def uuid_to_name" qrexec/policy/parser.py | head -20
echo "== AllowResolution.execute on main"; awk '/^class AllowResolution/,/^class AskResolution/' qrexec/policy/parser.py | head -120
echo "== other users of transport_rpc / relayvm / requested_target"; grep -rn "transport_rpc\|relayvm\|requested_target" --include=*.py --include=*.c --include=*.h . | grep -v "/tests/" | head -40
for n in 246 250 254 133 169 213; do git fetch -q origin pull/$n/head:pr-$n 2>/dev/null; done
echo "== merge-tree: fix vs each open PR touching parser.py"
for n in 246 250 254 133 169 213; do
  printf 'PR #%s: ' $n
  out=$(git merge-tree --write-tree --name-only $C pr-$n 2>&1); rc=$?
  if [ $rc -eq 0 ]; then echo "clean"; else echo "CONFLICT rc=$rc: $(echo "$out" | sed -n '2,6p' | tr '\n' ' ')"; fi
  printf '   (PR vs main alone): '; out2=$(git merge-tree --write-tree --name-only origin/main pr-$n 2>&1); [ $? -eq 0 ] && echo clean || echo "conflict: $(echo "$out2" | sed -n '2,4p' | tr '\n' ' ')"
done
echo "== release4.3"; git log -1 --format='%H %cd %s' origin/release4.3 2>/dev/null
git show origin/release4.3:qrexec/policy/parser.py | grep -n "transport_rpc}+" 
git worktree add -q ../r43 origin/release4.3 2>/dev/null && cd ../r43 && (git cherry-pick -n $C >/dev/null 2>&1 && echo "cherry-pick to release4.3: clean" || { echo "cherry-pick to release4.3: CONFLICT"; git diff --name-only --diff-filter=U; git cherry-pick --abort 2>/dev/null; git reset -q --hard; }) ; git apply --check $L/patches/remotevm-transport-target-r43.patch && echo "r43 patch applies to release4.3: yes"
cd $J/work/qrexec
echo "== tools"; which python3 podman docker 2>&1 | head; python3 --version
