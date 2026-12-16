# PLAN: Whonix/qubes-whonix#10 issue body rework

## Problem
At boot, `replace-ips` runs as root and opens two IRC client config paths under `/home/user` with plain `open()`. If `user` turned one into a symlink to a root-owned file, root rewrites the Whonix IP in that file; a FIFO at that path makes `qubes-whonix-postinit.service` hang at boot. Our open PR Whonix/qubes-whonix#11 fixes it and carries the explanation and the live before/after runs.

The current body (12 Dec) links a stale patch, quotes container-only test output in two big folds, and ends with the old bare trailer.

## Options
A. Pointer only: two or three sentences on what happens and when, "Fixed by #11", proof link, trailer. No steps, no fold.
   + shortest, follows ben's steer (PR carries the explanation). - a reader can't see how to reproduce without opening the PR; the issue states an observed result with no trace.
B. Short pointer plus steps: the symptom in two sentences, four numbered steps a maintainer can paste (from the proof README), one sentence for what happens, "Fixed by #11", one fold with the decisive lines of the live base run (service stuck in `activating`, the hung process, the rewritten root file), proof link, trailer.
   + standalone enough to confirm the bug; one fold for the live claim as the standard asks. - longer than A.
C. Standalone full report (current shape refreshed).
   - duplicates the PR, keeps container evidence that the live run supersedes. Rejected.

## Maintainers' preference (evidence)
- qubes-whonix has no other GitHub issues (search `repo:Whonix/qubes-whonix is:issue -author:faycalbaklouti` returned 0), so the examples come from Whonix/kloak: #13 (sotormd) uses Description / Observed behavior / Fixes; #4 and #10 are plain paragraphs with a short repro. All are short and concrete.
- Qubes maintainers' steer (ben, 12 Dec): when a PR exists, the issue stays short and points to it.
- So B, kept short, plain paragraphs and a numbered list, no headings.

## Kind and title
- Kind stays `[bug:low]`: SEC-KIND-XFAM kept bug (only the tracked Whonix IP is replaced in a file that already holds it; the FIFO is a boot hang). No security-grounds paragraph (D4.9). One plain sentence saying why no security impact is claimed may help, since the title mentions root and symlinks; let the council judge.
- Title: keep it ("replace-ips follows user-controlled symlinks under /home as root [bug:low]"). It names the program and what goes wrong; the PR title is different. Changing it now buys little.

## What goes where
- Visible: symptom, who hits it (Whonix-Workstation, every boot after an IP change, when a path is a symlink or FIFO), steps, actual result, fix pointer, trade-off not needed (PR has it).
- Fold: decisive lines of the base run from the PR's proof log.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/README.md
- Dropped: container test output, patch file link, md5 sums.

## Decision
Option B as amended in round 1 (council/RESUBMIT-V3-ISSUES-other-6-qubes-whonix-10/round-1/RESPONSES.md): symptom first, two outcomes in separate sentences, four steps, one plain fold of base-run lines, the container truncation as one qualified sentence, "proposed fix: #11", no grounds paragraph, title kept. The preference above is an editorial choice from related Whonix projects and ben's steer, not a qubes-whonix convention.

## Round 3 addendum (pre-judge hold, 16 Dec 08:17 UTC)
Problem: the first sentence of the round-2 body says what the service runs ("At boot, `qubes-whonix-postinit.service` runs `/usr/lib/qubes-whonix/replace-ips` as root ..."), and the symptom only comes in sentences 3 and 4. That misses D6 row 3 and the accepted round-1 point 2 (lead with the observable effect).

Options for the opening paragraph:
- A. Move sentences 3 and 4 to the front and leave the rest as it is. The lead would start with "If `user` makes either path a symlink" before the reader knows which paths, so it reads backwards.
- B. A new first sentence in plain words that names the trigger and both effects: after the qube's IP changes, a symlink or FIFO at one of the two IRC client config paths under `/home/user` makes root rewrite the symlink's target (even a root-owned file) or leaves `qubes-whonix-postinit.service` hanging at boot. Then one sentence for the cause (`replace-ips` runs as root and opens each path with plain `open()`, permalink), then the two outcomes as they were. No security framing: the kind stays bug:low.
- C. Fix it in the title only. Rejected: the judge asks for the body's first sentence.

Choice: B. Only the opening paragraph changes; the steps, fold, container sentence, workaround, fix pointer, proof link and disclosure keep their round-2 text. The Claude writer (prose_writer.py) writes the new opening paragraph from FACTS.md and the round-2 body. Round 3 is the last round the skill allows, so this addendum goes into the round-3 prose council as context instead of a separate plan round, as in mirage-qubes#83.
