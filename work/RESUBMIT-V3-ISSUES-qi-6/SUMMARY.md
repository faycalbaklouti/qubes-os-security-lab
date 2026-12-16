# RESUBMIT-V3-ISSUES-qi-6: summary

All five issues now have a council-clean text in a queue item. #11359 and #11371 were held after round 3. They went clean in round 4, which the orchestrator granted on 16 Dec, and were queued at 06:3x UTC. No issue was skipped for a dispute: no maintainer disputes any of the five findings, and no comment quotes a body sentence.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| QubesOS/qubes-issues#11359 | written; new title `dom0 hides only devices in the last rd.qubes.hide_pci= option [bug:mid]` (the old one opened with `dom0:`) | plan round 1 blocking (answered); round 2 blocking 1 (title reader only); round 3 blocking 1 (a reader note on PR #251 internals); **round 4 clean** (`--kind issue`); 0 FAIL 0 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11359.json |
| QubesOS/qubes-issues#11369 | written; title stays; body rewritten to the re-check (16daf53b) | plan round 1 blocking (answered); round 2 clean; round 3 clean; 0 FAIL 0 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369.json |
| QubesOS/qubes-issues#11371 | written; new title `Disposables get extra tags for the default GUI and audio qube [bug:mid]`; steps re-run on 16 Dec on stock 4.3.53 | plan round 1 blocking (answered); round 2 blocking 2; round 3 blocking 1 (a reader note on the practical effect); **round 4 clean** (`--kind issue`); 0 FAIL 3 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371.json |
| QubesOS/qubes-issues#11373 | written; new title `Unanswered time requests to the clock qube leave processes running in dom0 [bug:mid]` (the old one claimed grant-page exhaustion, which was never run) | plan round 1 blocking (answered); round 2 blocking (title reader only); round 3 clean; 0 FAIL 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373.json |
| QubesOS/qubes-issues#11375 | written; new title `With IPv6 disabled, qubes load the firewall rules meant for IPv6 enabled [bug:mid]` | plan round 1 blocking (answered); round 2 blocking (body gap 3 fixed, title gaps answered); round 3 clean; 0 FAIL 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375.json |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-<number>/round-1..3, each with SUMMARY.md and my RESPONSES.md. The plan, facts, body, title and style-check output for each issue are in /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-6/ISSUE-qubes-issues-<number>/.

## Round 4 (16 Dec, after GRANT-ROUND-4)

Round 4 ran on the exact round-3 body and title of both issues as `--kind issue` (round4-inputs.sha256 in each issue folder). Both came back `RESULT: clean`. Each round-4 folder holds my RESPONSES.md.
- #11359: the body cut was Gemini 4 Neon (the council's fallback after GPT 6.3 Astra returned an empty cut), one clause removed; the title reader was GPT 6.3 Astra. I restored one fact the earlier rounds had lost: Actual behavior now says the observed run used "the package built from `main`". The #251 proof page records the before build as `4.4.1-1.stock.a2ff2c3b2864`, not the 4.3.26 package. As the orchestrator decided, the reader's note on how #251 parses repeated options stays out of the issue.
- #11371: GPT 6.3 Astra made five cuts. I restored "Full log: PROOF_URL" in the fold, the only link to the full log of the 16 Dec run. As decided in round 1, the text makes no claim about a policy effect.

## Earlier hold after round 3 (now resolved)

Both blocks come from the council's reader gate. It counts any answer that contains the words "not stated" as a gap, even when the answer restates the point.
- #11359, round 3 (reader Gemini 4 Neon, the fallback): answer 3 says the PR "reads every occurrence ... both devices showed pciback after rebooting with the fix", and then "How the script parses or splits the values across multiple occurrences is not stated." That detail belongs to PR #251. In round 2, GPT 6.3 Astra restated the same body's lead with no gap.
- #11371, round 3 (reader GPT 6.3 Astra): answer 2 says users with a non-default GUI or audio qube on a disposable template "get disposables with conflicting tags", and then "The practical effect beyond incorrect tags is not stated." Round 1's blocking point 2 asked me to drop the policy consequence, because no run evaluated a policy decision, and a bug item makes no claim it didn't show. Adding it would undo that round-1 decision.
The orchestrator answered both points on 16 Dec (ORCHESTRATOR-DECISIONS.md) and granted round 4, which is reported above.

## Title readers (round 2)

`council.py` also ran its reader on title.txt alone. A qubes-issues title states the symptom and never the fix (D3.3), so that reader always answers question 3 with "not stated". Round 3 ran on body.md alone, as the sibling lanes qi-2 and qi-3 did. The titles are recorded in title.txt and the queue items.

## Proof folders to publish (proof-for-publish/)

| folder | what it holds | used by |
|---|---|---|
| QubesOS__qubes-issues__11371-steps | my run of the #11371 steps on stock R4.3.2 (qubes-core-dom0 4.3.53), 16 Dec 03:30 UTC; README, steps.sh, run.log | held #11371 body (PROOF_URL) |
| QubesOS__qubes-issues__11373-steps | the 15 Dec run of the #11373 steps by RESUBMIT-ISSUES-qi-4, copied unchanged (never published) | #11373 item (PROOF_URL) |
| QubesOS__qubes-issues__11375-steps | the 15 Dec stock run of the #11375 steps by RESUBMIT-ISSUES-qi-4, copied unchanged (never published) | #11375 item (PROOF_URL) |

`git check-ignore` matched none of these files (the only hits on `.log` were the `!proofs/**/*.log` re-include rule). The three READMEs pass `style-check --kind issue` with 0 failures and 0 warnings.

## Style-check WARNs (one sentence each)

- #11371, W11 at lines 23 and 27 (Expected and Actual): the sentences name the exact tags a maintainer compares with the `qvm-tags` output, so the identifiers stay.
- #11371, W12 at line 7 (new in round 4): "the template's and the system's tags" is two parallel possessives, not a chain, and rewording it would change the council-clean text.
- #11373, W11 at line 34: the clean-up step names the commands and the `clockvm` preference a reader must restore after the test, so the identifiers stay.
- #11375, W11 at line 33: the cause sentence names the script and the two strings it compares, which is the cause a maintainer must find.

## Changes to council cut texts (restored facts only)

They are listed in each round's RESPONSES.md. In short:
- #11369: "The measurements are in [this comment]" (the cut left a fragment), and "I don't propose changing the defaults" (the cut turned it into a request).
- #11373: "keeps waiting ... with no timeout" instead of "indefinitely" (only 120 s were observed).
- #11375: "with no `qbs-filter`" in Actual behavior.
- #11371: "although both its GUI and audio qube are `gui-test`" (round 3); "Full log: PROOF_URL" (round 4).
- #11359: "instead of `pciback`" (round 3); "with the package built from `main`" (round 4), plus a trailing space removed.

## New since the issues were filed (kept out of the old bodies' errors)

- #11371: the current body said the disposable gets the default tags "instead of" its template's. My run and the #1014 proof both show "as well as". The body also claimed `admin-local-rwx` reaches the disposable, which no run showed. Both are corrected in the held text.
- #11369: the re-check refutes the HWP `performance` preset and HDC as fixes. It also shows that the FPU signal needs no `CR4.PKE=0`, and that `spec-ctrl=eager-fpu=1` applies only to R4.3, since Xen 4.22 rejects it.
- #11373: the old title and summary stated grant-page exhaustion as fact; it was never run.

## Other notes

- #11369 still has an owed answer to ryrona2 (comment 7728989667). It is queued as EXP-U57-11369-FABLE-A2-reply, and this lane didn't touch it.
- Kind tags: none changed. #11369 keeps `feat` despite maintainers' `security` label; the reason is in its queue item notes.
- No mentions were added: all five issues are already open.
- Lab use: one run on the shared standing lab `dom0` (stock R4.3.2), with three throwaway qubes (`gui-test`, `test-dvm`, `test-disp`). They were never started and were removed in the same script, and the log shows 0 left. No private lab, build or long job was started.

## Model record

| step | model |
|---|---|
| finding, verification, earlier review (per issue) | from RESUBMIT-ATTRIB/attribution.json, as written in each queue item's `models` field. Finding is unknown for all five. Verification: #11359 Claude Fable 5.2; #11371 and #11373 Claude Opus 5.5; #11375 Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon; #11369 unknown for the first version, with the re-check by Claude Opus 5.5, first measurements by Gemini 4 Neon and a source check by Claude Fable 5.2. Earlier review: unknown, except #11369 (Gemini 4 Neon, Claude Opus 5.5) |
| 15 Dec step runs for #11373 and #11375 | Claude Opus 5.5 (RESUBMIT-ISSUES-qi-4, proof READMEs) |
| #11371 step run (16 Dec), fact sheets, plans, responses, restorations, queue items, this summary | Claude Opus 5.5 (lane.conf). After round 3 the session moved to the ai-gateway-anthropic route of the same model, which wrote the round-3 responses, the queue items and this summary. No other family answered for this session |
| issue texts (prose_writer.py, clean context) | Claude Opus 5.5 for all five (writer.log: model=claude-opus-5-5) |
| plan critique (round 1) | GPT 6.3 Astra, the only valid critic in each of the five rounds |
| cut-only edits and readers (rounds 2 and 3) | GPT 6.3 Astra. #11359 round 3 was Gemini 4 Neon (ai-gateway), the council's fallback, which cut and read only and wrote no text that ships |
| round 4 for #11359 and #11371 (16 Dec): responses, restorations, queue items, this update | Claude Opus 5.5 (this session, PI_MODEL=claude-opus-5-5) |
| round-4 cuts and readers | #11371: GPT 6.3 Astra (body and title). #11359: Gemini 4 Neon through ai-gateway (body cut and reader, cut only), GPT 6.3 Astra (title) |
| kind judgement | unchanged tags; no kind-judge record exists for these items |
