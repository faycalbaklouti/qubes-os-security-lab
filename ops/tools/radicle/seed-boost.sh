#!/bin/sh
# Ask public Radicle seeds to replicate our repositories (the tracker, its backups and the performance review).
#   1. Connect to the permissive seeds the node has heard of: nodes with a public address that the routing
#      table shows seeding at least 500 repositories (seeds that replicate everything they hear about).
#   2. Announce the node's inventory, so those seeds learn about our repositories.
#   3. Sync each repository until at least SEED_MIN seeds hold its current refs (rad sync --replicas).
#   4. Print how many seeds are in sync for each repository.
# Our node doesn't listen for inbound connections (that would publish the host's address), so seeds fetch
# from us over the connections this script opens.
# The passphrase is read from stdin or RAD_PASSPHRASE, as in the other scripts:
#   ssh aws /srv/qubes-lab/radicle/seed-boost.sh < RAD-PASSPHRASE.txt
set -u
export PATH="$HOME/.radicle/bin:$PATH"
if [ -z "${RAD_PASSPHRASE:-}" ] && [ ! -t 0 ]; then IFS= read -r RAD_PASSPHRASE || true; fi
export RAD_PASSPHRASE
MIN=${SEED_MIN:-10}
MAX=${SEED_MAX:-30}
exec 9>/srv/qubes-lab/radicle/.seed-boost.lock
flock -n 9 || { echo "seed-boost.sh is already running" >&2; exit 0; }
rad node status --only nid >/dev/null 2>&1 || { echo "radicle node is not running" >&2; exit 1; }
python3 - <<'PY' > /srv/qubes-lab/radicle/.seed-boost.candidates
import ipaddress, os, sqlite3
db = os.path.expanduser("~/.radicle/node/node.db")
c = sqlite3.connect("file:" + db + "?mode=ro", uri=True)
rows = c.execute("""select a.node, a.value, (select count(*) from routing r where r.node = a.node) as n
                    from addresses a where coalesce(a.banned, 0) = 0 order by n desc""").fetchall()
seen = set()
for node, value, n in rows:
    host = value.rsplit(":", 1)[0].strip("[]")
    if n < 500 or node in seen or host.endswith((".onion", ".dn42", ".ts.net", ".local")) or len(host) > 60:
        continue
    try:
        if not ipaddress.ip_address(host).is_global:
            continue
    except ValueError:
        pass
    seen.add(node)
    print(node + "@" + value)
PY
connected=0; tried=0
while read -r addr; do
  tried=$((tried + 1))
  if timeout 30 rad node connect "$addr" </dev/null >/dev/null 2>&1; then connected=$((connected + 1)); fi
done < /srv/qubes-lab/radicle/.seed-boost.candidates
echo "seeds: connected to $connected of $tried candidates"
rad sync --inventory </dev/null 2>&1 | tail -n 1
for rid in ${SEED_RIDS:-rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW rad:z3qgVcFhcYubVpM9MhgYBan8LqREe rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA}; do
  while read -r addr; do timeout 120 rad sync "$rid" --announce --seed "${addr%%@*}" --timeout 90sec </dev/null >/dev/null 2>&1; done < /srv/qubes-lab/radicle/.seed-boost.candidates
done
# Only our repositories: the node also hosts another project's mirrors, which aren't ours to push.
for rid in ${SEED_RIDS:-rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW rad:z3qgVcFhcYubVpM9MhgYBan8LqREe rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA}; do
  rad sync "$rid" --announce --replicas "$MIN" --replicas-max "$MAX" --timeout 10min </dev/null >/dev/null 2>&1
  n=$(rad sync status "$rid" </dev/null 2>/dev/null | grep -v '(you)' | grep -c '✓')
  echo "$rid seeds in sync: $n"
done
