# RESUBMIT-CODE-desktop-linux-manager: summary

Lane on aws2, 15 Dec 2026, 11:54-16:40 UTC. Writer: Claude Opus 5.5 for all code and text (Fable 5.2 was unavailable at start, see family.note; the 15 Dec rule makes Opus 5.5 the writer then). Transcript: 665 assistant messages, all `claude-opus-5-5` (276 direct, 389 through the ai-gateway route), none from a Gemini fallback.

| PR | keep or rewrite | diff against `main`, before -> after | tests | proof | queue item |
|---|---|---|---|---|---|
| [#363](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363) | rewrite (shrink): one line in the clause that already skips unparsable progress lines, instead of `math.isfinite()` plus a 0-100 clamp; one test instead of eight cases; no trailer; new title `updater: ignore infinite progress values [bug:low]` | 2 files +38/-1 (5/1 production) -> 2 files +36/-1 (1/1 production) | CI 447 passed, 1 skipped (446 on `main`), pylint 10.00, mypy, black, screenshots job; three arms fail/pass/fail; container check of `main`'s stuck page | live, bare-metal Qubes OS 4.3.2, official 4.3.26 / change / official again: `proof-for-publish/QubesOS__qubes-desktop-linux-manager__363-r2/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-desktop-linux-manager-363.json` (pr-revision, head 50c989e9, tree f9766858) |
| [#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366) | keep the production code (byte for byte, retyped), rewrite the test (module fixtures, no mock helper) and the message; no trailer; title unchanged | 2 files +56/-4 (9/4 production) -> 2 files +34/-7 (9/4 production) | CI 447 passed, 1 skipped, pylint 10.00, mypy, black, screenshots job; three arms fail/pass/fail | live, nested Qubes OS 4.3.2, official 4.3.26 / change / official again: `proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r2/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-desktop-linux-manager-366.json` (pr-revision, head 2067215f, tree f3968f9a) |

No reply goes with either revision: nobody asked for a code change (#363: low-priority placement only; #366: marmarta asked for real-system tests and screenshots, which the 12 Dec comment and this proof answer). Duplicate check: no other open PR on either bug; QubesOS/qubes-core-admin-linux#250 (ours, open) is the producer-side companion of #363, not a duplicate.

## What the live runs showed

- #363: with the official package the update GUI logged `OverflowError: cannot convert float infinity to integer` in its stderr reader and the row of the template that reported `inf` stayed at 10% with no result icon; with the change both rows got their result icon; normal-only runs were the same with all packages. On `main` the page stays at "Update in progress..." with Next disabled (container test).
- #366: with the official package a real usb.ids name, "Mouse: CHERRY Wireless Mouse & Keyboard", left the row and the submenu header empty, and a markup name showed large red text in the row, the header and the microphone's "Detach from ... with" row; with the change both names show as text and the NEW marker still renders.

## Council (RCODE-dlm-363, RCODE-dlm-366)

| item | rounds | last round |
|---|---|---|
| RCODE-dlm-363 | 1 plan (GPT 6.3 Astra, Gemini 4 Neon: blocking, answered), 2 patch (both: blocking on the missing live run, answered with it), 3 patch (GPT: ready; Gemini timed out) | 4 shape on tree f97668588633a3800c426f279ca6a8b58eba5f47: clean, GPT 6.3 Astra ship, Gemini 4 Neon ship |
| RCODE-dlm-366 | 1-2 plan (GPT only: blocking, answered), 3-4 patch (GPT: ready; Gemini timed out), 5 shape (GPT ship; Gemini timed out) | 6 shape on tree f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4: clean, GPT 6.3 Astra ship, Gemini 4 Neon ship |

Gemini 4 Carbon timed out at 900 s in every round of both items; Gemini 4 Neon timed out in seven of the ten rounds. Every point of every valid critique is answered in that round's RESPONSES.md (lab host `COUNCIL/RCODE-dlm-36?/round-N/`). The council folders RESUBMIT-DLM-363 and RESUBMIT-DLM-366 and the `void-fork2-*` folders on aws2 belong to the reflection forks and are void.

## Models (for the `Models used:` line)

- #363: finding unknown (attribution record), verification Claude Opus 5.5 (12 Dec and this lane), patch Claude Opus 5.5 (first version and this revision), review GPT 6.3 Astra and Gemini 4 Neon (council, last round shape round 4), text by the prose step.
- #366: finding unknown (attribution record), verification Claude Opus 5.5, patch: production lines unchanged from the first version, whose author model is not on record (its body was by Gemini 4 Neon), retyped and kept by Claude Opus 5.5, test and message by Claude Opus 5.5; review GPT 6.3 Astra and Gemini 4 Neon (council, last round shape round 6), text by the prose step.

## Incidents

- Two unsupervised memory-reflection forks of this lane's session (`omo -p --fork`, 13:34-13:45 and 15:15-15:19 UTC) drifted into the lane's work: drafts, a commit, a CI image and council rounds under this lane's IDs. Nothing of theirs is used; their files are archived in aws2 `tmp/fork-artifacts/`, their council folders carry VOID.md, and from 15:20 a watch in this session stopped further forks. Every lane on aws2 has such reflection runs, so this can recur elsewhere (NOTES.md).
- Live runs that didn't count, each cleaned up and logged in the host's SWAP.log: #366 run 1 (lab3's screen was locked) and run 3's parent-id probe (a script bug); #363 attempts 1 (hook path) and 2 (the GUI can't find dom0 on a host whose dom0 isn't named `dom0`; attempt 3 used a private UTS namespace).

## Follow-ups, not submitted (tracker notes only)

- qubes-core-admin `qubes/ext/block.py`: a block device's parent id from the qube's QubesDB is looked up as a QubesDB path; an id with characters that QubesDB paths don't allow (such as `<`) raises an unhandled `qubesdb.Error`, and listing that qube's block devices fails (`admin.vm.device.block.Available`, journal on lab3). Only the qube's own devices are affected; no security impact.
- qubes-app-linux-usb-proxy `qubesusbproxy/core3ext.py`: `self._name` is assigned twice, the second time with the serial, so the device's own name is lost. Not checked further.
- desktop-linux-manager updater: a progress value outside 0-100 prints GLib warnings when the row is drawn; one too large for the 32-bit column raises OverflowError inside a GLib idle callback; neither stops the reader. QubesOS/qubes-core-admin-linux#250 proposes filtering at the source.
- Lab notes for the orchestrator: lab3 (e2e1) runs `qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864` with no SWAP.log entry, so updater tests there don't use the shipped producer; perf3bm's dom0 host name breaks `qubes-update-gui` (qubesadmin falls back to the host name); another session's key input opened an xfce logout dialog on perf3bm's shared screen during this lane's run (it closed again).

## Files

On the lab host, `RESUBMIT-CODE-desktop-linux-manager/`: `PR-363/` and `PR-366/` (DECISION.md, PLAN.md, FACTS.md, push.md, the bundle, commit-message.txt, the patch, TREE.txt, EVIDENCE.md, style-check outputs; `PR-366/live-internal/` holds the submenu screenshots, which show other sessions' qubes), `proof-for-publish/`, NOTES.md, this file, STATUS. Council records in `COUNCIL/RCODE-dlm-363/` and `COUNCIL/RCODE-dlm-366/`.
