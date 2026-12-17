# FINDINGS-EXP-U50-FACTS: plan for the EXP-U50 tracker pages

Problem: the audit of the qrexec prompt, i3 and AwesomeWM in dom0 and a VNC GUI domain (EXP-U50, 14 Dec) has one security finding and one Xfce bug, but the public tracker has no page for either. Readers need to know what breaks, whether they are affected, what to do, and how it was shown, from pages that use only facts that are already verified (FACTS.md).

## Options

A. An advisory for finding 1 plus an audit notes page, the pair FINDINGS-EXP-U65 published for the KDE case (advisory 90 and docs/audits/exp-u65-2026-12-15.md). The advisory links the #6768 proof, staged for publication; the notes page carries finding 2, the clean checks, what wasn't covered and the versions. Trade-off: two pages, and some records behind the notes page aren't published yet.
B. One audit notes page only, describing finding 1 there. Trade-off: the default desktop's security finding would have no advisory while the opt-in KDE case has one, and WORKAROUNDS and the front page index advisories, not audit pages.
C. Extend advisory 90 to cover Xfce, i3, AwesomeWM and the GUI domain. Trade-off: rewrites a reviewed page of another lane whose title and focus rules are KDE-specific, and mixes two sets of evidence.

Preference: the tracker's own convention is A (EXP-U65, EXP-U58 and the other FINDINGS pages: an advisory only for a security finding, an audit notes page always, new files only). Advisory 90 already says "Xfce, the default desktop, which a separate audit covers", so a separate advisory is the page it points to. Choice: A.

## Decisions

1. Advisory path: advisories/02-outside-threat-model-worth-fixing/91-MEDIUM-qube-popup-hides-focused-qrexec-prompt.md. 91 is the next free number (90 is the last; 77, the number the stranded lane planned, is taken). Folder 02 and MEDIUM (sec:mid) as in advisory 90: the QSB bar needs a demonstrated real-world impact in common installations, and the default-install paths (the sys-usb mouse rule, the Whonix rules) have no published end-to-end record; the user must press Enter at the right moment.
2. Notes path: docs/audits/exp-u50-2026-12-14.md (the audit started on 14 Dec, like exp-u51 to exp-u53).
3. Proof: the advisory links proofs/QubesOS__qubes-issues__6768-prompt-under-qube-popup/, which isn't in the tracker yet. This lane ships a byte-identical copy of the complete staging folder (EXP-U50-01-FABLE-R6/proof-for-publish/, checked against its proof-manifest.sha256) in proof-for-publish/, so docs_publish.py publishes it before the pages if the #6768 comment lane hasn't. The README isn't edited here: its hash is the one that lane's council reviews.
4. Unpublished records: the finder's three proof folders and the second check's logs need scrubbing that requires opening raw records, which this lane must not do. The notes page states those results with their test level and says once, in plain words, that their records aren't published yet. Counts that the sources don't agree on (runs per desktop) are left out; the published proof's counts are given.
5. Security grounds open the advisory, in the form of advisory 90: attacker, what it controls, boundary, precondition and how common, what was shown.
6. "Am I affected?": the grep for `default_target=` rules from the proof plus the popup feature checks from advisory 90; the device-attachment prompt is named as code reading only, because the grep doesn't show it.
7. Code pointers: permalinks at the upstream main commits read on 17 Dec (qubes-core-qrexec af105736, qubes-gui-daemon 4d8c2519, qubes-mgmt-salt-dom0-virtual-machines e0836d54, qubes-desktop-linux-manager 5c645d07, qubes-core-admin fb2b66d8, qubes-core-admin-addon-whonix cc2b3689).
8. Fix state: no fix; the design question is the open qubes-issues#6768; nothing of ours is posted there yet, and the page doesn't mention a comment in preparation. The open qubes-gui-daemon#193 and #201 don't fix it (one line on the notes page, so readers of advisory 08 don't assume they do).
9. No lab host names, boot IDs, lane or audit IDs; test qubes by role, except the names the published proof prints.
10. Each page ends with a `Models used:` line from the lane records (finding and tests by Claude Opus 5.5; verification by Gemini 4 Neon and Gemini 4 Carbon; the proof's second run by Claude Opus 5.5 and GPT 6.3 Astra; text by Claude Opus 5.5; text review by the council critics) and `Written with AI assistance.`
11. Checks: style-check --kind issue on both pages, render_md.py --check, a link check against the tracker head plus the new files and the proof folder, git apply --check on the tracker checkout, and the Gemini authorship check of docs_publish.py.

## Decision after round 1 (GPT 6.3 Astra, 3 blocking points, all accepted; see council round-1/RESPONSES.md)

Choice A. Changes: the advisory claims only what the published proof and the source show; the audit's other runs and the second check go on the notes page under one statement that their records aren't published yet, without numbers. The proof copy is the reviewed, queued one, byte-identical and manifest-checked. The lock-screen finding states its effect and why it is `bug:low` without saying it has no security effect. "Interface qube" replaces "GUI domain". Section order as in advisory 90.
