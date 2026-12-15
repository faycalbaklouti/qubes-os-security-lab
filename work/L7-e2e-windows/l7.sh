#!/bin/bash
# l7.sh <subcommand> : short entry points for the L7 lane on perf2bm
Q=/root/e2e/L7/qw
B=e2e-l7-winbuild
W=e2e-l7-win
M=e2e-l7-mgmt
case "$1" in
  stopbuild) $Q qvm-shutdown --wait $B ;;
  pushbuild)
    cat /root/e2e/L7/build/export.zip | $Q qvm-run -q --pass-io $M 'mkdir -p wb; cat > wb/l7build.zip; qvm-copy-to-vm e2e-l7-win wb/l7build.zip; rm -f wb/l7build.zip' ;;
  send) # send <dom0 file> : to e2e-l7-win QubesIncoming\e2e-l7-mgmt\<basename>
    n=$(basename "$2"); cat "$2" | $Q qvm-run -q --pass-io $M "mkdir -p snd; cat > snd/$n; qvm-copy-to-vm e2e-l7-win snd/$n >/dev/null 2>&1; rm -f snd/$n" ;;
  *) echo "unknown $1" ;;
esac
