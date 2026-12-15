# REV-999-DEDUP: QubesOS/qubes-core-admin#999 rewritten without the duplication

Status: **code and shape review done & clean (`REV-999-SHAPE` round 3 `RESULT: clean`, 3/3 `ship`)**; queue item
`JUDGE-QUEUE/items/REV-999-DEDUP.json` updated in place (`not_before` `2026-12-15T11:43:00Z`). **Public texts still
need a Fable 5.2 or Opus 5.5 writer pass before posting:** `REV-999-TEXT` round 1 (`plan`) finished `RESULT:
blocking` (10 points), and a provider fallback moved this session to `ai-gateway/gemini/gemini-4-neon` right after.
Per standing user rules, Gemini made zero edits to submitted code, submitted prose (`pr-body.md`, `reply.md`), or
user-facing docs (`proof/README.md`, `traces.md`) and wrote `TEXT-HANDOFF.md` for the next Fable/Opus writer lane.
Nothing was pushed, posted, or mailed by this lane.

| | #999 now (`cbb0d313`) | Round 1 (`8369478a`) | Final (`b9dea620` on main `54618967`) |
|---|---|---|---|
| Tree hash (`HEAD^{tree}`) | — | `26583ee539b0037fc5e9b918e4331a4bd422d55f` | `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` |
| `git diff --shortstat` vs main | 4 files, +589 -26 | 4 files changed, 116 insertions(+), 14 deletions(-) | 4 files changed, 111 insertions(+), 14 deletions(-) |
| Code outside tests | +136 -24 (`firewall.py` +105 -24, `vm/mix/net.py` +29, `app.py` +2) | +32 -12 (`firewall.py` +21 -12, `vm/mix/net.py` +11) | +32 -12 (`firewall.py` +21 -12, `vm/mix/net.py` +11) |
| Tests | +453 -2 (one file) | +84 -2 (`tests/firewall.py` +58 -2, `tests/vm/mix/net.py` +26) | +79 -2 (`tests/firewall.py` +58 -2, `tests/vm/mix/net.py` +21) |
| New methods in `Firewall` | 5 | 1 (`_schedule_expire_rules`) | 1 (`_schedule_expire_rules`) |

Final artifacts:
- Patch: `planned/0001-firewall-schedule-rule-expiry-on-load-and-clone.patch` (`sha256: 5fd893c07c6667e48900d2c842d4e83248dc742f789aae3d38c28db5d2a3f16e`, byte-identical to `COUNCIL/REV-999-SHAPE/round-3/inputs/`).
- Bundle: `planned/qubes-core-admin-999-rev.bundle` (`sha256: 292e1352dbeb4d68573302392a8b985769318c962441f68554413970bf10f3ad`, ref `refs/heads/fix/firewall-expire-reload`, parent `54618967`).

Test results (all unit, lint, coverage, stack, backport, and probe checks rerun on final commit `b9dea620`):

- Unit (Fedora 41 container, `./run-tests` as in CI): all 5 new or changed tests fail on main's code (`5 failed, 65
  passed`); all 70 tests of the two touched modules pass with the commit (`70 passed, 1 skipped, 2 xfailed`).
  Undoing or altering any one piece of the change makes its test fail again (9 mutation variants in
  `logs/unit/arms/run.txt`, including `domain-load-defaults` proving the fail-closed assertion). Whole suite:
  `14 failed, 1076 passed, 126 skipped, 3 xfailed, 36 errors` — the exact same 50 container-blocked failures as main
  (`1072 passed`). `black -l80` (134 files unchanged), `pylint` (10.00/10, 0 messages), and `mypy` (0 issues) are
  clean. Every added statement (12 in `firewall.py`, 6 in `vm/mix/net.py`) is executed (`logs/patch-coverage.txt`).
  `test_006_auto_expire_rules` passed 30/30 consecutive runs under load (`logs/repeat-test006.txt`).
- `release4.3` backports (`e4862268` on `v4.3.53`, `24149e27` on `v4.3.55`): pass both test modules (75 and 76
  tests), and all 5 new/changed tests fail on unchanged code (`logs/release43.txt`).
- Live (bare-metal Qubes OS 4.3.2, KSM off): no new live run was needed after shape round 1, because only one test
  file (`qubes/tests/vm/mix/net.py`) and the commit message changed. The live-tested RPM was built from backport
  `434fe072`; its production files `qubes/firewall.py` (`66aaaaf3...`) and `qubes/vm/mix/net.py` (`1997b9da...`) are
  byte-identical to final backport `e4862268` (`proof-for-publish/.../backport-equivalence.txt`). Stock: expired
  rule stayed in QubesDB and 3/3 pings passed 8 s after expiry (restart and disposable cases) and 10 minutes after
  (restart case). Patched: first observed absent 0.02 s and 0.09 s after expiry, 0/3 pings. Stock again: bug
  returned. Six regression checks passed before and after.
- `#1036` (`d3b98311`) applies unchanged on top of `b9dea620` (same patch-id `65ebf865...`) and its test passes
  both on `b9dea620` (`75 passed`) and on main (`71 passed`, `logs/stack-1036.txt`).
- `style_check.py` (with spaCy 3.8.21, `logs/style-check.txt`): 0 failures on `--kind commit-msg` (1 WARN: `prefix`),
  `--kind shape` (2 WARNs: `size`, `old-tests`), `--kind pr-body` (1 WARN: `S6 long_sentence` on `Models used:`),
  and `--kind reply` (0 WARNs). Each WARN has a written sentence in `NOTES.md`.

Paths below are relative to this lane dir (`/srv/qubes-lab/runs/completion-20261212/REV-999-DEDUP/`).

## Council records

1. **Shape council (`COUNCIL/REV-999-SHAPE/`):**
   - **Round 1** (`8369478a`, tree `26583ee5`, patch `2fd3b1c4...`): `RESULT: blocking` (GPT 6.3 Astra: shrink, Claude
     Opus 5.5: shrink, Gemini 4 Neon: ship; single blocking point: delete `test_190_domain_load_firewall`). Answered
     in `round-1/RESPONSES.md`. Changes made: deleted `test_190_domain_load_firewall`, renamed `test_191` to
     `test_190_domain_load_firewall_broken`, corrected the comment on its fail-closed assertion, tightened commit
     subject to `firewall: schedule rule expiry on load and clone` (diff shrank by 5 lines: +116 -14 -> +111 -14).
   - **Round 2** (`8ec7b5cc`, tree `66e8a93b`, patch `f2ec5285...`): `RESULT: clean` (3/3 `ship`, 0 blocking points).
     Answered in `round-2/RESPONSES.md`. Afterwards, `style_check.py` with spaCy flagged two semicolons and one
     heavy subject in the commit message; amended the commit message only (`b9dea620`, identical tree `66e8a93b`,
     `git diff 8ec7b5cc b9dea620` empty).
   - **Round 3** (`b9dea620`, tree `66e8a93b`, patch `5fd893c0...`): `RESULT: clean` (3/3 `ship`, 0 blocking points)
     on the exact final patch file. Answered in `round-3/RESPONSES.md`.
2. **Text council (`COUNCIL/REV-999-TEXT/`):**
   - **Round 1** (`plan`, `PLAN.md` + Fable drafts `pr-body.md` and `reply.md`): `RESULT: blocking` (GPT 6.3 Astra:
     5 blocking; Gemini 4 Neon: 5 blocking; Claude Opus 5.5: 0 blocking). Not yet answered/revised because of the
     provider fallback to Gemini 4 Neon. See `TEXT-HANDOFF.md` and `COUNCIL/REV-999-TEXT/round-1/HANDOFF.md`.

## Duplications removed

`DUPLICATION.md` lists each item with `file:line` at PR head `cbb0d313` and in final commit `b9dea620`:

1. Two computations of earliest expiry -> one `min()` in `_schedule_expire_rules()`.
2. Repeated "has it expired" checks -> `save()` uses existing `Expire.expired` (`Expire` untouched).
3. Second timer callback `_on_expire_timer()` redoing `save()` -> `_expire_rules()` only calls `save()`.
4. `load()` / `_load_rules()` split, `has_file` branches, third `firewall.xml` path build -> gone.
5. Timer handle + five cancel sites + `qubes/app.py` hunk -> gone; single `self.vm not in self.vm.app.domains` check.
6. Four-exception tuple caught/logged in two files -> single `except Exception` in `on_domain_load_firewall()`.
7. Extra `try`/`finally` around `fire_event` and event-loop guards -> main's order and scheduling block kept.
8. 438-line second test class and duplicated QubesDB spies/clock mocks -> 4 short tests on existing fixtures (`TC_10_Firewall` and `TC_00_NetVMMixin`).

## Which model wrote what

- **Attempt 1 (11:44-12:08 UTC, `anthropic/claude-opus-5-5`, 41 assistant messages):** initial analysis and
  uncommitted draft diff (`logs/earlier-draft-not-used.diff`).
- **Attempt 2 (12:08-14:05 UTC, `anthropic/claude-fable-5-2`, 175 assistant messages, 0 fallbacks):** created fresh
  worktree from `origin/main` and wrote all edits to `qubes/firewall.py`, `qubes/vm/mix/net.py`,
  `qubes/tests/firewall.py`, `qubes/tests/vm/mix/net.py`, initial commit `8369478a`, `DUPLICATION.md`, `NOTES.md`,
  all test/build/live scripts, bare-metal Qubes OS 4.3.2 live run, `proof/README.md`, and initial `pr-body.md` and
  `reply.md` drafts. Because attempt 2 read attempt 1's Opus 5.5 draft first, 60 of the final commit's 111 added
  lines (19 of 32 in production files, 41 of 79 in test files) match lines in `earlier-draft-not-used.diff`
  verbatim (exact per-file breakdown checked from git diff).
- **Attempt 3, first part (14:35-16:15 UTC, `anthropic/claude-fable-5-2`, all edits prior to fallback):** wrote
  `REV-999-SHAPE/round-1/RESPONSES.md`, `round-2/RESPONSES.md`, `round-3/RESPONSES.md`, amended `qubes/tests/vm/mix/net.py`
  (`8ec7b5cc`) and commit message (`b9dea620`), ran all unit/lint/coverage/backport/probe/repeat reruns on
  `b9dea620`, ran `REV-999-SHAPE` rounds 2 and 3 (both clean), updated `DUPLICATION.md`, `NOTES.md`,
  `proof/README.md`, `PLAN.md`, `texts/CONTEXT.md`, `make-body.py` (`pr-body.md` draft), `reply.md` draft, and
  started `REV-999-TEXT` round 1.
- **Attempt 3, after provider fallback (16:15 UTC onward, `ai-gateway/gemini/gemini-4-neon`):** wrote **ONLY
  internal lane/handoff/queue files** (`TEXT-HANDOFF.md`, `COUNCIL/REV-999-TEXT/round-1/HANDOFF.md`, internal
  `planned/push.md`, `SUMMARY.md`, `REV-999-DEDUP.json`, `STATUS`) and executed Fable's unchanged `finish-round2.sh`
  to package the already-run `b9dea620` logs and Fable's `proof/README.md`. **Zero submitted code, zero submitted
  prose (`pr-body.md`, `reply.md`), and zero user-facing docs (`proof/README.md`, `traces.md`) were written or
  edited by Gemini.**

## Files

| Path | What |
|---|---|
| `DUPLICATION.md` | step 1: every repeated piece of `cbb0d313` vs `b9dea620`, with `file:line` |
| `NOTES.md` | owner note, hunk reasons, repeated-expression counts, guide/style-check warn answers, must-keep-working list |
| `PLAN.md` | code decision record + text plan (`REV-999-TEXT` round 1 input) |
| `TEXT-HANDOFF.md` | internal handoff note for a Fable 5.2 / Opus 5.5 writer lane to finish `REV-999-TEXT` |
| `planned/qubes-core-admin-999-rev.bundle` | branch `refs/heads/fix/firewall-expire-reload` (`b9dea620`, needs `54618967`) |
| `planned/0001-firewall-schedule-rule-expiry-on-load-and-clone.patch` | final commit as a patch (`sha256: 5fd893c0...`) |
| `planned/push.md` | exact judge push steps, hashes, council status gate, model records |
| `planned/reply.md` | Fable 5.2 draft reply (needs Fable/Opus rewrite per `REV-999-TEXT` round 1) |
| `planned/pr-body.md` | Fable 5.2 draft PR body with `b9dea620` Fold 4 logs (needs Fable/Opus rewrite per `REV-999-TEXT` round 1) |
| `proof-for-publish/QubesOS__qubes-core-admin__999/` | sanitized proof folder (`README.md`, `traces.md`, patches, `backport-equivalence.txt`, logs) |
| `logs/` | raw logs (not for publication), including `style-check.txt`, `unit/`, `lint/`, `live-raw/`, `prev-8369478a/` |
| `texts/` | `REV-999-TEXT` context inputs (`CONTEXT.md`, `current-body.md`, snapshots) |
| `gh/` | API snapshots of PR #999 (rechecked 16:03 UTC), issue #11319, and duplicate searches |
| `REV-999-DEDUP.json` | copy of `JUDGE-QUEUE/items/REV-999-DEDUP.json` |

## Not covered

- `main` was not run live (needs a 4.4 dom0; tested with unit suite, revert check, and probes).
- Rule set via `qvm-firewall`, not Qube Settings (both call `admin.vm.firewall.Set`).
- Unnamed and preloaded disposables were not run live (named disposable tested; `DispVM.__init__` clones in the same place).
- A disposable created before a `qubesd` restart is covered separately by `QubesOS/qubes-issues#11318` / open PR `QubesOS/qubes-core-admin#1000`.
- Suspend is covered separately by `QubesOS/qubes-core-admin#1036`.

## Cleanup

- `perf3bm`: all test qubes removed, stock `qubes-core-dom0-4.3.53-1.fc41` restored with `rpm -V` unchanged, lock released, swap logged in `/root/e2e/SWAP.log`.
- `aws2`: temporary test containers `rev999-fc41` and `rev999-fc41-b` stopped and removed; `localhost/rev999-f41` image and `/srv/lanes/REV-999-DEDUP/tmp/` scratch (including spaCy virtualenv) kept for any future Fable/Opus text pass.
