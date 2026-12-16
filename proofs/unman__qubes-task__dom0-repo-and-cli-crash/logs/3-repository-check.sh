#!/bin/sh
# Read-only HTTP checks of the 3isec repository: repository metadata and its signature, and the package listing.
date -u +%Y-%m-%dT%H:%M:%SZ
for u in https://qubes.3isec.org/rpm/r4.3/current/dom0/fc41/repodata/repomd.xml https://qubes.3isec.org/rpm/r4.3/current/dom0/fc41/repodata/repomd.xml.asc https://qubes.3isec.org/rpm/r4.3/templates/repodata/repomd.xml https://qubes.3isec.org/rpm/r4.3/templates/repodata/repomd.xml.asc; do
  printf '%s ' "$u"; curl -s -o /dev/null -m 30 -w '%{http_code}\n' "$u"
done
echo '--- listing'
curl -s -m 30 https://qubes.3isec.org/rpm/r4.3/current/dom0/fc41/ | grep -o 'href="[^"]*\.rpm"' | sed 's/href="//; s/"$//' | sort
