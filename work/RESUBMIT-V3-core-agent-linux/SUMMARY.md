# RESUBMIT-V3-core-agent-linux: summary (16 Dec 2026)

Brief: bring our open PRs QubesOS/qubes-core-agent-linux#712, #704, #715 and #703 up to the standards of 15 Dec, as their
code author. Everything in this lane was done by Claude Opus 5.5 (the writer gate chose it; Fable was unavailable at lane
start). Nothing was pushed, posted or mailed. Upstream main is still `573c5c05` (fetched 00:41 UTC); the GitHub snapshot of
23:51 UTC on 15 Dec shows no comment or review by a person on #712, #704 or #715 since they were opened.

| PR | Keep or rewrite | Commits | Diff against main, before and after | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| [#712](https://github.com/QubesOS/qubes-core-agent-linux/pull/712) `[sec:high]` | rewrite: the w2b rework reused as is; one sentence of its commit message narrowed after the shape review | 1: `b073a3fa` (tree `a65edfa3`) | 4 files +740 -1 -> 1 file +27 | `./run-tests` 35 OK and CI's shellcheck line on main and on the tree; container cases on the R4.3 and R4.2 keyrings and live arms on Qubes OS 4.3.2 from lane w2b, same tree | `proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-712.json`, pr-revision, new title = commit subject |
| [#704](https://github.com/QubesOS/qubes-core-agent-linux/pull/704) `[sec:mid]` | rewrite; after the pre-judges' authorship hold, every firewall.py line written again in this lane (16 Dec 06:21Z), tests and layout kept | 3: `34ca3d37` track the ICMP type, `2e5c5bd1` fix, `e45d1016` tests (tree `3e2c1a38`) | 2 files +309 -62 -> 2 files +125 -31 (earlier revision `d043d638`: +120 -26) | per commit 35, 35, 38 OK; the three new tests fail by assertion on main and with the fix reverted; live on bare-metal Qubes OS 4.3.2 for this tree, six arms (Fedora 44 RPMs and Debian 13 file, stock, patched, reverted), same outcome as before | `proof-for-publish/QubesOS__qubes-core-agent-linux__704-conntrack/` (updated, to publish again) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-704.json`, pr-revision, updated in place 06:50Z |
| [#715](https://github.com/QubesOS/qubes-core-agent-linux/pull/715) `[sec:mid]` | keep: same tree; the commit only loses its tool trailer | 1: `032b7322` (tree `ed0ed97a`) | 1 file +8 -> the same | `./run-tests` 35 OK and CI's shellcheck line on main and on the commit; the live proof of 12 Dec is for this tree | `proof-for-publish/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/` (README update, to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-715.json`, pr-revision |
| [#703](https://github.com/QubesOS/qubes-core-agent-linux/pull/703) `[feat:mid]` | rewrite (small): tests split into their own commit; after the hold and the orchestrator's round-4 grant, two redundant runtime lines removed and one test rewritten to assert on public behaviour | 2: `e1822e24` programs (tree `82ea2f5b`), `b2c60a4f` tests (tree `87e1e5f6`) | 17 files +2924 -6 -> 17 files +2905 -6 (5 files +30 -49 against the posted head) | commit 1: 35 OK, the crate builds; commit 2: 25 Rust unit, 4 doc and 61 Python tests OK; shellcheck clean; the rewritten test fails without the pace reset; live on bare-metal Qubes OS 4.3.2, 16 Dec, on the new tree: refused without a rule, 200/200 DNS, other port refused, WireGuard 5/5, qvm-connect-tcp ok | `proof-for-publish/QubesOS__qubes-core-agent-linux__703/` (updated, to publish; 12 Dec logs under `logs/2026-12-12/`) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-703.json`, pr-revision, title unchanged |

## Councils

| Item | Round | Kind | Tree | Result |
|---|---|---|---|---|
| RV3CAL-712 | 1 | shape | `a65edfa3` | clean, ship (after RCALW2B-712 rounds 1-6 of lane w2b, shape round 6 on the same tree: clean) |
| RV3CAL-715 | 1 | shape | `ed0ed97a` | clean, ship (RCALW2B-715 round 1 on the same tree: clean) |
| RV3CAL-704-OWN | 1 | shape | `3e2c1a38` | clean, ship (the rewritten code; critic GPT 6.3 Astra) |
| RV3CAL-704 | 1 / 2 / 3 | plan / patch / shape | - / `38dd6f69` / `d043d638` | blocking (2, fixed) / blocking (2, fixed) / clean, ship (earlier tree, held) |
| RV3CAL-703 | 1 / 2 / 3 / 4 | shape / patch / shape / shape (granted) | `e3fc0db6` / `21593b1e` / `740a0bed` / `87e1e5f6` | shrink (2, fixed) / blocking (3: 2 to the tracker, 1 is the maintainers' design question) / shrink (3: applied in round 4 as the orchestrator decided) / clean, ship (1 non-blocking doc point to TRACKER-NOTES item 6) |
| RV3CAL-703-PROSE | 1 | prose (cut and reader, title included) | - | clean (12 cuts, 0 in the title); body.md is the cut text |
| RV3CAL-712-PROSE | 1 / 2 / 3 | prose (cut and reader) | - | clean (11 cuts) / clean (10) / clean (6); body.md is the round-3 cut text |
| RV3CAL-715-PROSE | 1 / 2 | prose (cut and reader) | - | clean (15 cuts) / clean (8); body.md is the round-2 cut text with two restorations |
| RV3CAL-704-PROSE | 1 / 2 | prose (cut and reader) | - | clean (11 cuts) / clean (6); body.md is the round-2 cut text |

Critic in every round: GPT 6.3 Astra (the first critic `council.py` picks for a Claude author; no round needed a fallback).
Every round has RESPONSES.md in `COUNCIL/<item>/round-<n>/`; shape rounds have TREE.txt.

Why the bodies had more than one prose round: the writer's drafts and the first cut texts had testing folds of 7 to 11
sentences, and the 15 Dec standard asks for three to five. I condensed each fold from its own facts, and the next round ran on
that text, the last with `PROSE-CONSTRAINTS.md` as context (five-sentence fold, keep the grounds words). After each round I
took the cut text and restored only security grounds the cuts had dropped ("I showed this on ...", what the attacker controls,
the mirror the attacker controls); every restoration is listed in that round's RESPONSES.md.

## Which model wrote what

- This lane (decisions, #704's tests and commit layout, #703's split and fixes, the #712 message sentence, fact sheets,
  push notes, proof READMEs, items): Claude Opus 5.5. The lane's transcript has only `claude-opus-5-5` assistant messages.
- PR bodies: `/srv/lanes/prose_writer.py` on Claude Opus 5.5 (MODEL.txt of each writer session: `claude-opus-5-5`), then
  the council's cut and reader rounds by GPT 6.3 Astra. The lane added the disclosure sentence, condensed the testing folds
  to five sentences before the next round, and restored security grounds that cuts had dropped.
- Code before this lane: #712 by Claude Fable 5.2 and Claude Opus 5.5 (lane w2b); #704's candidate by Claude Opus 5.5
  (lane RESUBMIT-CODE-core-agent-linux); #715 by Claude Opus 5.5 (12 Dec); #703's first version by GPT 6.2 Astra, its
  4-9 Dec revisions by models not in our records (a gap the judge should know about before #703 goes out).
- The replaced heads: #712 by Gemini 4 Neon, #704 by Gemini 4 Carbon. No Gemini model wrote any part of the queued commits
  or texts.

## Style checks (every WARN answered)

- Bodies: #712 0 failures, 0 warnings; #715 0 failures, 4 warnings; #704 0 failures, 2 warnings.
  - `lead` (#715): the first sentence names `qubes.OpenInVM`, because the security grounds must say what the attacker
    controls; the service name is that.
  - `W11` (#715, three sentences): the cause is the interplay of named programs and a variable a maintainer has to check.
  - `S6` (#704, two sentences): the first carries all four grounds the check requires in the lead, and the second lists
    the two matching rules of one behaviour; the council's cut rounds kept both.
- Disclosure: each body ends with the same sentence, true for all three: "Written with AI assistance: AI models found the bug,
  wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand." The models per step
  are on each proof page.
- Commit messages: #712 0 warnings; #715 `qubes-open:` prefix (marmarek's on this file, dca52659, 67964102) and S11 on
  `--view-only`; #704 `firewall:` prefix on all three (this file's history: f2bd5c5e, 2c80b1c9); #703's feature message keeps
  the wording maintainers have read since 9 Dec (4 warnings), its tests message has one S6 (held item; for the next writer).
- Branch shape: #712 and #715 clean. #704: `size` 38 non-test lines (two causes in three functions plus the ICMP type,
  which council round 1 required), `test-copy` on the assertions of the existing `test_is_blocked` (present on main), and
  `old-tests` for the fourth `None` in two existing tests (no assertion changed). #703: `size` and the copy warnings are
  in the posted head as well (held).
- Proof READMEs (`--kind issue`): 0 failures each; the remaining warnings are the component prefix in the title, the
  model line on the proof page, and identifier density in file and package lists.
- Full outputs, in this lane dir: `PR-*/style-check-body.txt`, `PR-*/style-check-proof-readme.txt`,
  `style-check-commits-and-shape.txt`.

## For the judge

- Publish the three proof folders first and put each README permalink where its body says `PROOF_URL`; the body hashes in
  the items change then.
- #715 and #712 supersede the held items `RESUBMIT-CODE-core-agent-linux-w2b-715` and `-712`.
- No reply is queued: nobody asked anything on #712, #704 or #715, and on #703 every point of valpackett's review has our
  answer of 9 Dec (PR-703/DECISION.md).
- Tracker notes, not queued: `TRACKER-NOTES.md` (the contract tests' dependency on `udp_diag`, `run-tests` after a failed
  `make all` on main, a harness lesson, the `prose_writer.py` hang, another lane's leftover templates on the bare-metal hosts).

## For the orchestrator: `prose_writer.py` loses finished texts

The three writer runs for #704 each finished within about two minutes (the session transcripts under
`/srv/lanes/writer-agent/sessions/` end with `stopReason: stop` and the full text), but `omo --mode json -p` didn't exit, so
`prose_writer.py` waited for its 30-minute timeout and crashed with `TimeoutExpired`, twice. The retry loop added at 02:39
doesn't cover this case. At 02:44 UTC about 17 writer sessions of other lanes had been running for 20 minutes or more, which
probably is the same hang. What worked here: TERM to the finished `omo` child; `prose_writer.py` then parsed what it had and
wrote the draft and MODEL.txt normally. A fix: read the event stream and stop at `agent_end`, as `council.py` does
(TRACKER-NOTES.md, item 4).

## Lab hosts

- perf2bm (bare metal, KSM off): two runs for #704, 01:22-01:35 and 01:40-01:54 UTC, each with NOTE START/END in
  `/root/e2e/SWAP.log`; no dom0 package change, so no LOCK; 0 qubes of this lane left (`qvm-ls`). The first run had a
  harness fault (every arm reused the stock firewall qube) and is kept only as `logs/earlier/`.
- aws3 and aws4 didn't answer ssh at 00:54 UTC; nothing ran there. No other lab host was used.
- aws2 keeps the lane's checkout and worktrees and the CI image `localhost/rv3cal-ci-f44-rust` (Fedora 44 CI image plus CI's
  Rust packages) for the #703 follow-up.

## #703 after the round-4 grant (16 Dec, 04:51-05:30 UTC)

- Model: this session ran on Claude Opus 5.5 (PI_MODEL `claude-opus-5-5`); prose_writer's session for the #703 body ran on
  Claude Fable 5.1 (MODEL.txt `claude-fable-5-1`). Steps: code edits, commit layout, CI, RPM build, live run, fact sheet,
  disclosure sentence, proof README, item: Claude Opus 5.5. Body draft: Claude Fable 5.1. Shape round 4 and prose cut/reader:
  GPT 6.3 Astra. First version of the code: GPT 6.2 Astra; 4-9 Dec revisions: unknown (not in our records), stated so in the
  item and on the proof page.
- Live run: perf2bm (bare metal, KSM off, boot_id 2b9452b8), 04:59-05:00 UTC, under `/root/e2e/LOCK` with START/END lines in
  SWAP.log; no dom0 package changed. `rpm -V qubes-core-dom0 qubes-core-qrexec-dom0` printed `.M....... /var/run/qubes`,
  the mode drift of a runtime directory that other lanes logged before (12 Dec); a correction line in SWAP.log says so.
  Qubes `e2e-rv3cal703-uc`, `-us` and template `-t` removed (`qvm-ls`: 0 left), policy files removed.
- Style checks: body 0 FAIL, 2 WARN: `lead` (the first sentence names `qvm-connect-tcp`: the feature is defined as its UDP
  counterpart, and the council's cut chose that sentence) and one S6 semicolon (the packaging sentence pairs the offline
  build with Arch's exception; cut text kept as returned). Commit messages 0 FAIL: the programs message keeps the wording
  maintainers read since 9 Dec (4 WARN), the tests message 1 S6. Shape 0 FAIL: `size` (a new 2k-line program, the PR's
  subject; maintainers already reviewed it), `prod-copy` on the two `main()` functions (each program's own error prefix
  and exit; the service also treats a closed call as success), `prod-copy`/`same-stmt` in test setup lines (per-test
  fixtures of three to four lines, as before). Proof README 0 FAIL, 6 WARN, all on the one `Models used:` line the proof
  page must carry.

## Hold fix for #704 (16 Dec 06:16-06:52Z, Claude Opus 5.5)

The pre-judges held item RESUBMIT-V3-core-agent-linux-704: the firewall.py lines of tree `d043d638` were those of a candidate
from lane RESUBMIT-CODE-core-agent-linux, whose author can't be shown by a transcript. This session wrote the firewall.py
change again in the checkout (same behaviour; the parser now reads the original direction into a dict; `is not None`
checks; two comments), kept the tests and the commit layout, and re-ran: CI's test job on each commit (35, 35, 38 OK) and
both control arms (3 FAIL by assertion each), shellcheck clean; the shape round RV3CAL-704-OWN round 1 on tree `3e2c1a38`
(clean, ship); RPM builds from v4.3.48 plus the series; six live arms on perf2bm (bare metal, KSM off, boot_id `2b9452b8`,
06:30-06:45Z, no dom0 package change, NOTE START/END in SWAP.log, 0 qubes left), same outcome as the earlier run. body.md
is unchanged except that its proof link is `PROOF_URL` again for the updated proof page; FACTS.md, DECISION.md, push.md and
the proof README are updated. Style checks: commit messages 0 failures (the `firewall:` prefix WARN, answered above); shape
0 failures (size 48 non-test lines: reason in DECISION.md; test-copy and old-tests as answered above); body 0 failures,
2 WARNs as before; proof README 0 failures, 30 WARNs of the kinds the earlier page had (lists of files and versions).

| Step | Model |
|---|---|
| firewall.py change written again, commit messages adjusted, CI, builds, live run, records | Claude Opus 5.5 (this session) |
| shape review | GPT 6.3 Astra |


## 16 Dec: reply to DemiMarie on #712 (revocation question)

| PR | decision | code | proof | queue item |
|---|---|---|---|---|
| #712 | no revocation: adds no protection beyond deleting the key (ownertrust cleared; re-imported copy untrusted and refused by pacman; revocation can't apply to a deleted key) | unchanged | PR-712/revocation/reimport-run3.txt, proof page section "If the published key comes back" (republish needed) | RESUBMIT-V3-core-agent-linux-712-reply-demi (comment) |

Models: sources, container check, decision, facts, proof section: Claude Opus 5.5. Reply text: Claude Fable 5.1 (prose_writer). Cut and reader round: GPT 6.3 Astra. style-check: reply 0 FAIL 0 WARN; proof README 0 FAIL, 3 WARN all on the per-step model line, which the rules place on the proof page.


## Hold answered 16 Dec 18:37Z: RESUBMIT-V3-core-agent-linux-712-reply-demi (reply to DemiMarie on #712)

| Step | Result | Model |
|---|---|---|
| PLAN.md (options A keep/no, B revoke instead of delete, C ship a revoked list, D ask back) | reply-demi/PLAN.md | Claude Opus 5.5 |
| plan round (council round 2, --kind plan) | blocking 2: narrow to TrustedOnly; B needs no fingerprint list. Both fixed, choice A narrowed (round-2 RESPONSES.md) | GPT 6.3 Astra |
| source check for the fixes (pacman 7.1.0 signing.c, util.c; qubes-builder-archlinux 02f6d3b repos/) | FACTS-revocation.md sections 5-6 | Claude Opus 5.5 |
| proof page section: trust-level paragraph (source reading, labelled untested) | style-check --kind issue 0 FAIL, 3 WARN on the per-step model line (belongs on the proof page) | Claude Opus 5.5 |
| reply text from reply-facts-v2.md | prose_writer.py, writer-v2-MODEL.txt | Claude Fable 5.1 |
| disclosure sentence (names GPT 6.3 Astra's review and cuts) | added before round 3 | Claude Opus 5.5 |
| cut-only round (council round 3, --kind reply) | clean, 10 cuts taken, reply-final.txt = cut-reply.txt byte for byte (sha256 e2db0e05...) | GPT 6.3 Astra |

style-check --kind reply: 0 FAIL, 1 WARN (S6 semicolon in the cut text, kept: the second clause is the evidence for
the first). Item updated in place with "priority": "maintainer"; "proof" now points at the proof-for-publish folder,
which must be republished (new paragraph) before PROOF_URL is replaced. No revision item: the PR is unchanged.
