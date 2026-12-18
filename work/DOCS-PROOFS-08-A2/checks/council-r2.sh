#!/bin/sh
cd /srv/lanes/DOCS-PROOFS-08-A2
python3 /srv/lanes/council.py --item DOCS-PROOFS-08-A2 --round 2 --kind prose --repo faycalbaklouti/qubes-os-security-lab --author anthropic/claude-opus-5-5 --context /srv/lanes/DOCS-PROOFS-08-A2/notes/COUNCIL-CONTEXT-r2.md --context /srv/lanes/DOCS-PROOFS-08-A2/notes/interdiff-r1-r2.diff --context /srv/lanes/council/DOCS-PROOFS-08-A2/round-1/RESPONSES.md --context /srv/lanes/DOCS-PROOFS-08-A2/notes/before-11379-desktop-light.png --context /srv/lanes/DOCS-PROOFS-08-A2/notes/after-11379-desktop-light.png --context /srv/lanes/DOCS-PROOFS-08-A2/notes/after-11387-phone-light.png /srv/lanes/DOCS-PROOFS-08-A2/docs.patch > /srv/lanes/DOCS-PROOFS-08-A2/notes/council-r2.log 2>&1
echo "COUNCIL-R2-EXIT=$?"
