# RESUBMIT-CODE-core-admin-w2c: summary

All five open pull requests of ours in QubesOS/qubes-core-admin have a decision, a clean shape round on the tree that would
ship, a fact list for the prose step and a queue item. Each queue item replaces the PR's current head with one force-push
and asks the judge to write the body again from FACTS.md. None of them opens anything new. Written by Claude Opus 5.5 on
15 Dec 2026 (the lane's writer while Fable 5.2 and Fable 5.1 are unavailable), from the lane's files and the checks of
this session.

## Result

| PR | keep or rewrite | `git diff --shortstat` against the base d6f47cb4, PR head -> revision | tests (the repository's own, as CI runs them) | proof | queue item |
|---|---|---|---|---|---|
| [#1019](https://github.com/QubesOS/qubes-core-admin/pull/1019) empty payload for `firewall.Set` and `notes.Set` `[bug:mid]` | keep the code: the two production lines stay; the firewall test and the commit message are written again | 2 files, +21 -2 -> 2 files, +21 -2 (tree 47280d1d) | `qubes/tests/api_admin.py` 299 passed, 5 skipped; with the base's `admin.py` the two new cases fail with `ProtocolError: expected payload`; merged into main a9419362: 300 passed, 5 skipped | published 12 Dec live run on Qubes OS 4.3.2 (main built without and with the change; the installed `admin.py` is the file that ships): [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md) | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2c-1019.json` (pr-revision) |
| [#1021](https://github.com/QubesOS/qubes-core-admin/pull/1021) required read-only block device attached writable `[bug:low]` | rewrite: the check moves from `devices/block.xml` (also rendered on detach) to the required-device loop of `xen.xml`, with its own test | 2 files, +11 -1 -> 2 files, +56 (3 template lines and a 53-line test; tree 3fda70f6) | `qubes/tests/vm/qubesvm.py` 103 passed, 7 skipped; `test_617` fails with main's template and with three wrong variants; merged into main: 105 passed, 7 skipped | new: `proof-for-publish/QubesOS__qubes-core-admin__1021` (14 Dec, Qubes OS 4.3.2 lab: stock writable, package with the three lines read-only with EPERM, stock again writable, six normal-use cases) | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2c-1021.json` (pr-revision) |
| [#1022](https://github.com/QubesOS/qubes-core-admin/pull/1022) `features-request` sent on `admin.Events` `[bug:mid]` | keep the code and the test (same tree as the PR head); the commit message is written again (no tool co-author trailer, no claim beyond what was shown) | 2 files, +13 -1 -> 2 files, +13 -1 (tree 6b71803c) | `qubes/tests/api_admin.py` 299 passed, 5 skipped; with the base's `admin.py` `test_278` fails; merged into main: 300 passed, 5 skipped | published 12 Dec live run (stock 4.3.53 against 4.3.53 with this one line): [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b9992e0f1a5119f676c7867eb9b2ed9a76ee214/proofs/QubesOS__qubes-core-admin__features-request-events/README.md) | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2c-1022.json` (pr-revision) |
| [#1023](https://github.com/QubesOS/qubes-core-admin/pull/1023) entry limit for `qubes.FeaturesRequest` `[bug:low]` | rewrite with the same design: the 12 Dec commit was written by Gemini 4 Carbon, so every line was written again by Claude Fable 5.2 | 2 files, +33 -> 2 files, +33 (7 in `misc.py`, 26 in the tests; tree 0fb89e09) | `qubes/tests/api_misc.py` 23 passed; without the check only `test_004` fails, with `<` for `<=` only `test_005`; merged into main: 23 passed | new: `proof-for-publish/QubesOS__qubes-core-admin__1023` (14 Dec lab: stock, unmodified main, a package built from this tree, stock again) | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2c-1023.json` (pr-revision) |
| [#1024](https://github.com/QubesOS/qubes-core-admin/pull/1024) backup to a qube hangs `[bug:mid]` | rewrite: two commits, one per hang (the reported one, `Fixes QubesOS/qubes-issues#9739`, and the full-queue one); tests move into `TC_20_BackupTarget` | 2 files, +201 -4 -> 2 files, +96 -7 (`backup.py` 8 and 5; tree 250e367e) | `qubes/tests/backup.py` 15 passed, 200 runs of the class in a row pass; with the base's `backup.py` `test_031`, `test_032` and `test_040` fail, with the first commit's only `test_040`; merged into main: 15 passed | new: `proof-for-publish/QubesOS__qubes-core-admin__1024` (14 Dec lab: stock, first commit, both commits, stock again; three failure cases to a target qube, two to a local target, four normal-use cases) | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2c-1024.json` (pr-revision) |

Every queue item has `not_before` empty. No PR had a review or an inline comment, and the only comment by a person on any
of them is ben-grande's CI command `PipelineRetryFailed` on #1019 (12 Dec 17:04 UTC), so the brief's 24-hour rule would also
give "now"; the queue README dropped fixed waits on 14 Dec. The live state was read again on 15 Dec at 09:58, 13:00 and 13:27 UTC: every head is
unchanged and nothing new was posted. All five branches merge cleanly into today's upstream main fb2b66d8 (`git merge-tree`,
again at 13:32 UTC). The merged test runs in the table used main a9419362. fb2b66d8 is the next commit and changes one line
of `qubes/tests/integ/misc.py`, none of the files these branches touch.

#1019 and #1022 keep their production code, but each needs a new commit (a revised test, or a message without the
`Co-authored-by` trailer), so both are `pr-revision`, not `pr-keep`. Lint on every branch: black passes, mypy reports no
issues, pylint reports only the five Sphinx import errors that the offline container has on main as well; GitLab CI runs the
full lint job.

## Shape rounds (the last review, on the exact tree that ships)

| PR | round | tree | reviewers with a valid answer | result |
|---|---|---|---|---|
| #1019 | 4 | 47280d1d | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5: ship | clean |
| #1021 | 4 and 5 | 3fda70f6 | round 4: Gemini 4 Neon, Claude Opus 5.5; round 5: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon: ship (Claude Opus 5.5 returned nothing: not done) | clean |
| #1022 | 4 | 6b71803c | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5: ship | clean |
| #1023 | 4 | 0fb89e09 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5: ship | clean |
| #1024 | 5 | 250e367e | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5: ship | clean (round 4 got four empty answers during the provider outage of 14 Dec 22:00-22:20 UTC and counts as not done) |

#1021's shape review ran again today because the only valid answers outside Anthropic in rounds 3 and 4 were Gemini's (GPT
6.3 Astra returned nothing in both). Council record: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-CODE-core-admin-w2c-PR<n>/`
(every round has SUMMARY.md and RESPONSES.md; the shape round has TREE.txt). The code of all five was written by the
Anthropic family, so GPT and Gemini are the other families. The transcripts of the final rounds' critic sessions show each
critic ran only on its named model (checked on 15 Dec at 13:37 UTC). `style_check.py` (520918e5) on every branch and commit message:
0 failures; each warning has its sentence in NOTES.md and in the round answers.

## Who wrote what

- Code. #1021, #1023 and #1024: every line and every commit message by Claude Fable 5.2 (14 Dec). #1019: the two production
  lines and the notes case by Claude Opus 5.5 (12 Dec), kept; the firewall test and the commit message by Claude Fable 5.2.
  #1022: the line and the test by Claude Opus 5.5 (12 Dec), kept; the commit message by Claude Fable 5.2. No code changed today.
- DECISION.md, PLAN.md, FACTS.md, the proof READMEs and the tracker notes: Claude Fable 5.2 (14 Dec).
- Queue-item notes of #1021 and #1024 and the #1021 bundle (14 Dec after 22:07 UTC): Claude Opus 5.5, after a provider error
  moved that session off Fable 5.2.
- Today (15 Dec), Claude Opus 5.5: the re-check of every PR, the lab check, the queue items of #1019, #1022 and #1023, the
  answers to #1024's round 4 and to the round-5 reruns of #1021 and #1024, the #1024 bundle and push.md, three fact updates
  in each of the FACTS.md files of #1021 and #1024, the round-5 tree records, NOTES.md and this file. The ninth session
  (Claude Opus 5.5, from 13:24 UTC) wrote its NOTES.md section, the corrections in this file and STATUS.
- The PR bodies are not written here: the prose step writes them from FACTS.md.

## The Gemini span

One turn of this lane ran on Gemini (ai-gateway/gemini/gemini-4-neon, 14 Dec 16:46:32 UTC, in attempt-1, after an
out-of-credit error). Its one tool call read files, ran `./run-tests qubes/tests/backup.py` into `logs/1024-r3-c1-unit.log`
and ran `style_check.py` on `PR-1024/commit-1.msg`. It wrote no patch, commit, message, decision, plan, answer, bundle or
queue file. Rewritten as Claude: `logs/1024-r3-c1-unit.log` (run again by Claude Fable 5.2 at 20:32 UTC on 14 Dec). Nothing
else was written in the span, so nothing else needed a rewrite. Attempts 2 to 8 and the current session ran only on Claude (Fable 5.2, Fable 5.1 and
Opus 5.5; every assistant message of the nine transcripts was read again at 13:29 UTC). Attempt 7 wrote this file at 11:47
UTC and then stopped on provider errors (11:50 to 12:23 UTC) before it wrote STATUS. Attempt 8, also Claude Opus 5.5,
checked everything again between 12:55 and 13:10 UTC and changed no code, bundle or queue item. It also stopped on provider
errors before it wrote STATUS. The current session (Claude Opus 5.5, from 13:24 UTC) repeated the checks between 13:27 and
13:37 UTC, changed no code, bundle, queue item, DECISION.md or FACTS.md, and wrote STATUS.

## For the judge

- Publish first: `proof-for-publish/QubesOS__qubes-core-admin__1021`, `__1023` and `__1024` in this lane dir. Their patch
  files are byte for byte the branches' commits, and they hold no IP address, instance ID or lab host name (only `host=dom0`
  and the dom0 boot_id in each raw log header). Each README passes `style-check --kind issue` (520918e5, 15 Dec) with 0 failures and one warning, S6 on its
  `Models used:` line, which keeps the list form the rules prescribe. Its model list still names exactly the models that gave a
  valid review in some round.
- Each PR's `push.md` gives the bundle, the tree to check before and after signing, and the force-push with a lease on the
  current head. #1024 has two commits; its push.md signs both without changing either tree.
- Stays in the tracker, not to be sent (non-security notes): `PR-1021/TRACKER-NOTE.md` (four items) and
  `PR-1024/TRACKER-NOTE.md` (three items).
- #1023 came from code analysis, with no user report. It was revised because the user asked on 14 Dec to apply the new rules
  to all existing submissions. Whether it stays open is the maintainers' decision.
- The kind of #1021 stays `bug`: the cross-family check of the sec-kind sweep kept `[bug:low]` on 14 Dec (held item
  SEC-KIND-SWEEP-20261214-QubesOS-qubes-core-admin-1021).

## Lab

The lab runs of 14 Dec used e2e1-lab2-dom0 (five package-swap sessions under `/root/e2e/LOCK`, each with START and END lines
in SWAP.log). The lane's six throwaway qubes and its test pool were removed on 14 Dec at about 22:12 UTC. Checked again on
15 Dec at 10:51, 13:06 and 13:27 UTC (same boot): no qube, pool, policy file or temporary file of this lane, the lock free, the stock
`qubes-core-dom0-4.3.53-1` installed with `rpm -V` as before every swap. Nothing of this lane on aws3 or aws4.
