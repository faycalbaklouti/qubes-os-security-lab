R=/srv/qubes-lab/runs/completion-20261212
echo "#### verdicts on earlier ids"
grep -HnE 'VERDICT (X43-0098-01|X44-0280-01|X44-0299-02|X44-0296-03|X44-0193-07|X44-0131-02)' $R/XV-*/VERIFY.md $R/XV-*/VARIANTS.md 2>/dev/null | cut -c1-300
echo "#### XF43-0090 headings"; grep -nE '^#|^## LEAD' $R/XF43-0090/FINDINGS.md | head -20
echo "#### XF44-0023 headings"; grep -nE '^#|^## LEAD' $R/XF44-0023/FINDINGS.md | head -20
echo "#### XF44-0197 matches"; grep -nE 'unit_deassign|null_schedule|null_unit_insert|null_dump' $R/XF44-0197/FINDINGS.md | cut -c1-300 | head
echo "#### dump_domains elsewhere"; for f in $R/XF43-0058/FINDINGS.md $R/XV-001B/VARIANTS.md $R/XV-001B/VERIFY.md $R/XF44-0002/FINDINGS.md $R/XF44-0003/FINDINGS.md $R/XF44-0187/FINDINGS.md $R/XF44-0013/FINDINGS.md $R/XF44-0017/FINDINGS.md $R/XF44-0028/FINDINGS.md; do m=$(grep -nE 'dump_domains' $f | cut -c1-300 | head -4); [ -n "$m" ] && { echo "== $f"; echo "$m"; }; done
echo "#### submissions hypfs"; grep -nEi 'hypfs' /srv/qubes-lab/tracker/docs/submissions.md | head
echo "#### X44-0280 / X44-0299 / X43-0098 status lines"; for l in XF44-0280 XF44-0299 XF43-0098 XF44-0023 XF43-0090; do echo "$l: $(cat $R/$l/STATUS 2>/dev/null)"; done

