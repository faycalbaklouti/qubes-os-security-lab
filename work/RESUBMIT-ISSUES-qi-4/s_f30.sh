#!/bin/bash
R=/srv/qubes-lab/repos
cd $R/qubes-app-linux-usb-proxy; git log -1 --format='fbe494a2: %h author %ad commit %cd %s' --date=iso fbe494a2; git log --format='%h %cd %s' --date=iso fbe494a2..4591e95 | tail -3; git log --ancestry-path --merges --format='%h %cd %s' --date=iso fbe494a2..origin/main | tail -3
cd $R/qubes-core-admin; git fetch -q origin 2>/dev/null
echo "== policy files naming CheckWithTemplate (main)"; git grep -n -E 'admin\.vm\.feature\.CheckWithTemplate|admin\.vm\.feature\.\*|admin\.vm\.feature' origin/main -- '*.policy*' 'qubes-rpc-policy/*' 2>/dev/null | head -20
echo "== in core-qrexec policy files"; cd $R/qubes-core-qrexec; git grep -n -E 'admin\.vm\.feature' origin/main -- '*.policy*' 2>/dev/null | head
