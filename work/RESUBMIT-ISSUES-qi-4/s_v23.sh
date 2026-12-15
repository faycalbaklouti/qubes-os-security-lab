#!/bin/bash
R=/srv/qubes-lab/repos; T=/srv/qubes-lab/tracker
cd $R/qubes-core-qrexec && git fetch -q origin 2>/dev/null
echo "== qrexec #244 merge"; git log --oneline --grep='pr/244' origin/main | head -3; git log --format='%h %s' -n 40 origin/main | grep -i -E 'chunk|split|4096|MAX_|params|cmdline|piece' | head -8
echo "== 0a3835f"; git show --stat --format='%h %an %ad%n%s%n%b' 0a3835f 2>&1 | head -25
echo "== is 0a3835f in v4.3.15"; git merge-base --is-ancestor 0a3835f v4.3.15 && echo yes-in-v4.3.15
echo "== 662cbf08"; git show --stat --format='%h %an %ad%n%s%n%b' 662cbf08 2>&1 | head -20; git merge-base --is-ancestor 662cbf08 v4.3.15 && echo "662cbf08 in v4.3.15" || echo "662cbf08 not in v4.3.15"
echo "== RegisterArgument L137-147 at 205db68"; git show 205db68abd6d89dff1bc03bce8ce0c88749b7248:qubes-rpc-dom0/policy.RegisterArgument | sed -n 125,150p
cd $R/qubes-core-admin
echo "== GetDate 16d5a733 vs main"; git diff --stat 16d5a7333423497c0dcfd4ced50a69e958b0743b origin/main -- qubes-rpc/qubes.GetDate; git show 16d5a7333423497c0dcfd4ced50a69e958b0743b:qubes-rpc/qubes.GetDate | sed -n 38,50p
echo "== 711 proof README at 45bb8ffe"; git -C $T show 45bb8ffe:proofs/QubesOS__qubes-core-agent-linux__711/README.md | head -60
echo "== 65 proof at 7dca3f82: files"; git -C $T ls-tree -r --name-only 7dca3f82 proofs/QubesOS__qubes-app-linux-usb-proxy__65/ | head -20
