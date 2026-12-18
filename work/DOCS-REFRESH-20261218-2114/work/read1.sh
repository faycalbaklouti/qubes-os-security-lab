
R=/srv/qubes-lab/runs/completion-20261212
echo "######## done/CLOSE-PRIVLEAP11-20261218.md"; cat $R/JUDGE-QUEUE/done/CLOSE-PRIVLEAP11-20261218.md
echo; echo "######## items/CLOSE-PRIVLEAP11-20261218.json"; cat $R/JUDGE-QUEUE/items/CLOSE-PRIVLEAP11-20261218.json
echo; echo "######## STATUS files"
for d in FORUM-TB-FREEZE-20261218-ver FINDINGS-FORUM-TB-FREEZE-20261218 FORUM-TB-FREEZE-20261218 CLOSE-PRIVLEAP11-20261218 POSTJUDGE-20261218-2110-1; do echo "== $d"; cat $R/$d/STATUS; echo; done
echo "######## snapshot updates since 15:00"
python3 $R/DOCS-REFRESH-20261218-1513/work/snap.py 2026-12-18T15:00
