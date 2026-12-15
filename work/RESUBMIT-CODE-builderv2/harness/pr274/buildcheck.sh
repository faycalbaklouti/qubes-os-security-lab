#!/bin/sh
# Runs in dom0: why did init-cache fail in the build arm? Builder logs, the disposable's state and logs, qubesd around the failure.
S=work-qubesos
qvm-run -q -p -u user $S 'grep -n -E "init-cache|copy-out|copy-in|Failed|Error|error|Traceback|vchan" ~/build.log | head -40; echo ====; ls -la ~/art/logs/; L=$(ls -t ~/art/logs/*.log | head -1); echo "== $L"; tail -40 "$L"'
echo "==== dom0"
qvm-ls --raw-data --fields name,state,class,memory | grep -E "^disp[0-9]"
xl list
free -m | head -2
for d in $(qvm-ls --raw-data --fields name | grep -E '^disp[0-9]+$'); do echo "== $d console"; tail -c 1500 /var/log/xen/console/guest-$d.log | tr -d '\r' | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' | tail -12; echo "== $d qrexec"; tail -5 /var/log/qubes/qrexec.$d.log 2>/dev/null; done
journalctl -u qubesd --since "2026-12-15 13:58" --until "2026-12-15 14:02" --no-pager | tail -25
journalctl -u qubes-qmemman --since "2026-12-15 13:55" --until "2026-12-15 14:02" --no-pager | tail -10
