# QubesOS/qubes-core-qrexec#263: decision

Decision: **keep the code, split the commit.** Decided on 16 Dec 2026 by this lane (RESUBMIT-V3-core-qrexec-2), running on Claude Opus 5.5.

## State read

Open, head `ff1fdbdf` on `main` `af105736` (unchanged since 7 Dec), tree `ce404c67`, pushed by the judge on 15 Dec (`JUDGE-QUEUE/done/RESUBMIT-CODE-core-qrexec-263.md`). No review, no comment by a person; only Codecov. Assigned to marmarek. It fixes QubesOS/qubes-issues#10914 (marmarek's report).

## Why keep the code

The change is one line in the owner of the state: the RemoteVM branch of `AllowResolution.execute()` is the only place that builds `TRANSPORT_RPC+<target>+<service>`, and it now reads `target_info['name']`, which the branch already holds. Two tests in `TC_40_evaluate`. The tree passed a removal-only shape round on 14 Dec (lane RESUBMIT-CODE-core-qrexec, round 4, three `ship`) and again here (round 2, GPT 6.3 Astra, `ship`). The code was written by Claude Fable 5.2 in lane RESUBMIT-CODE-core-qrexec (transcript `/srv/lanes/RESUBMIT-CODE-core-qrexec/out.jsonl` on aws2; the only non-Claude span, 10 Gemini 4 Neon turns at 16:09-16:14 UTC on 14 Dec, wrote no code, per that lane's SUMMARY.md).

## What changed

Only the commits, to meet the 15 Dec rule (tests in their own commit): `341a686e` the fix (`qrexec/policy/parser.py`, +1 -1, message unchanged), `0452fee4` the tests (`tests: cover RemoteVM prompt selection and UUID redirects`). Final tree `ce404c673990757b8aa7b1de00735face6451a8a`, the pushed tree. Diff against `main` before and after: `2 files changed, 44 insertions(+), 1 deletion(-)`.

## Checks

`main` 404 passed; fix-only commit 404; both commits 406; black and pylint clean on each; vim tests pass; the two new tests fail on `main` plus the tests commit (which is also the fix reverted from the final tree). The end-to-end record of 14 Dec covers this tree's change (tracker `d0b48fd4`, `proofs/QubesOS__qubes-core-qrexec__263/`). A commit split alone needs no new end-to-end run (brief).

## Text

New body by `prose_writer.py` (Claude Fable 5.1), one cut-only prose round (GPT 6.3 Astra, clean). The kind stays `sec:mid`.
