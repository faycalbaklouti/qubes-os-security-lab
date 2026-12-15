# Model sources for QubesOS/qubes-core-admin#1000

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-PROSE-core-admin). Where each model in the line comes from.

The line:

    Models used: finding by Gemini 4 Carbon, verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

## This revision

- Patch (code, test, commit message): Claude Fable 5.2. Source: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin/PR-1000/FACTS.md, section "Models, for the disclosure line" ("Patch of this revision (code, test, commit message): Claude Fable 5.2"), and the queue item's "models" key. Nothing of the earlier heads ships, so the earlier patch models (attribution.json: Claude Opus 5.5, Gemini 4 Carbon) are not named for this step.
- Verification of this revision: Claude Opus 5.5 (first live run, its scripts and execution) and Claude Fable 5.2 (second live run, reading every log, unit arms and CI). Source: the same FACTS.md section.
- Review of this revision: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in code council rounds 1 to 4, Gemini 4 Carbon in round 1 (COUNCIL/RESUBMIT-CODE-core-admin-1000/round-*/SUMMARY.md); prose council: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (round 1 valid), COUNCIL/RESUBMIT-PROSE-core-admin-1000/round-*/SUMMARY.md.
- Text: Claude Opus 5.5 (this lane; session model anthropic/claude-opus-5-5, short spans on ai-gateway-anthropic/claude-opus-5-5, the same model).

## Critics by round

Prose council critics with a completed critique: round 1 (plan) GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; round 2 GPT 6.3 Astra and Gemini 4 Neon (Gemini 4 Carbon timed out); round 3 GPT 6.3 Astra and Gemini 4 Neon (Gemini 4 Carbon timed out). Claude Fable 5.2 was the fourth critic of round 1 and returned nothing. Code council: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in rounds 1 to 4, Gemini 4 Carbon in round 1. So every reviewer in the line completed at least one critique of this item.

## Earlier steps, from RESUBMIT-ATTRIB/attribution.json (generated 2026-12-14T14:51Z)

Line there: Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Kimi K3, patch by Gemini 4 Carbon and Claude Opus 5.5, review by Claude Opus 5.5, text by Claude Opus 5.5 and Gemini 4 Carbon.

### finding

- Gemini 4 Carbon (share 1, 43 messages) in Audit h05a core-admin firewall & Admin API [ses_dcd422525ffeB9fVs4V5IS5AwR]; evidence: transcript, 2026-12-01T18:24:49Z, model ids {"gemini/gemini-4-carbon":43}. Basis: copied from QubesOS/qubes-issues#11318: internal ID H05A-01 on a tracker line naming only this item; earliest assistant-written record of that ID

### verification

- Claude Opus 5.5 (share 1, 388 messages) in L4-e2e-net [ses_d96894ec8ffecQ5q7IYptJsW36]; evidence: session-counts. Basis: produced proof folder proofs/QubesOS__qubes-core-admin__1000 (lane folder copy dated 2026-12-12T15:16)
- Kimi K3 (share 1, 34 messages) in Verify h05a firewall & Admin API (Kimi-K3) [ses_dcd1e9a2affeFKgeq2SENXo8zx]; evidence: transcript, 2026-12-01T18:56:31Z, model ids {"nebius/moonshotai/Kimi-K3":34}. Basis: verdict file written by the verifier session

### patch

- Claude Opus 5.5 (share 1, 1 messages) in Split disposable firewall fix [ses_dc8a09f3fffetqY23Tg94AKH3p]; evidence: transcript, 2026-12-02T16:10:46Z, model ids {"anthropic/claude-opus-5-5":1}. Basis: added lines of the original commit (GitHub) matched against assistant-written tool input
- Gemini 4 Carbon (share 1, 2 messages) in Wave 1 Core Python Patches [ses_dc6a39be8ffeLtq2B94TA5ygZx]; evidence: transcript, 2026-12-03T01:36:54Z, model ids {"gemini/gemini-4-carbon":2}. Basis: added lines of the original commit (GitHub) matched against assistant-written tool input

### review

- Claude Opus 5.5 (share 1, 50 messages) in JQ22-L4 [ses_d941fdbb5ffeYV3vVVibhWxnft]; evidence: session-counts. Basis: ACTIONS 2026-12-12T20:17 edit: JQ22-L4 edited the body or title (judge reviewed the drafted change before applying it)
- Claude Opus 5.5 (share 1, 31 messages) in SEC-GROUNDS-20261214 [st_01a272c9]; evidence: session-counts. Basis: ACTIONS 2026-12-14T04:37 edit: SEC-GROUNDS-20261214 edited the body or title (judge reviewed the drafted change before applying it)

### text

- Claude Opus 5.5 (share 1, 50 messages) in JQ22-L4 [ses_d941fdbb5ffeYV3vVVibhWxnft]; evidence: session-counts. Basis: ACTIONS 2026-12-12T20:17 edit: JQ22-L4 edited the body or title
- Claude Opus 5.5 (share 1, 31 messages) in SEC-GROUNDS-20261214 [st_01a272c9]; evidence: session-counts. Basis: ACTIONS 2026-12-14T04:37 edit: SEC-GROUNDS-20261214 edited the body or title
- Gemini 4 Carbon (share 1, 3 messages) in QubesOS security PRs by HW42 and marmarek [ses_dc1ea9f81ffeabO3k1Ql1VfTro]; evidence: transcript, 2026-12-04T16:51:24Z, model ids {"gemini/gemini-4-carbon":3}. Basis: GitHub edit history (original body revision) matched against assistant-written tool input or text


## Check reruns of 15 Dec 2026

Claude Opus 5.5 (this lane) ran the unit arms and the container run again on the final commit and its parent, to keep the complete logs (proof-for-publish/QubesOS__qubes-core-admin__1000-checks). The line already names Claude Opus 5.5 under verification.
