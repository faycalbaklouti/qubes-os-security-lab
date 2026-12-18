Below are a draft and the fact sheet it was written from. Make the draft shorter without changing what it says.

- draft: /srv/lanes/council/DOCS-PROOFS-06-A2/round-2/inputs/council-r2-docs.patch
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-06-A2/round-2/inputs/council-context.md
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-06-A2/round-2/inputs/RESPONSES-round-1.md
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-06-A2/round-2/inputs/before-QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896-light-0.png
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-06-A2/round-2/inputs/after-QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896-light-0.png
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-06-A2/round-2/inputs/after-QubesOS__qubes-desktop-linux-manager__363-light-0.png
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-06-A2/round-2/inputs/after-QubesOS__qubes-gui-agent-linux__x11vnc-localhost-light-0.png

Return a list of edits, one per line:
DELETE "<exact text from the draft>" because <reason>
REPLACE "<exact text>" WITH "<shorter plain text>" because <reason>

Look for sentences that restate the title or the diff, explain how Qubes OS works, give a second example of the same point, tell how the bug was found, put testing details outside the testing fold, reassure the reader about what was kept or left unchanged, hedge without a reason, or carry more than two code names.

Each edit removes or shortens text, and every claim stays as it is. Never cut the security grounds, a behaviour change, the issue line, the proof link or the final disclosure line. If nothing should go, return NO EDITS.
