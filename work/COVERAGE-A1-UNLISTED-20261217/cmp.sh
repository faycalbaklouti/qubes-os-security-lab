cd /srv/qubes-lab/repos
for pair in "qubes-template-whonix QubesOS/qubes-template-whonix" "qubes-template-kicksecure QubesOS/qubes-template-kicksecure" "anon-connection-wizard Kicksecure/anon-connection-wizard" "anon-connection-wizard Whonix/anon-connection-wizard"; do
 set -- $pair; echo "== $2 (vs clone $1)"
 timeout 30 git ls-remote --heads https://github.com/$2.git | while read sha ref; do
  s=$(echo $sha | cut -c1-12)
  if git -C $1 cat-file -e "$sha^{commit}" 2>/dev/null; then
   anc=$(git -C $1 merge-base --is-ancestor $sha origin/master && echo ancestor-of-master || echo not-ancestor)
   echo "$ref $s present $anc $(git -C $1 log -1 --format=%ad --date=short $sha)"
  else echo "$ref $s MISSING-in-clone"; fi
 done
done
echo; echo "clone heads:"
for d in qubes-template-whonix qubes-template-kicksecure anon-connection-wizard; do git -C $d for-each-ref --format="$d %(refname:short) %(objectname:short=12) %(committerdate:short)" refs/remotes; done
cd qubes-builderv2 && git log -1 --format="builderv2 %h %ad" --date=short
grep -rn -A4 -E "template-whonix:|template-kicksecure:" example-configs/ | grep -E "url|branch"
