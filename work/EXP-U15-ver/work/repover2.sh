#!/bin/bash
for u in https://deb.kicksecure.com/dists/trixie/InRelease https://deb.whonix.org/dists/trixie/InRelease; do
  echo "== $u"; curl -sS --max-time 40 -o /tmp/u15v-inrel -w "http=%{http_code} size=%{size_download}\n" "$u" 2>&1; grep -E "^(Suite|Codename|Date|Components|Architectures):" /tmp/u15v-inrel | head -6; grep -E "main/binary-amd64/Packages" /tmp/u15v-inrel | head -4
done
rm -f /tmp/u15v-inrel
for base in https://deb.kicksecure.com https://deb.whonix.org; do
  for suite in trixie trixie-testers trixie-developers; do
    for ext in xz gz ""; do
      url=$base/dists/$suite/main/binary-amd64/Packages${ext:+.$ext}
      code=$(curl -sS --max-time 60 -o /tmp/u15v-pk -w "%{http_code}" "$url" 2>/dev/null)
      [ "$code" = 200 ] || continue
      case "$ext" in xz) xz -dc /tmp/u15v-pk > /tmp/u15v-pk.txt;; gz) gzip -dc /tmp/u15v-pk > /tmp/u15v-pk.txt;; *) cp /tmp/u15v-pk /tmp/u15v-pk.txt;; esac
      printf "%s %s: " "$base" "$suite"
      for p in whonix-firewall security-misc-shared uwt helper-scripts qubes-whonix; do
        v=$(grep -A8 "^Package: $p$" /tmp/u15v-pk.txt | grep -m1 "^Version:" | cut -d" " -f2)
        printf "%s=%s " "$p" "${v:-none}"
      done; echo; break
    done
  done
done
rm -f /tmp/u15v-pk /tmp/u15v-pk.txt
