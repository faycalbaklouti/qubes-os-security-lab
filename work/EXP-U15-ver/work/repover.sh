#!/bin/bash
# What do the Whonix / Kicksecure apt repos ship right now? (read-only HTTP GETs)
for base in https://deb.whonix.org https://deb.kicksecure.com; do
  for suite in trixie trixie-proposed-updates trixie-testers trixie-developers; do
    url=$base/dists/$suite/main/binary-amd64/Packages.xz
    out=$(curl -fsS --max-time 40 "$url" 2>/dev/null | xz -dc 2>/dev/null | awk -v RS= '/^Package: (whonix-firewall|security-misc-shared|uwt|helper-scripts|qubes-whonix)\n/ {pkg=""; ver=""; n=split($0, L, "\n"); for (i=1;i<=n;i++){ if (L[i] ~ /^Package: /) pkg=substr(L[i],10); if (L[i] ~ /^Version: /) ver=substr(L[i],10)} printf "%s=%s ", pkg, ver}')
    echo "$base $suite: ${out:-<none or fetch failed>}"
  done
done
date -u +%FT%TZ
