#!/bin/bash
# dom0: remove this lane's throwaway qubes and files.
set -u
for q in gnttab-test-client gnttab-test-victim gnttab-test-peer gnttab-test-net; do
    qvm-check -q "$q" 2>/dev/null || continue
    qvm-kill "$q" 2>/dev/null
    qvm-remove -f "$q"
done
qvm-ls --raw-data --fields NAME | grep -c gnttab-test
