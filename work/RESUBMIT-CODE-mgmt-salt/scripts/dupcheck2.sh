cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE
date -u +%FT%TZ
for d in items claimed done held; do
  echo "== $d"
  ls -la $d 2>/dev/null | grep -i -E 'mgmt-salt|11412|U17|10243|qubes-ansible|U45' | cut -c1-200
  grep -l -i -E 'qubes-mgmt-salt#50|qubes-mgmt-salt/pull/50|qubes-issues#11412|issues/11412' $d/* 2>/dev/null | head -20
done
echo "== submissions.md"
grep -n -i -E 'mgmt-salt|11412|10243' /srv/qubes-lab/tracker/docs/submissions.md | cut -c1-400
echo "== tracker proofs"
ls -d /srv/qubes-lab/tracker/proofs/*mgmt-salt* 2>/dev/null
ls -la /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/ 2>/dev/null | head -30
echo "== tracker advisory / notes mentioning disp-mgmt"
grep -rl -i 'disp-mgmt' /srv/qubes-lab/tracker --include=*.md 2>/dev/null | grep -v '/proofs/' | head -20
cd /srv/qubes-lab/tracker && git log -1 --format='%H %ad' --date=iso
echo "== other lanes on the same PR"
ls -d /srv/qubes-lab/runs/completion-20261212/*mgmt-salt* /srv/qubes-lab/runs/completion-20261212/*U17* /srv/qubes-lab/runs/completion-20261212/*U45* 2>/dev/null
