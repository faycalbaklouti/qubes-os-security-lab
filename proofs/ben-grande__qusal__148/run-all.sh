#!/bin/bash
# Lane I test run on AWS: qvm-wireguard pytest (main / PR head / revised),
# shellcheck, qrexec policy parse of sys-audio and sys-usb, and nft load of the
# 50-sys-wireguard-var output in a network namespace.
set -u
L=/srv/qubes-lab/runs/completion-20261212/I-qusal148
cd "$L"
for rev in main head new; do
  echo "===== pytest qvm-wireguard @ $rev ($(cat trees/$rev/REV))"
  QVM_WIREGUARD="$L/trees/$rev/salt/sys-wireguard/files/admin/bin/qvm-wireguard" \
    python3 -m pytest -q -p no:cacheprovider tests/test_qvm_wireguard.py 2>&1 | tail -n 15
done

echo "===== shellcheck (new)"
shellcheck trees/new/salt/sys-wireguard/files/admin/bin/qvm-wireguard \
  trees/new/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var \
  && echo "shellcheck: clean"

echo "===== qrexec policy parse (qubes-core-qrexec $(git -C /srv/qubes-lab/repos/qubes-core-qrexec rev-parse --short HEAD))"
for rev in main head new; do
  for f in sys-audio sys-usb; do
    cp "trees/$rev/salt/$f/files/admin/policy/default.policy" "policy/$rev-$f.policy.jinja"
  done
done
python3 - <<'PY'
import sys, pathlib, re
sys.path.insert(0, "/srv/qubes-lab/repos/qubes-core-qrexec")
from qrexec.policy import parser
for rev in ("main", "head", "new"):
    for comp in ("sys-audio", "sys-usb"):
        f = pathlib.Path(f"policy/{rev}-{comp}.policy.jinja")
        import jinja2
        salt = {"pillar.get": lambda key, default=None: default}
        text = jinja2.Template(f.read_text()).render(salt=salt, sls_path=comp)
        try:
            p = parser.StringPolicy(policy={"__main__": text})
            ev = [r for r in p.rules if r.service == "admin.Events" and r.argument and "property" in r.argument]
            print(rev, comp, "OK", len(p.rules), "rules; property event rules:", [r.argument for r in ev])
        except Exception as e:
            print(rev, comp, "ERROR", e)
PY

echo "===== 50-sys-wireguard-var without DNS=, nft load in a netns"
for rev in main new; do
  d=$(mktemp -d "$L/nft-$rev.XXXX")
  sed -e "s|/etc/wireguard/wireguard.conf|$d/wg.conf|; s|/var/run/wireguard/dnat.nft|$d/dnat.nft|; s|^ln -sf.*||" \
    "trees/$rev/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var" > "$d/var.sh"
  printf '[Interface]\nPrivateKey = x\nAddress = 10.0.0.2/32\n' > "$d/wg.conf"
  sh "$d/var.sh"
  cat > "$d/load.nft" <<'EOF'
table ip qubes {
  chain custom-dnat {}
  chain custom-forward {}
  chain dnat-dns { type nat hook prerouting priority dstnat; policy accept; jump custom-dnat; }
  chain forward { type filter hook forward priority filter; policy accept; jump custom-forward; }
}
table ip6 qubes {
  chain custom-dnat {}
  chain custom-forward {}
  chain dnat-dns { type nat hook prerouting priority dstnat; policy accept; jump custom-dnat; }
  chain forward { type filter hook forward priority filter; policy accept; jump custom-forward; }
}
EOF
  cat "$d/dnat.nft" >> "$d/load.nft"
  echo "--- $rev generated rules:"; cat "$d/dnat.nft"
  echo "--- $rev nft -f in netns:"
  sudo -n unshare -n sh -c "nft -f '$d/load.nft' && nft list chain ip qubes custom-dnat && nft list chain ip qubes custom-forward && nft list chain ip6 qubes custom-forward" 2>&1 | grep -v '^\s*$'
  echo "rc=$?"
  rm -rf "$d"
done
