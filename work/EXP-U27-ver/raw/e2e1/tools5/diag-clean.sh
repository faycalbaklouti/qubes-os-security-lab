#!/bin/bash
# EXP-U27-ver (dom0): stop every test tool of this lane in the three qubes and in dom0 before a diagnostic cycle
for q in e2e-u27v-up e2e-u27v-fw e2e-u27v-c1; do
  timeout 40 qvm-run -p -u root $q "pkill -f 'probe[.]py'; pkill -f 'sniff[.]py'; pkill -f 'nftwatch[.]py'; pkill -x tcpdump; pkill -f 'while true; do echo'; echo tools-stopped-in-$q" < /dev/null
done
pkill -f 'stamp[.]py'; pkill -f 'qdbwatch[.]py'; pkill -f 'fwlistwatch[.]sh'; pkill -f 'tick[.]py'
echo "dom0 leftovers: $(pgrep -fc 'stamp[.]py|qdbwatch[.]py|fwlistwatch[.]sh|tick[.]py|qvm-run -p')"
