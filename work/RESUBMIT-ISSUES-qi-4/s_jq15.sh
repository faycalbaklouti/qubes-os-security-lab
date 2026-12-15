
cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE || exit 1
for d in items claimed done held; do echo "== $d"; grep -l -E '1137[3-9]|11380|qi-4' $d/* 2>/dev/null | head -40; done
echo; echo "== SEC-KIND-XFAM final"; ls ../SEC-KIND-XFAM/final/ 2>&1 | head -30; grep -l -E '1137[3-9]|11380' ../SEC-KIND-XFAM/final/* 2>/dev/null
echo; echo "== submissions.md lines"; grep -n -E '1137[3-9]|11380' /srv/qubes-lab/tracker/docs/submissions.md | head -30
