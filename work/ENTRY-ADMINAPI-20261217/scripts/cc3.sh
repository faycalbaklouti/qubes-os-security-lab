
cd /srv/qubes-lab/runs/completion-20261212
echo "######## EXP-U2 covered-clean rest"; python3 -c "
t=open('EXP-U2/covered-clean.md').read(); i=t.find('4. **Volume Import'); print(t[i:i+7000])"
echo "######## FW44 SUMMARY"; head -c 3500 FW44/SUMMARY.md
echo "######## I-qusal148 SUMMARY grep"; grep -n -iE 'wants_arg|dest_adminvm|api/admin' I-qusal148/SUMMARY.md | head -10
