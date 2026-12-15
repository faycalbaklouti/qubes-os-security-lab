#!/bin/sh
cd /srv/lanes/FINDINGS-EXP-U43
C=/srv/lanes/council/FINDINGS-EXP-U43
cp docs.patch notes/docs-round-6.patch
sha256sum docs.patch > notes/docs-round-6.sha256
python3 /srv/lanes/council.py --item FINDINGS-EXP-U43 --round 6 --kind prose --repo faycalbaklouti/qubes-os-security-lab --author anthropic/claude-opus-5-5 --question "$(cat notes/council-round-6-question.txt)" --context prompt.md --context PLAN.md --context "$C/round-5/RESPONSES.md" --context "$C/round-5/openai_gpt-6.3-astra.md" --context "$C/round-5/ai-gateway_gemini_gemini-4-neon.md" --context src/EXP-U43-XFAM/VERDICTS.md --context src/EXP-U43-ver/SUMMARY.md --context SUMMARY.md docs.patch > notes/council-round-6.out 2>&1
echo "COUNCIL6_EXIT=$?" >> notes/council-round-6.out
