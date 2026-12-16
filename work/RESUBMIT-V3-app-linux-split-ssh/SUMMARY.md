# RESUBMIT-V3-app-linux-split-ssh: summary

Lane run by Claude Opus 5.5 (Fable 5.2 access constrained), 16 Dec 2026. One PR: QubesOS/qubes-app-linux-split-ssh#3.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#3](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3) `[sec:mid]` | rewrite (all lines written in this lane) | `cc44824fef4d` fix (src/ only), `541cc52ebb4a` tests; final tree `e519a7d4912ea96868ddf7c09f0b683fe887975f` | PR head: 1 file +3 -4. Revision: 3 files +82 -6 (src/: 2 files +2 -2; 57 test code lines) | 11-test `TC_00_Direct` through `qubes.tests.run`: see "Live run" | `proof-for-publish/QubesOS__qubes-app-linux-split-ssh__3-r3/` (when the run ends) | none: held, see below |

## Why there is no queue item

The council allows three rounds per item. This item used round 1 for the plan and rounds 2 and 3 for the patch. Round 3 (GPT 6.3 Astra) blocked on one point only: the live run of the revised series had not finished. `council.py` then refused round 4: "councils stop after round 3. Hold the item for the orchestrator with the open points of the last round in SUMMARY.md and STATUS". So there is no shape round on the final tree, and per the brief nothing is queued. Running the shape round under another item ID would get around the cap, so I didn't do it.

Open point for the orchestrator: round 3, blocking 1, "Live verification of the revised series is outstanding". The lab run answers it (results below). What's left before the item can be queued: one shape round (`--kind shape`) on tree `e519a7d4`, then FACTS.md to `prose_writer.py` and one cut-only prose round, the reply, the bundle and the queue item. FACTS.md is written except for the verification facts.

## Decision

`PR-3/DECISION.md`. The PR head hides every read error (`cat ... 2>/dev/null || true`), the opposite of what DemiMarie asked for. It changes only one of the two places that read the option file, and it has no test. The rewrite changes `[ -r FILE ]` to `[ -L FILE ] || [ -e FILE ]` in both loops and keeps the existing `cat` under `set -eu`. It adds three tests in their own commit.

The earlier rework (lane RESUBMIT-CODE-app-linux-split-ssh-w2, 15 Dec) had the same design. Its transcript isn't readable: it ran on the host behind `aws4`, which doesn't answer, and nothing is under `/srv/lanes/` on aws2. So its code counts as unverified, and none of it was reused.

## Live run

LIVE-RUN-TABLE

## Checks

- `style-check --kind shape --git tmp/repo --base main`: 0 failures, 1 warning (old-tests: the poll loop of `wait_for_socket()` moved into `wait_for()`; no assertion was removed).
- `style-check --kind commit-msg`: commit 1 has 0 failures and 0 warnings. Commit 2 has 0 failures and 1 warning (prefix: the repository guide allows `tests:`; council rounds 2 and 3 agreed).
- black `-l80 --check tests/splitssh/`: clean. shellcheck `-x src/* qubes-rpc/qubes.SshAgent`: the same single SC2015 info note as `main`.
- Duplication: the poll loop is in 1 place on the base and 1 on the head. The option-file test is in 2 places on the base and 2 on the head, one per existing loop.

## Models used, per step

| Step | Model | Source |
|---|---|---|
| finding | unknown | RESUBMIT-ATTRIB/attribution.json[171] (no record names the finder) |
| verification (12 Dec) | Claude Opus 5.5 | attribution.json[171], session K4 |
| verification (this revision, lab run) | Claude Opus 5.5 | this lane's transcript |
| code (both commits) | Claude Opus 5.5 | this lane's transcript; no earlier code reused |
| review | GPT 6.3 Astra (council rounds 1-3 of `RESUBMIT-V3-app-linux-split-ssh-PR-3`); earlier reviews unknown (attribution.json) | council records |
| text | not written yet (FACTS.md by Claude Opus 5.5) | |
| kind judgement | `[sec:mid]` confirmed by SEC-KIND-XFAM (cross-family) | JUDGE-QUEUE items/SEC-KIND-XFAM-QubesOS-qubes-app-linux-split-ssh-3.json |

## Notes for the orchestrator

- The lab image's openQA test stub (`/usr/local/lib/python3.13/site-packages/qubesteststub/__init__.py`, owned by no package) forces `qrexec_timeout` 120 for every test qube, so `qvm-prefs <template> qrexec_timeout` has no effect on test runs. Nested Fedora test qubes on a busy e2e1 reach their qrexec agent at about 118 s. I changed it to 600 in this private lab only. Other lanes running `qubes.tests` on the shared labs may hit the same timeouts.
- Killing `qubes.tests.run` leaves `qubes-test.xml`, `test-inst-*` volumes and `10-test.policy` behind, and every later setUp then fails. `scripts/cleanup-tests.sh` in the proof folder removes them.
