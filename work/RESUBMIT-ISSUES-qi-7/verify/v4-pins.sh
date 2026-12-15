#!/bin/bash
set -u
R=/srv/qubes-lab/runs/completion-20261212
REPOS=/srv/qubes-lab/repos
T=/srv/qubes-lab/tracker
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"

echo; echo "################ tags and their commits"
for spec in qubes-core-qrexec:v4.3.15 qubes-core-admin-client:v4.3.36 qubes-vmm-xen-stubdom-linux:v4.3.4 qubes-core-admin:v4.3.53; do
  repo=${spec%%:*}; tag=${spec##*:}
  echo "$repo $tag -> $(git -C $REPOS/$repo rev-list -n1 $tag 2>&1) | origin/HEAD $(git -C $REPOS/$repo rev-parse origin/HEAD 2>&1)"
done

echo; echo "################ 11399: qrexec-daemon.c at v4.3.15, lines 813-823"
git -C $REPOS/qubes-core-qrexec show v4.3.15:daemon/qrexec-daemon.c | sed -n '813,823p' | cat -n

echo; echo "################ 11400: what 0843cf91 did to firewall.Set and notes.Set"
git -C $REPOS/qubes-core-admin show 0843cf914472b296d2d32dc2f5bc734a074ae005 -- qubes/api/admin.py | grep -n -A8 -E 'admin\.vm\.(firewall|notes)\.Set' | head -60
echo "--- first commit that has admin.vm.notes.Set:"
git -C $REPOS/qubes-core-admin log --reverse --format='%h %ad %s' --date=short -S'admin.vm.notes.Set' -- qubes/api/admin.py | head -3
echo "--- is 0843cf91 on main, and d6f47cb4?"
for c in 0843cf914472b296d2d32dc2f5bc734a074ae005 d6f47cb4; do git -C $REPOS/qubes-core-admin merge-base --is-ancestor $c origin/HEAD && echo "$c: ancestor of origin/HEAD" || echo "$c: NOT ancestor"; done
git -C $REPOS/qubes-core-admin rev-parse d6f47cb4
echo "--- origin/HEAD lines of the two decorators:"
git -C $REPOS/qubes-core-admin show origin/HEAD:qubes/api/admin.py | grep -n -A3 -E '"admin\.vm\.(firewall|notes)\.Set"'

echo; echo "################ 11401/11402: restore.py at v4.3.36 and at origin/HEAD"
for ref in v4.3.36 9bd168a0688eb48ff711a45994b393adcb1d9945 origin/HEAD; do
  echo "--- $ref ($(git -C $REPOS/qubes-core-admin-client rev-parse $ref))"
  git -C $REPOS/qubes-core-admin-client show $ref:qubesadmin/backup/restore.py | grep -n -E "command_line = \['scrypt'|def cleanup_tar2|unable to extract files for|proc.exitcode != 0|extract_proc.exitcode != 0|def launch_scrypt" | head -12
done
echo "--- is 9bd168a0 an ancestor of origin/HEAD?"
git -C $REPOS/qubes-core-admin-client merge-base --is-ancestor 9bd168a0688eb48ff711a45994b393adcb1d9945 origin/HEAD && echo yes || echo no
git -C $REPOS/qubes-core-admin-client diff --stat 9bd168a0688eb48ff711a45994b393adcb1d9945 origin/HEAD -- qubesadmin/backup/restore.py | tail -2
echo "--- cleanup_tar2 body at v4.3.36:"
git -C $REPOS/qubes-core-admin-client show v4.3.36:qubesadmin/backup/restore.py | sed -n '507,545p'
echo "--- where the restore checks the worker exit code at v4.3.36:"
git -C $REPOS/qubes-core-admin-client show v4.3.36:qubesadmin/backup/restore.py | grep -n -B2 -A6 'proc.is_alive() and proc.exitcode != 0' | head -30

echo; echo "################ 11403: patch 0005 at v4.3.4, line 51, and file path"
git -C $REPOS/qubes-vmm-xen-stubdom-linux show v4.3.4:qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch | sed -n '51p;69p'

echo; echo "################ 11404: anaconda tags near 41.35-3, and 50-qubes.ks there"
git -C $REPOS/qubes-anaconda tag | grep -E '41\.35' | tail -6
for ref in v41.35-3 origin/HEAD; do echo "--- $ref $(git -C $REPOS/qubes-anaconda rev-list -n1 $ref 2>&1)"; git -C $REPOS/qubes-anaconda show $ref:50-qubes.ks 2>&1 | head -6; done
echo "--- qubes-release: tags and key files at v4.3-6"
git -C $REPOS/qubes-qubes-release tag | grep -E '^v?4\.3' | tail -5
git -C $REPOS/qubes-qubes-release ls-tree --name-only -r v4.3-6 2>/dev/null | grep -i 'RPM-GPG' | head -12
git -C $REPOS/qubes-qubes-release log --format='%h %ad %s' --date=short -3 b2387d6 2>/dev/null | head -3

echo; echo "################ 11405: file-sender.c at 02d51a15: where ProcessDirectory recurses"
git -C $REPOS/qubes-core-agent-windows show 02d51a15f681ffc9207e2c02d823126c672c105d:src/qubes-rpc-services/file-sender/file-sender.c | sed -n '300,345p' | cat -n | sed 's/^/  /' | head -60
git -C $REPOS/qubes-core-agent-windows tag | tail -4
git -C $REPOS/qubes-core-agent-windows log --format='%h %ad %s' --date=short -3 origin/HEAD

echo; echo "################ 11406: raw serial lines, control codes removed"
P=$T/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv
strip() { sed -e 's/\x1b\[[0-9;?]*[A-Za-z]/\n/g' -e 's/\x1b([A-Za-z0-9]//g' -e 's/\r//g'; }
for spec in "1-before-stock-oemdrv-serial.log:249 748 760 848 895 896 902 903 927" "2-control-stock-notoem-serial.log:249 746 758 890 891 920 921 922"; do
  f=${spec%%:*}; lines=${spec##*:}
  echo "--- $f (sha of tracker file at e970615b: $(git -C $T show e970615be0032ceb6324c143c15bdce27b775d09:proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/$f | sha256sum | cut -c1-16), working copy: $(sha256sum $P/$f | cut -c1-16))"
  for n in $lines; do echo "[$n]"; sed -n "${n}p" $P/$f | strip | grep -v '^$' | cut -c1-200; done
done

echo; echo "################ attribution: model lines and steps for the eight issues and their PRs"
python3 - <<'PY'
import json
R='/srv/qubes-lab/runs/completion-20261212'
d=json.load(open(R+'/RESUBMIT-ATTRIB/attribution.json'))
want=['qubes-issues/issues/%d' % n for n in range(11399, 11407)] + ['qubes-core-qrexec/pull/256','qubes-core-admin/pull/1019','qubes-core-admin-client/pull/545','qubes-anaconda/pull/42','qubes-anaconda/pull/43','qubes-qubes-release/pull/38']
for it in d['attribution']:
    u=it.get('url','')
    if any(u.endswith(w) for w in want):
        print('==', it.get('item'))
        print('   line:', it.get('line'))
        for step, entries in (it.get('steps') or {}).items():
            for e in entries:
                print('   %-12s %-18s %s | %s' % (step, e.get('model'), (e.get('session_or_lane') or '')[:70], (e.get('basis') or '')[:110]))
        for un in it.get('unknown') or []:
            print('   unknown: %-12s %s' % (un.get('step'), (un.get('reason') or '')[:150]))
print('generated:', d.get('generated'))
PY
