cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE
for f in held/TIGHTEN-POSTS-20261214-r04-QubesOS-qubes-mgmt-salt-50.md held/TIGHTEN-POSTS-20261214-r28-QubesOS-qubes-issues-11412.md held/EXP-U45-qubes-ansible-unique-mgmt-dispvm-pr.md items/TIGHTEN-POSTS-20261214-r04-QubesOS-qubes-mgmt-salt-50.json items/EXP-U45-qubes-ansible-unique-mgmt-dispvm-pr.json; do echo "#### $f"; cat $f; echo; done
echo "#### t6-live proof README (head)"
sed -n '1,40p' /srv/qubes-lab/tracker/proofs/t6-live__mgmt-salt-disp-mgmt-name-collision/README.md | cut -c1-400
echo "#### held dir and items dir listing of pr-revision style items (format examples)"
ls -t items | head -30
grep -l '"kind": *"pr-revision"' items/*.json 2>/dev/null | tail -5
grep -l '"kind": *"pr-keep"' items/*.json 2>/dev/null | tail -5
