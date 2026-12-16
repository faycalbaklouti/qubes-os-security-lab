
cd /srv/qubes-lab/tracker
P=proofs/QubesOS__qubes-issues__11352__start-up-and-shutdown/README.md
git log -3 --format='%H %cI %s' -- $P
git cat-file -e 43e924645ef1119e4a3bb3b0aa8558bf539245a3:$P && echo "README present at 43e92464"
git branch -r --contains 43e924645ef1119e4a3bb3b0aa8558bf539245a3 2>/dev/null | head -3
git diff --stat 43e924645ef1119e4a3bb3b0aa8558bf539245a3 HEAD -- $P
git show 43e924645ef1119e4a3bb3b0aa8558bf539245a3:$P | grep -n -e '^| 1[1-4]\.' -e '^| 8\.' -e '^| 9\.' -e '^### '
P2=proofs/QubesOS__qubes-core-admin__stale-firewall-rules/README.md
git cat-file -e 0a6f3771ae9c2db42aa18239c4da698ec317a71c:$P2 && echo "stale-rules README present at 0a6f3771"
