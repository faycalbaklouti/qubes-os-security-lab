#!/bin/bash
## Round-4 verification of the three-type tree: rewrap the fix commit message, export trees,
## run the dry-run suite on each commit and on mutation arms, generate rulesets per mode, build .debs.
set -o errexit -o nounset -o pipefail
D=/srv/lanes/RESUBMIT-V3-Whonix-whonix-firewall
S=/var/tmp/rv3wfw
W="$D/work/whonix-firewall"
T="$S/trees"; O="$S/out"
rm -rf "$T" "$O"; mkdir -p "$T" "$O/debs"

cd "$W"
old_head=$(git rev-parse rework-3type)
old_tree=$(git rev-parse rework-3type^{tree})
git checkout -q -B rework-3type-r4 rework-3type~2
git cherry-pick rework-3type~1 >/dev/null
git commit -q --amend --file "$S/msg2-3type.txt"
git cherry-pick "$old_head" >/dev/null
new_head=$(git rev-parse HEAD)
new_tree=$(git rev-parse HEAD^{tree})
echo "old head $old_head tree $old_tree"
echo "new head $new_head tree $new_tree"
[ "$old_tree" = "$new_tree" ] || { echo "TREE CHANGED"; exit 1; }
git branch -f rework-3type "$new_head"
git checkout -q rework-3type
git branch -D rework-3type-r4 >/dev/null

export_tree() { mkdir -p "$T/$1"; git archive "$2" | tar -x -C "$T/$1"; }
export_tree base master
export_tree n1 rework-3type~2
export_tree n2 rework-3type~1
export_tree n3 rework-3type

f=usr/bin/whonix-workstation-firewall
nd='      ${nftables_cmd} add rule inet filter output icmpv6 type "{ nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert }" counter accept'
rej='      ${nftables_cmd} add rule inet filter output meta l4proto != tcp counter reject'
[ "$(sed -n 397p "$T/n3/$f")" = "$nd" ] && [ "$(sed -n 398p "$T/n3/$f")" = "$rej" ] || { echo "line layout unexpected"; exit 1; }
[ "$(sed -n 426p "$T/n3/$f")" = '        ${nftables_cmd} add rule inet filter output counter accept' ] || { echo "accept line unexpected"; exit 1; }

arm() { rm -rf "$T/$1"; cp -a "$T/n3" "$T/$1"; }
## fix reverted, tests kept (equals master plus both test commits)
arm reverted; cp "$T/base/$f" "$T/reverted/$f"; cp "$T/base"/test-output/new/workstation-*.nft "$T/reverted/test-output/new/"
arm swapped; sed -i '397{h;d};398G' "$T/swapped/$f"
arm below-accept; sed -i "426r /dev/stdin" "$T/below-accept/$f" <<EOF
  ${nd}
  ${rej}
EOF
sed -i '397,398c\      true' "$T/below-accept/$f"
arm nd-drop; sed -i '397s/counter accept$/counter drop/' "$T/nd-drop/$f"
arm nd-no-advert; sed -i '397s/, nd-neighbor-advert//' "$T/nd-no-advert/$f"
arm nd-five; sed -i '397s/nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert/nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect/' "$T/nd-five/$f"

for a in reverted swapped below-accept nd-drop nd-no-advert nd-five; do
  echo "--- arm $a vs n3"; diff "$T/n3/$f" "$T/$a/$f" || true
  bash -n "$T/$a/$f"
done

run() { podman run --rm --cap-add=NET_ADMIN --network=none -v "$T":/trees:ro,Z -v "$O":/out:Z -v "$D/ci":/ci:ro,Z rv3wfw-ci "$@"; }
echo "=== suite"
for n in base n1 n2 n3 reverted swapped below-accept nd-drop nd-no-advert nd-five; do run bash /ci/run-suite.sh "$n"; done
echo "=== modes"
for n in base n3; do run bash /ci/ws-modes.sh "$n"; done
for m in full allow-udp timesync ip-list tunnel; do
  if diff "$O/modes-base/$m.nft" "$O/modes-n3/$m.nft" > "$O/mode-$m.diff"; then echo "IDENTICAL: $m"; else echo "CHANGED: $m"; cat "$O/mode-$m.diff"; fi
done
echo "=== generated vs tracked"
for m in default:full ip-list:ip-list timesync:timesync; do
  g="${m%%:*}"; mm="${m##*:}"
  if diff <(grep -v skuid "$T/n3/test-output/new/workstation-$g.nft") <(grep -v skuid "$O/modes-n3/$mm.nft") >/dev/null; then echo "workstation-$g: same (skuid lines excluded)"; else echo "workstation-$g: DIFFERS"; diff "$T/n3/test-output/new/workstation-$g.nft" "$O/modes-n3/$mm.nft" | head; fi
done
echo "=== build"
podman run --rm -v "$T":/trees:ro,Z -v "$O":/out:Z -v "$D/ci":/ci:ro,Z rv3wfw-ci bash /ci/build-debs.sh base n3
echo "--- stock vs fix (files that differ):"
diff "$O/debs/sums-base.txt" "$O/debs/sums-n3.txt" || true
echo "=== shortstat"
git -C "$W" diff --shortstat master rework-3type
git -C "$W" diff --numstat master rework-3type
echo R4_VERIFY_DONE
