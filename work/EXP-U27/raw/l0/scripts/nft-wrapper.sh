#!/bin/sh
# EXP-U27 test wrapper: make nft fail only when qubes-firewall calls it and a flag file exists.
if [ -e /run/u27-nft-fail ] || [ -e /rw/config/u27-nft-fail-boot ]; then
  if tr '\0' ' ' < /proc/$PPID/cmdline 2>/dev/null | grep -q qubes-firewall; then
    echo "u27: simulated nft failure" >&2; exit 1
  fi
fi
exec /usr/sbin/nft "$@"
