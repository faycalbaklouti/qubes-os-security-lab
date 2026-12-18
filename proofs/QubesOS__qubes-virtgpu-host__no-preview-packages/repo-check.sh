#!/bin/sh
# Lists the Qubes OS package repositories whose metadata could be read and searches the package
# names in each for the VirtIO-GPU preview's parts. A control search shows that the parser finds names.
set -u
NAMES='virtgpu|vhost|virglrenderer|rutabaga|cross-domain|wl-cross'
date -u +%FT%TZ
echo "names searched (case-insensitive, anywhere in the package name): $NAMES"
tmp=$(mktemp -d)
echo '== RPM repositories (yum.qubes-os.org), package names from primary.xml'
for rel in r4.3 r4.4; do
  for repo in current current-testing security-testing; do
    for part in host/fc41 vm/fc41 vm/fc42 vm/fc43 vm/fc44 vm/fc45; do
      url="https://yum.qubes-os.org/$rel/$repo/$part"
      code=$(curl -s -o "$tmp/repomd.xml" -w '%{http_code}' --max-time 60 "$url/repodata/repomd.xml")
      if [ "$code" != 200 ]; then echo "$rel/$repo/$part: HTTP $code"; continue; fi
      primary=$(grep -o 'repodata/[^"]*primary\.xml[^"]*' "$tmp/repomd.xml" | head -1)
      curl -s --max-time 300 -o "$tmp/primary" "$url/$primary"
      case "$primary" in *.gz) zcat "$tmp/primary" ;; *.xz) xzcat "$tmp/primary" ;; *.zst) zstdcat "$tmp/primary" ;; *) cat "$tmp/primary" ;; esac > "$tmp/primary.xml"
      total=$(grep -c '<package type="rpm">' "$tmp/primary.xml")
      grep -o '<name>[^<]*</name>' "$tmp/primary.xml" | sed 's/<[^>]*>//g' | sort -u > "$tmp/names"
      hits=$(grep -Ei "$NAMES" "$tmp/names" | tr '\n' ' ')
      control=$(grep -c '^qubes-' "$tmp/names")
      echo "$rel/$repo/$part: $total packages, $control names starting with qubes-, matches: ${hits:-none}"
    done
  done
done
echo '== Debian repositories (deb.qubes-os.org), package names from Packages'
for suite in bookworm bookworm-testing bookworm-securitytesting trixie trixie-testing trixie-securitytesting; do
  url="https://deb.qubes-os.org/r4.3/vm/dists/$suite/main/binary-amd64/Packages.gz"
  code=$(curl -s -o "$tmp/Packages.gz" -w '%{http_code}' --max-time 120 "$url")
  if [ "$code" != 200 ]; then echo "r4.3/vm $suite: HTTP $code"; continue; fi
  zcat "$tmp/Packages.gz" | sed -n 's/^Package: //p' | sort -u > "$tmp/names"
  hits=$(grep -Ei "$NAMES" "$tmp/names" | tr '\n' ' ')
  echo "r4.3/vm $suite: $(wc -l < "$tmp/names") package names, $(grep -c '^qubes-' "$tmp/names") starting with qubes-, matches: ${hits:-none}"
done
rm -rf "$tmp"
