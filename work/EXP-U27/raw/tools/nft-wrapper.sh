#!/bin/sh
# EXP-U27 test wrapper: make nft fail only when qubes-firewall calls it and a flag file exists.
# /run/u27-nft-fail or /rw/config/u27-nft-fail-boot: every call fails.
# /rw/config/u27-nft-fail-once: only the first call after boot fails (a transient failure).
if tr '\0' ' ' < /proc/$PPID/cmdline 2>/dev/null | grep -q qubes-firewall; then
  if [ -e /run/u27-nft-fail ] || [ -e /rw/config/u27-nft-fail-boot ]; then
    echo "u27: simulated nft failure" >&2; exit 1
  fi
  if [ -e /rw/config/u27-nft-fail-once ] && [ ! -e /run/u27-nft-failed-once ]; then
    : > /run/u27-nft-failed-once; echo "u27: simulated nft failure (first call after boot only)" >&2; exit 1
  fi
fi
exec /usr/bin/nft "$@"
