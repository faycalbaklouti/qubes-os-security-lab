#!/bin/sh
cd /srv/lanes/DOCS-PROOFS-08-A2
python3 /srv/lanes/council.py --item DOCS-PROOFS-08-A2 --round 1 --kind prose --repo faycalbaklouti/qubes-os-security-lab --author anthropic/claude-opus-5-5 --context /srv/lanes/DOCS-PROOFS-08-A2/notes/COUNCIL-CONTEXT-r1.md --context /srv/lanes/DOCS-PROOFS-08-A2/render-before/QubesOS__qubes-issues__11379/desktop-light.png --context /srv/lanes/DOCS-PROOFS-08-A2/render-after/QubesOS__qubes-issues__11379/desktop-light.png --context /srv/lanes/DOCS-PROOFS-08-A2/render-after/QubesOS__qubes-issues__11387/phone-light.png /srv/lanes/DOCS-PROOFS-08-A2/docs.patch > /srv/lanes/DOCS-PROOFS-08-A2/notes/council-r1.log 2>&1
echo "COUNCIL-R1-EXIT=$?"
