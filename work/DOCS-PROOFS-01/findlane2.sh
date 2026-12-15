#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212 || exit 1
echo "== B2F/proof"; ls B2F/proof | head; echo "== QUBSD-14/proof"; ls QUBSD-14/proof | head
echo "== antievilmaid lanes"; grep -l -s "antievilmaid" */status.json */SUMMARY.md 2>/dev/null | head -12
echo "== x11-probe"; grep -l -s "x11-probe-host-chroot" */SUMMARY.md */NOTES.md */status.json 2>/dev/null | head
echo "== L4-wg2 model notes"; grep -n -i -E "model|opus|fable|gemini" L4-wg2/SUMMARY.md L4-wg2/status.json 2>/dev/null | head -8
echo "== B2F notes head"; head -12 B2F/NOTES.md | cut -c1-300
echo "== QUBSD-14 notes head"; head -8 QUBSD-14/NOTES.md | cut -c1-300
