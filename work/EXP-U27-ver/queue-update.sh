#!/bin/bash
# EXP-U27-ver: replace EXP-U27's two judge-queue manifests by the verified ones (old ones are kept in the lane dir)
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver; J=/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE; M=$V/manifests
for id in EXP-U27-expire-after-suspend-pr EXP-U27-network-requires-firewall-pr; do
  for d in claimed done; do [ -e $J/$d/$id ] || [ -e $J/$d/$id.md ] && { echo "$id is in $d/: a judge has it, not changing the queue"; exit 1; }; done
done
python3 - $M <<'PY' || exit 1
import json, os, sys
m = sys.argv[1]
for fn in sorted(os.listdir(m)):
    if not fn.endswith(".json"):
        continue
    d = json.load(open(os.path.join(m, fn)))
    assert d["id"] + ".json" == fn, fn
    assert set(d) == {"id", "lane", "kind", "target", "planned", "proof", "not_before", "notes"}, sorted(d)
    missing = [p for p in d["planned"] if not os.path.exists(p)]
    assert not missing, missing
    assert d["proof"].startswith("https://github.com/faycalbaklouti/qubes-os-security-lab/blob/"), d["proof"]
    print("%s: %d planned files present, not_before %r, notes %d chars" % (fn, len(d["planned"]), d["not_before"], len(d["notes"])))
PY
mkdir -p $V/manifests-before
cp -p $J/items/EXP-U27-expire-after-suspend-pr.json $J/items/EXP-U27-network-requires-firewall-pr.json $V/manifests-before/ 2>/dev/null
cp $M/EXP-U27-expire-after-suspend-pr.json $J/items/EXP-U27-expire-after-suspend-pr.json
cp $M/EXP-U27-ver-forwarding-waits-for-firewall-pr.json $J/items/EXP-U27-ver-forwarding-waits-for-firewall-pr.json
rm -f $J/items/EXP-U27-network-requires-firewall-pr.json
cp $M/EXP-U27-network-requires-firewall-pr.held.md $J/held/EXP-U27-network-requires-firewall-pr.md
echo "== queue now:"; ls -la $J/items | grep -i u27 | cut -c1-120; ls -la $J/held | grep -i u27 | cut -c1-120
echo "== $(date -u +%FT%TZ) done"
