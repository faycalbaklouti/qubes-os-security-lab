#!/bin/bash
R=/srv/qubes-lab/repos; T=/srv/qubes-lab/tracker
cd $R/qubes-core-qrexec
echo "== commits merged by pr/244"; git log --format='%h %s' 4fe2cee^1..4fe2cee^2 | head
echo "== dbc3ac84 subject"; git log -1 --format='%h %s' dbc3ac8421c16e1fdf4f55367e564de96bf5be4a
echo "== main policy.RegisterArgument: service name handling"; git show origin/main:qubes-rpc-dom0/policy.RegisterArgument | grep -n -i -E 'rpcname|service|argv|re\.|match|check|valid|allowed_chars|string\.' | head -40
echo "== 65 usb-before-main.txt"; git -C $T show 7dca3f82:proofs/QubesOS__qubes-app-linux-usb-proxy__65/usb-before-main.txt | head -60
echo "== 48 proof files"; git -C $T ls-tree -r --name-only 1c4ca704 proofs/QubesOS__qubes-video-companion__48/ | head
f=$(git -C $T ls-tree -r --name-only 1c4ca704 proofs/QubesOS__qubes-video-companion__48/ | grep -E 't48.sh$' | head -1); echo "== $f"; [ -n "$f" ] && git -C $T show 1c4ca704:$f | head -40
