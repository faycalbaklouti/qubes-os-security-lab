#!/bin/bash
# Harness checks for ben-grande/qusal#148 on trees/<arm>/ (main, head = old PR
# head, new = this branch, revA/revB/revC = this branch with one fix reverted).
#  1. qvm-wireguard with stubbed qvm-* tools (pytest), under mawk and gawk
#  2. qrexec policy parser on the rendered sys-audio and sys-usb policies
#  3. 50-sys-wireguard-var without DNS=, loaded with nft in a network
#     namespace through both reload paths, then with DNS= added
set -u
H=$(cd "$(dirname "$0")" && pwd)
V=/srv/lanes/RESUBMIT-V3-ben-grande-qusal/tmp/venv
QREXEC=/srv/lanes/RESUBMIT-V3-ben-grande-qusal/tmp/qubes-core-qrexec

echo "## environment"
date -u
nft --version; shellcheck --version | sed -n 2p
echo "qubes-core-qrexec $(git -C "$QREXEC" rev-parse --short HEAD)"
for a in main head new revA revB revC; do echo "$a $(cat "$H/trees/$a/REV")"; done

echo; echo "# 1. qvm-wireguard, stubbed qvm-* tools"
for awk in mawk gawk; do
  for a in main head new revA; do
    echo "## $a, $awk"
    AWK=$awk QVM_WIREGUARD="$H/trees/$a/salt/sys-wireguard/files/admin/bin/qvm-wireguard" \
      "$V/bin/python" -m pytest -q -p no:cacheprovider "$H/test_qvm_wireguard.py" 2>&1 |
      grep -E '^(FAILED|[0-9]+ (passed|failed))|passed|failed' | sed 's/ - .*//'
  done
done

echo; echo "# 2. qrexec policy parser"
PYTHONPATH="$QREXEC" "$V/bin/python" - "$H" <<'PY'
import pathlib, sys, jinja2
from qrexec.policy import parser
h = pathlib.Path(sys.argv[1])
for arm in ("main", "head", "new", "revB"):
    for comp in ("sys-audio", "sys-usb"):
        f = h / "trees" / arm / "salt" / comp / "files/admin/policy/default.policy"
        salt = {"pillar.get": lambda key, default=None: default}
        text = jinja2.Template(f.read_text()).render(salt=salt, sls_path=comp)
        try:
            p = parser.StringPolicy(policy={"__main__": text})
            ev = [r.argument for r in p.rules
                  if r.service == "admin.Events" and r.argument and "property" in r.argument]
            print(arm, comp, "parses,", len(p.rules), "rules; audiovm event rules:", ev)
        except Exception as e:
            print(arm, comp, "ERROR", e)
PY

echo; echo "# 3. 50-sys-wireguard-var in a network namespace"
base_nft='
table ip qubes {
  chain custom-input {}
  chain custom-forward {}
  chain dnat-dns { type nat hook prerouting priority dstnat; policy accept; }
  chain forward { type filter hook forward priority filter; policy accept; jump custom-forward; }
}
table ip6 qubes {
  chain custom-input {}
  chain custom-forward {}
  chain dnat-dns { type nat hook prerouting priority dstnat; policy accept; }
  chain forward { type filter hook forward priority filter; policy accept; jump custom-forward; }
}'
for a in main head new revC; do
  d=$(mktemp -d)
  f="$H/trees/$a/salt/sys-wireguard/files/server/qubes-firewall.d"
  sed -e "s|/etc/wireguard/wireguard.conf|$d/wg.conf|; s|/var/run/wireguard/dnat.nft|$d/dnat.nft|; s|^ln -sf.*||" \
    "$f/50-sys-wireguard-var" > "$d/50"
  sed -e "s|/var/run/wireguard/dnat.nft|$d/dnat.nft|" "$f/60-sys-wireguard-nat" > "$d/60"
  cp "$f/55-sys-wireguard-tunnel" "$d/55"
  printf '[Interface]\nPrivateKey = x\nAddress = 10.64.0.2/32\n' > "$d/wg.conf"
  printf '%s\n' "$base_nft" > "$d/base.nft"
  echo "## $a"
  unshare -n sh -c "
    count() { printf 'custom-dnat ip/ip6: %s/%s, custom-forward ip/ip6: %s/%s\n' \
      \$(nft list chain ip qubes custom-dnat | grep -c -E 'drop|dnat to') \
      \$(nft list chain ip6 qubes custom-dnat | grep -c -E 'drop|dnat to') \
      \$(nft list chain ip qubes custom-forward | grep -c 'dport 53') \
      \$(nft list chain ip6 qubes custom-forward | grep -c 'dport 53'); }
    nft -f $d/base.nft
    echo '(network hook path: 50, 60) no DNS=, run 1'; sh $d/50 && nft -f $d/60 && count
    echo '(network hook path: 50, 60) no DNS=, run 2'; sh $d/50 && nft -f $d/60 && count
    nft list chain ip qubes custom-dnat | grep -E 'drop|dnat' | sed 's/^\s*/  ip  custom-dnat: /'
    nft list chain ip qubes custom-forward | grep -E 'dport 53' | sed 's/^\s*/  ip  custom-forward: /'
    echo '(full reload: 50, 55, 60) no DNS='; sh $d/50 && nft -f $d/55 && nft -f $d/60 && count
    printf 'DNS = 198.51.100.53\n' >> $d/wg.conf
    echo '(network hook path: 50, 60) DNS = 198.51.100.53 added'; sh $d/50 && nft -f $d/60 && count
    nft list chain ip qubes custom-dnat | grep -E 'drop|dnat' | sed 's/^\s*/  ip  custom-dnat: /'
    nft list chain ip qubes custom-forward | grep -E 'dport 53' | sed 's/^\s*/  ip  custom-forward: /'
  " 2>&1
  rm -rf "$d"
done
