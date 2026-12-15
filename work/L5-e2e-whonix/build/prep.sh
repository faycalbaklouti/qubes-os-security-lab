#!/bin/bash
# Clone each repo, fetch PR head, create base/ and head/ trees
set -e
cd /srv/qubes-lab/runs/completion-20261212/L5-e2e-whonix/build
while read repo upstream n; do
  [ -d src/$repo ] || git clone -q /srv/qubes-lab/repos/$repo src/$repo
  git -C src/$repo fetch -q https://github.com/$upstream.git "+pull/$n/head:refs/heads/pr" "+refs/heads/$(git -C src/$repo ls-remote --symref https://github.com/$upstream.git HEAD | awk "/^ref:/{sub(\"refs/heads/\",\"\",\$2);print \$2}"):refs/heads/upstream"
  mb=$(git -C src/$repo merge-base pr upstream)
  for v in base head; do rm -rf trees/$v/$repo; mkdir -p trees/$v; done
  git -C src/$repo archive --prefix=$repo/ $mb | tar -x -C trees/base
  git -C src/$repo archive --prefix=$repo/ pr | tar -x -C trees/head
  echo "$repo pr=$(git -C src/$repo rev-parse pr) base=$mb upstream=$(git -C src/$repo rev-parse upstream)"
done <<LIST
open-link-confirmation Kicksecure/open-link-confirmation 6
privleap Kicksecure/privleap 12
systemcheck Kicksecure/systemcheck 8
tor-control-panel Kicksecure/tor-control-panel 7
anon-gw-anonymizer-config Whonix/anon-gw-anonymizer-config 11
kloak Whonix/kloak 60
qubes-whonix Whonix/qubes-whonix 11
whonix-firewall Whonix/whonix-firewall 22
qubes-core-admin-addon-whonix QubesOS/qubes-core-admin-addon-whonix 32
LIST
