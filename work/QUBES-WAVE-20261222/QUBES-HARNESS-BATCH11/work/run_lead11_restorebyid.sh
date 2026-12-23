#!/bin/bash
set -u
echo "=== [11.0] r44 vs r43 parity ==="
diff -u <lanes>/qubeswave/trees/r43/qubes-core-agent-linux/qubes-rpc/qubes.RestoreById <lanes>/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc/qubes.RestoreById && echo "IDENTICAL"
unshare -Urm <lanes>/QUBES-HARNESS-BATCH11/work/lead11_inner.sh
