#!/bin/bash
R=/srv/qubes-lab/repos
cd $R/qubes-core-agent-linux && git show 573c5c057134b6966c2d507e671d7f55dfbd5e1b:network/qubes-setup-dnat-to-ns | sed -n '1,124p' | grep -n -v '^\s*#' | sed -n '1,120p'
cd $R/qubes-core-qrexec; echo "== daemon changes on release4.3 after 4.3.15"; git diff --stat 205db68 origin/release4.3 -- daemon/ agent/ libqrexec/; git log --oneline 205db68..origin/release4.3
echo "== dbc3ac8 on main, 0a3835f on release4.3: agent hunk"; git show 0a3835f -- agent/qrexec-agent.c | head -40
