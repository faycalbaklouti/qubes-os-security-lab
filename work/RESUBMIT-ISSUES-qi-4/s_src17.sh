#!/bin/bash
R=/srv/qubes-lab/repos
cd $R/qubes-core-qrexec
echo "== is 0a3835f in v4.3.15?"; git merge-base --is-ancestor 0a3835f v4.3.15 && echo "0a3835f in v4.3.15"; git tag --contains 0a3835f | head -3; git rev-parse v4.3.15^{commit} origin/release4.3
echo "== RegisterArgument at v4.3.15 L95-L104 and L137-L147"; git show v4.3.15:qubes-rpc-dom0/policy.RegisterArgument | sed -n '95,104p;137,147p' | cat -A | cut -c1-140 | head -30
echo "== nmhook"; cd $R/qubes-core-agent-linux; git ls-tree -r --name-only 573c5c057134b6966c2d507e671d7f55dfbd5e1b | grep -i -E 'nmhook|dispatcher|dnat' 
git show 573c5c057134b6966c2d507e671d7f55dfbd5e1b:network/qubes-nmhook 2>/dev/null | head -30
