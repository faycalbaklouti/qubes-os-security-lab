#!/bin/sh
T=/srv/qubes-lab/tracker/proofs
for n in 1014 1015 1016 1017; do echo "################ $n README"; cat $T/QubesOS__qubes-core-admin__$n/README.md; echo; ls -la $T/QubesOS__qubes-core-admin__$n/raw $T/QubesOS__qubes-core-admin__$n/traces $T/QubesOS__qubes-core-admin__$n/logs 2>/dev/null | head -40; done
echo "################ agent side GetDate callers"
cd /srv/qubes-lab/repos/qubes-core-agent-linux && git grep -n "GetDate" origin/main -- . | head -20
