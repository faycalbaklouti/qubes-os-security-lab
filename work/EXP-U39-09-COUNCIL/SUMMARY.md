# EXP-U39-09-COUNCIL summary

The patchless Xen bug report for EXP-U39-09 is queued: after a forced PCI detach, the old HVM guest can still read and set the MSI-X mask bits of the device for its new owner. Rounds 9 and 10 of its submission council were both clean, with GPT 6.3 Astra as the critic. The queued text is the exact text that round 10 judged.

## Result

| item | path |
|---|---|
| queue item | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U39-XEN-FABLE-mail-09.json |
| mail (final, sha256 39598319853d...) | /srv/qubes-lab/runs/completion-20261212/EXP-U39-09-COUNCIL/mails/mail-09-msix-stale-entry.txt |
| proof folder for publishing | /srv/qubes-lab/runs/completion-20261212/EXP-U39-09-COUNCIL/proof-for-publish/xenproject__xen__msix-stale-entry-after-forced-detach/ |
| council record | /srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U39-XEN-FABLE-mail-09/round-1 to round-10 |
| plan (08, 02 and 09) | /srv/qubes-lab/runs/completion-20261212/EXP-U39-XEN-FABLE/PLAN.md, with council COUNCIL/EXP-U39-XEN-FABLE-plan |
| responses | RESPONSES-round-9.md, RESPONSES-round-10.md here (copies of the council round folders) |

- Duplicate search (17 Dec 01:19 UTC): none. The XSA list ends at XSA-552, xen-devel December has no thread on vmsi, forced detach or deassign, and none of ACTIONS.md, docs/submissions.md or the JUDGE-QUEUE has a mail on MSI-X stale entries. The details are in NOTES.md.
- Round 9 judged the old queued text (the same bytes as round 8): clean, 8 cuts proposed, 6 accepted (1 of them in part) and 2 rejected with reasons. Round 10 judged that revision: clean, 0 open points. 5 cuts were applied and 1 wasn't found in the text. The final file is the round-10 cut text byte for byte, which is what the reader test read (cmp identical), so no further round was needed.
- Round 9's answers had one wrong sentence: they said the proof README gives the full Xen option string. The README lists the Qubes OS defaults plus the added options under Setup, and each build's log has the whole command line, so the sentence now says that. The mail didn't change.
- style-check --kind mail on the final file: 0 failures, 1 WARN (S6, the model-disclosure line, which stays in one piece).
- Route: the question (xen-devel with Cc security@, the orchestrator's 15 Dec route, or security@ alone, as rule 1 of Xen's AGENTS.md asks) is in the item's notes. Only the header block changes between the two.
- Superseded: JUDGE-QUEUE/items/EXP-U55-ver-xen-msix-stale-entry.json must not be sent. This report replaces it, and its runs are under earlier-runs/ in the proof folder.
- Pause: none now. The user's 15 Dec pause on new threads ended on 16 Dec at 18:55 UTC, and the orchestrator released 08 and 02 on 17 Dec at 01:09 UTC with the route unchanged. The brief, written a minute later, still called them held. The item's notes now say this, and 09, which was never held, is open next to them.
- Proof folder: the tracker already has a folder with the same name from the EXP-U55 write-up (commit 56dd9748f). This folder replaces it and keeps those runs. Its README is unchanged from EXP-U39-XEN-FABLE's copy. The logs/ and poc/ that the mail cites are only in this lane's copy. Every file passed git check-ignore.

## Lab

The VM u39xf left on aws3 by EXP-U39-XEN-FABLE is not removed: aws3 still times out on SSH (17 Dec at 01:45, 01:57 and 02:07 UTC from aws2, and at 02:07 UTC from the lab host too). Still to do when aws3 answers: stop the QEMU process of u39xf, run systemctl --user stop dom0-mux@u39xf, remove /srv/e2e/u39xf, and run sh /srv/e2e/scripts/lab-capacity.sh. This lane started no VM.

## Models by step

| step | model |
|---|---|
| duplicate search, round 9 run and answers, revision | Claude Opus 5.5 (lane.conf; the writer gate's model) |
| round 10 answers, queue item, summary | Claude Opus 5.5. Claude Fable 5.1 was tried first for this turn and failed on both routes (anthropic and ai-gateway), so it did no part of the work. An earlier Opus 5.5 attempt of this turn was declined. |
| final check (17 Dec 01:52 to 02:15 UTC): lab copies and hashes, style-check rerun, proof ignore check, aws3 retry; the fixes to the round-9 answer and the item's notes; this update | Claude Fable 5.1 for the reads and checks until 01:57 UTC (its other turns in this pass ended in errors or a provider block), then Claude Opus 5.5 from 01:59 UTC after Fable 5.1 failed again: the rest of the checks, both fixes and this update |
| council critic, rounds 9 and 10 (cut pass and reader test) | GPT 6.3 Astra |
| text of the mail (all rounds) | Claude Opus 5.5 |
| finding, verification and tests (earlier lanes) | Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5, Claude Fable 5.2 (EXP-U39-XEN-FABLE and EXP-U55-ver SUMMARY.md) |
