#!/bin/sh
set -u
K=https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git
echo "fetched from $K at $(date -u +%FT%TZ)"
echo
echo "== Commits in the log of drivers/xen/privcmd.c at each tag (the four newest)"
for t in v6.6.129 v6.6.130; do
  pat="/commit/drivers/xen/privcmd.c\\?h=$t&amp;id=[0-9a-f]{40}"
  printf '%s\n' "\$ curl -sf '$K/log/drivers/xen/privcmd.c?h=$t' | grep -oE '$pat' | sed -E 's/.*id=([0-9a-f]{12}).*/\\1/' | head -4"
  curl -sf "$K/log/drivers/xen/privcmd.c?h=$t" | grep -oE "$pat" | sed -E 's/.*id=([0-9a-f]{12}).*/\1/' | head -4
  echo
done
echo "== Spanning tree state of a new Linux bridge (br_dev_setup)"
for t in v6.6.44 v6.18.62; do
  echo "\$ curl -sf '$K/plain/net/bridge/br_device.c?h=$t' | grep -n 'stp_enabled'"
  curl -sf "$K/plain/net/bridge/br_device.c?h=$t" | grep -n 'stp_enabled'
  echo
done
