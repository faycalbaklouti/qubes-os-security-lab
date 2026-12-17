
cd /srv/qubes-lab/runs/completion-20261212/CLOSE-11414
ls | head -30
head -c 7000 SUMMARY.md 2>/dev/null
echo; echo "#### recon files"; ls recon 2>/dev/null | head
grep -rn -iE 'marmarek|maintainer|by design|intended|not planned|why|reason' --include='*.md' . 2>/dev/null | head -30
