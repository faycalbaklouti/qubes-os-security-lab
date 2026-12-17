# EXP-U70-VER-README: proof README for the EXP-U70 verifier folder

Result: done. The held item `JUDGE-QUEUE/items/EXP-U70-ver-privcmd-pv-ioreq-alias.json` now has `"proof_author_lane": "EXP-U70-VER-README"` and was touched (2026-12-17 15:18:58 UTC), so the pipeline can requeue it. Its hold reason was the missing README.

## What I wrote

- `/srv/qubes-lab/runs/completion-20261212/EXP-U70-ver/proof-for-publish/QubesOS__linux-next__privcmd-pv-ioreq-alias-ver/README.md` (sha256 `187c2a22fadbc8ca053da50ff2ef4ffe16c686574f9f9b5d61c47c0b37cc8bc7`, copy in this lane dir).
- Sources: only the files in that folder, the verifier's SUMMARY.md, verdicts.json, facts note, queue item and vm/ scripts, the finder's proof README and commit diff, and both lanes' session transcripts. All 14 files in the folder match its SHA256SUMS. SHA256SUMS doesn't list README.md; I left it as the verifier wrote it.
- Contents: what ran (kernel `3d13cb0c61f3`, Xen 4.19.6-9.fc41, nested KVM VM with KSM off, debug options), the three alias arms with verbatim decisive lines, the must-keep-working result for the fixed arm, the interval-tree result, side results (virtio bits, vdpa shift warning, gntdev sizes, grant-table check), not-covered list, file table, per-step model line.
- Style check `--kind issue`: 0 FAIL, 1 WARN (`models-line: the per-step model list belongs on the proof page, not in the body`). This file is the proof page, so the warning doesn't apply. Output: `README.md.style-check.txt` here.
- Tracker ignore check: no file in the folder is ignored (the only matches are the `!proofs/**/*.log` re-include rule).
- Council not run for this page: it is a tracker proof page, not a submission to another project. The issue text itself still has to go through the council.

## Things the judge should know (found while checking the records against the logs)

1. Kicks differ from the finder's runs. The finder's README says every arm received 3 of 3 kicks. In the verifier's stock and reverted arms, `KICKS_RECEIVED 0 of 3` (arm 1 guest console empty, arm 3 guest up with no notify write, second targeted run shows a guest stack trace). Only the fixed arm and the first targeted stock run got 3 of 3. The verifier's SUMMARY doesn't mention this; the README states it and says the cause wasn't found. The alias results don't depend on it.
2. The verifier's SUMMARY says the guest's `0xdeadc0de` payload was observed in dom0's aliased page ("controlled payload on stock"). The logs show only that the test program served that write while the alias was in place; the logged words cover only the first request slot. The README says this isn't shown.
3. `harness/ver_immap.c` in the folder is the version of `targeted-stock-run2.log` only. The three arms and run 1 printed different mapping sets, so they used earlier versions that are not in the folder. Only run 2 shows `order_violations=1`; the arms show `order_violations=0 subtree_last_violations=1`. The README says so.
4. The lab build and boot scripts (`EXP-U70-ver/vm/*.sh`) are not in the proof folder. I didn't add them, to keep the verifier's folder and its SHA256SUMS as they were.
5. Model counts: the session files show EXP-U70 with 159 assistant messages, all `anthropic/claude-opus-5-5`, and EXP-U70-ver with 55 `ai-gateway/gemini/gemini-4-neon` and 11 `ai-gateway/gemini/gemini-4-carbon`, no Anthropic. The verifier's own figures (477; 110+ and 33) are higher, probably counted differently. The families match, so the cross-family check stands. The README names models without counts.
6. Still open on the item, outside this brief: its notes also ask for a Claude rewrite of `EXP-U70/finding-01/bug-report.md` to add the interval-tree problem, the routing decision on unreleased `qubes-dev` code, and the council. Its `proof` field still says "pending publication: merge ..."; the two proof folders are separate, and this README names the first one without a link because that folder isn't in the tracker yet.

## Duplicate check

No new public text was prepared here. `docs/submissions.md` in the tracker (HEAD `d066e26d5`) has no entry for privcmd PV ioreq aliasing. The item targets a new issue, so there is no existing thread to re-read.

## Models used (this lane, from its own transcript)

| Step | Model |
|---|---|
| Reading records and logs, checks, README text, item update, this summary | `anthropic/claude-opus-5-5` (all assistant messages; no refusal fallback answered) |

From the records: finding, first harness, prototype fix and first proof folder by `anthropic/claude-opus-5-5` (EXP-U70); verification, harness in the -ver folder and lab runs by `ai-gateway/gemini/gemini-4-neon` with `ai-gateway/gemini/gemini-4-carbon` as fallback (EXP-U70-ver).

## Hosts

- aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): reading and writing in this lane's scratch.
- aws (`ip-10-77-1-179`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): README copied into the proof folder, item edited (backup `item-before.json` in this lane dir).
- No labs or VMs were started.
