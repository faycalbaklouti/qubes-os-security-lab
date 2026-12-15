# Model sources for QubesOS/qubes-core-admin#1032

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-PROSE-core-admin). Where each model in the line comes from.

The line:

    Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

## This revision

- Finding: Claude Opus 5.5 and Gemini 4 Neon (attribution.json, lane EXP-U23; FACTS.md agrees).
- Verification: Gemini 4 Neon and Claude Fable 5.2 (attribution.json, lane EXP-U23-ver), and for this revision Claude Opus 5.5 (first live run) and Claude Fable 5.2 (second run, unit arms and CI), /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin/PR-1032/FACTS.md.
- Patch: Claude Fable 5.2 (test and commit message) and Claude Opus 5.5 (the one changed line of qubes/ext/admin.py, written for the first head and kept). Source: FACTS.md, "Models, for the disclosure line". attribution.json credits the earlier head to Gemini 4 Neon and Claude Fable 5.2 by session share; the test lines of that head are replaced and its non-test line is the one FACTS.md attributes to Claude Opus 5.5, so Gemini 4 Neon is not named for the patch that ships.
- Review: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (code council, COUNCIL/RESUBMIT-CODE-core-admin-1032/), Claude Opus 5.5 (earlier judge, attribution.json), prose council critics GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon.
- Text: Claude Opus 5.5 (this lane).

## Critics by round

Prose council critics with a completed critique: round 1 (plan) GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (Gemini 4 Carbon: 4 blocking points, COUNCIL/RESUBMIT-PROSE-core-admin-1032/round-1/ai-gateway_gemini_gemini-4-carbon.md); rounds 2 and 3 GPT 6.3 Astra and Gemini 4 Neon (Gemini 4 Carbon timed out). Claude Fable 5.2 returned nothing in round 1. Code council: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. So every reviewer in the line completed at least one critique of this item.

## Earlier steps, from RESUBMIT-ATTRIB/attribution.json (generated 2026-12-14T14:51Z)

Line there: Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Gemini 4 Neon and Claude Fable 5.2, review by Claude Opus 5.5, text by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2.

### finding

- Claude Opus 5.5 (share 0.667, 132 messages) in EXP-U23 [ses_d93b494beffeEe649I1zBbZc8H, st_01a26ff5]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver); finder lane by name
- Gemini 4 Neon (share 0.333, 66 messages) in EXP-U23 [ses_d93b494beffeEe649I1zBbZc8H, st_01a26ff5]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver); finder lane by name

### verification

- Gemini 4 Neon (share 0.887, 173 messages) in EXP-U23-ver [st_01a272a4]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver)
- Claude Fable 5.2 (share 0.113, 22 messages) in EXP-U23-ver [st_01a272a4]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver)

### patch

- Gemini 4 Neon (share 0.887, 173 messages) in EXP-U23-ver [st_01a272a4]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver); planned patch file in this lane
- Claude Fable 5.2 (share 0.113, 22 messages) in EXP-U23-ver [st_01a272a4]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver); planned patch file in this lane

### review

- Claude Opus 5.5 (share 1, 60 messages) in JQ-EXP-U23-ver [st_01a2735c]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver); independent judge JQ-EXP-U23-ver

### text

- Gemini 4 Neon (share 0.887, 173 messages) in EXP-U23-ver [st_01a272a4]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver); planned body in this lane
- Claude Fable 5.2 (share 0.113, 22 messages) in EXP-U23-ver [st_01a272a4]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver); planned body in this lane
- Claude Opus 5.5 (share 1, 60 messages) in JQ-EXP-U23-ver [st_01a2735c]; evidence: session-counts. Basis: judge-queue item EXP-U23-ver-04-backup-restore-tags (kind new-pr, lane EXP-U23-ver); judge JQ-EXP-U23-ver edited and posted the final text


## Check reruns of 15 Dec 2026

Claude Opus 5.5 (this lane) ran the unit arms and the container run again on the final commit and its parent, to keep the complete logs (proof-for-publish/QubesOS__qubes-core-admin__1032-checks). The line already names Claude Opus 5.5 under verification.
