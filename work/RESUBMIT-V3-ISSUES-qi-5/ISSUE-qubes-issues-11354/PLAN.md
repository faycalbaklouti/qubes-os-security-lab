# Plan: title, body and proof page of QubesOS/qubes-issues#11354

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Body written by /srv/lanes/prose_writer.py in a clean context from FACTS.md and three human qubes-issues reports filed with the same template (#11298, #11250, #10819). Prose rounds 1 and 2 (GPT 6.3 Astra) came back clean. This plan answers the pre-judge's hold of 16 Dec: no PLAN.md, no council round on the new title, and the proof page has no per-step model list. Two claims are only partly on the linked page: the qube run in a Qubes dom0, and "main is unaffected".

## Problem
The live title is "R4.3: running out of domain IDs hangs the Xen toolstack instead of failing [bug:mid]": a release prefix and an old priority. The skeptical priority judge decided `[bug:low]` on 16 Dec (R/PRIORITY-qubes-issues-11354/VERDICT.md, which also covers fix PR QubesOS/qubes-vmm-xen#226; the orchestrator adopted it). Neither trigger occurs in common setups, and at ID exhaustion Xen already asks for a reboot. The fix PR is open.

## Title options (tag `[bug:low]` in all)
A. "Running out of domain IDs on R4.3 hangs the Xen toolstack instead of failing" (76 characters before the tag).
B. "Running out of domain IDs hangs the Xen toolstack on R4.3" (57 characters).
C. "Failed domain creation leaves the Xen toolstack hung on R4.3" (60 characters). It covers both triggers.

Trade-offs: A is over the 70-character guide. B fits, keeps the wording maintainers have seen and puts the release last. C covers the explicit-ID trigger too, but the Qubes toolstack never sends an explicit ID in normal use, so ID exhaustion is the case a user can meet. A "failed creation" title also reads like the cause.

## Body options
D. Keep the round-2 body. Replace the old proof permalink with PROOF_URL, which points to the revised proof page.
E. As D, and also drop the last prose paragraph of Additional information ("I tested both cases ..."), which narrates (D3.7). But it carries the one regression fact (a qube started in a Qubes OS 4.3.2 dom0 with RPMs from the PR).

Trade-offs: E is closer to D3.7, but it drops the only visible sign that the fix was checked in a real Qubes dom0. D keeps it as one paragraph, which round 2's reader didn't flag.

## Proof page
Revise proofs/QubesOS__qubes-issues__11354/README.md, published from proof-for-publish/QubesOS__qubes-issues__11354/ (the whole folder is copied, so the links to logs and the probe stay valid):
- Add a short "Qubes OS dom0 run" section quoting the result of the #226 record (the explicit-ID case, then qvm-start, qvm-run and a clean qvm-shutdown with the PR's RPMs), linked.
- Add the main check: qubes-vmm-xen main (9b0525df, Xen 4.22.0) patch 1011 changes only domid_alloc() in xen/common/domid.c, and upstream Xen 4.22.0 (d45d5687) xen/common/domctl.c L678-L683 ends a failed domid_alloc() with break. Both are linked.
- Replace the old "Models used:" line with a per-step model list: finding unknown, stated plainly; verification, fix, issue text and cuts by their models.

## Maintainers' preference
- Title: B. ISSUES.md s. 3 (one sentence under 70 characters, the symptom first, no prefix) and D3.3 ("then when": the release goes at the end).
- Body: D. Description skill D3.7 lists the fix link, the limitation and the fold. The one-line regression fact is the limitation a Xen maintainer would ask about.
- Proof: description skill D6 row 9 (every claim appears on the page it links) and the user's 15 Dec rule ("One sentence + proof page").

## This issue
- There are no comments, so no sentence is quoted anywhere.
- PR #226 must carry `[bug:low]` too. That is its own lane's item, and the orchestrator's note says that lane uses the same tag.

## Choice
Title B, body D and the revised proof page, unless the plan round decides otherwise. Next: a prose round on the exact title and body.

After the plan rounds (round 3, GPT 6.3 Astra, choice B symptom-first, E with one scope sentence, and the revised proof page): title "The Xen toolstack hangs when domain IDs run out on R4.3 [bug:low]", and the body follows its blocking points: no unshown "stop" claim, a build step checked by compiling, and a proof page that matches its trace. Candidate: body.r4-candidate.md and title.r4-candidate.txt. Round 3 was the last round allowed, so the item is held for the orchestrator: a prose round 4 needs GRANT-ROUND-4.
