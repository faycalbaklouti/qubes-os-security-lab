# Handoff for Fable 5.2 / Opus 5.5 writer lane: REV-999-TEXT (PR body, reply, proof docs)

Internal lane note written by `ai-gateway/gemini/gemini-4-neon` on 2026-12-14 after a provider fallback moved this
session off `anthropic/claude-fable-5-2` right after `REV-999-TEXT` round 1 finished (`RESULT: blocking`, 10
blocking points). Per the standing user rule ("Gemini never writes what we submit ... and never user-facing docs"),
Gemini made zero edits to any submitted code, submitted prose (`pr-body.md`, `reply.md`), or user-facing docs
(`proof/README.md`, `traces.md`).

## What is already final (do not change the code)

- Final commit: `b9dea620aa5313c03e1ee24a959e08c4feabbf35` on upstream `main` `54618967645f712a6cab3f412b29584d8a2a75d1`.
- Tree: `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` (4 files changed, 111 insertions(+), 14 deletions(-); +32 -12 outside tests).
- Patch: `planned/0001-firewall-schedule-rule-expiry-on-load-and-clone.patch` (`sha256: 5fd893c07c6667e48900d2c842d4e83248dc742f789aae3d38c28db5d2a3f16e`).
- Bundle: `planned/qubes-core-admin-999-rev.bundle` (`sha256: 292e1352dbeb4d68573302392a8b985769318c962441f68554413970bf10f3ad`).
- Shape council (`COUNCIL/REV-999-SHAPE/`): round 2 (`8ec7b5cc`, same tree `66e8a93b`) and round 3 (`b9dea620`, exact final patch `5fd893c0`, tree `66e8a93b`) are both `RESULT: clean` (3/3 `ship`, 0 blocking points). All three `RESPONSES.md` files were written by Claude Fable 5.2 before the fallback.
- Unit tests, revert check (11 variants), full suite, lint (`black`, `pylint` 10.00/10, `mypy`), patch coverage, `#1036` stack, `release4.3` backports (`e4862268`, `24149e27`), probes, and 30/30 `test_006` repeat runs all ran on final commit `b9dea620`.

## What the next Fable 5.2 / Opus 5.5 writer lane must do before `not_before` (`2026-12-15T11:43:00Z`)

Read `/srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-999-TEXT/round-1/` (GPT 6.3 Astra: 5 blocking; Gemini 4
Neon: 5 blocking; Claude Opus 5.5: 0 blocking, ready after non-blocking changes). Write `round-1/RESPONSES.md`,
update `PLAN.md` with the final choices, rewrite `planned/pr-body.md`, `planned/reply.md`, and any small adjustments
needed in `proof-for-publish/QubesOS__qubes-core-admin__999/traces.md` and `README.md`, run `style_check.py` (with
spaCy detectors) on both texts, and run `council.py` (`--kind prose` for the PR body and `--kind reply` for the
reply, or separate items `REV-999-BODY` / `REV-999-REPLY`) until clean.

## Summary of `REV-999-TEXT` round 1 findings and verified facts already gathered

1. **Consensus option choices (all 3 critics):**
   - **PR body:** Abandon Options B, C, and D (`"The commit message has the cause and the change."` fails T6, D2.1, D6.14). Use **Option A, tightened** so the visible text stands alone (problem + security grounds + cause/fix + `domain-load` warning + `test_006` rationale + verification + scope limit + trailers).
   - **Reply:** Use **Option R1 without the diff line-count sentence** (`+111 -14 instead of +589 -26` violates D5.2 "nothing the diff already shows" and W8). Replace `"arms"` with `"schedules"` (matching `_schedule_expire_rules`), keep to 1-2 short active sentences naming where the change lives (`Firewall` / `qubes/firewall.py`), and keep the parenthesised AI disclosure updated with the final text-council models.

2. **Two critic disagreements to decide and record in `round-1/RESPONSES.md`:**
   - **2-row table vs plain prose for live verification:** GPT and Opus keep the 2-row table (fixing row 2 label to `"Named disposable"` and cells to `"3/3 pings passed"` / `"0/3 pings passed"`), noting the old body admitted the disposable case was unproven; Gemini blocks on the table because both rows repeat identical before/after values and `qubes-core-admin` merged PRs use plain paragraphs.
   - **Reply placement:** GPT and Opus recommend posting the single reply in Marek's existing duplication review thread (`https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763`, citing ben-grande on `qubes-desktop-linux-manager#338` and D5.1); Gemini supports one top-level comment (the 11 Dec threads were already answered and the 14 Dec remark was PR-wide in Matrix). Decide with evidence and update `planned/push.md` step 9 if choosing the inline thread.

3. **Blocking defects in `pr-body.md` and folds to fix:**
   - **Opening + security grounds (GPT #2, Gemini #2, Opus NB 5-7):** Do not overstate `"keeps network access"` (scope to traffic allowed by the expired temporary allow rule). Drop unsourced `"which is uncommon"`; state instead that temporary rules are opt-in and name both triggers (qubesd restart or disposable creation while the rule is pending). Remove redundant repetition between opener and `Security grounds:` and avoid explaining how a firewall qube works to `qubes-core-admin` maintainers. Keep Sentence 1 free of code identifiers and parallel in present tense. Tie the 10-minute stock restart result cleanly into verification without duplicating it.
   - **Cause/fix D0 defects (GPT NB 2-4, Gemini #4, Opus NB 2-4):** Standardize on the Qubes glossary term (`net qube`) across visible text and fold summaries (no mixing `"firewall qube"` and `"net qube"`). Use present tense for current behaviour (`Only Firewall.save() starts the expiry timer...`). Fix agency (`qubesd` logs the warning on a broken `firewall.xml`, not the file; note that later firewall use still raises). Use consequence modal `would` (`reloading the file would lose a disposable's cloned rules`). Name `test_006_auto_expire_rules` and why its timer never ran (offline mode and `loop.time()`).
   - **Live-test precision (GPT #4):** Do not say `"With the commit backported to 4.3.53 as an RPM"` without precision or `"at its expiry time"`. The installed RPM was built from earlier backport `434fe072` (identical `qubes/firewall.py` blob `66aaaaf3...` and `qubes/vm/mix/net.py` blob `1997b9da...` as final backport `e4862268`; differs only in `qubes/tests/vm/mix/net.py` and commit message, see `backport-equivalence.txt`). Polling was every 0.2 s; rule was first observed absent at `+0.02 s` (restart) and `+0.09 s` (disposable) -> say `"first observed absent within 0.1 s of expiry"`.
   - **Fold contents and links (GPT #3, Gemini #3, Opus NB 12-13, Gemini NB 4):**
     - Fold 4 commit SHA (`8ec7b5cc` -> `b9dea620`) has already been refreshed by re-running Fable's `finish-round2.sh` on the newly run `b9dea620` unit/lint logs.
     - Still needed in `make-body.py` / folds: replace `<qube>` / `<ip of the qube>` placeholders in the Before fold command block with the actual sanitized commands from `logs/live/run.sh` (`test-work` `10.137.0.15`, `test-disp` `10.138.25.49`, `test-fw`, `10.137.0.11`); include the exact commands for Fold 3 (regression checks, from `run.sh` lines 129-159); clean internal runner labels (`run rev`, `working tree diff e3b0c44298fc1c14`) out of Fold 4 and show the exact `./run-tests` command and raw base/fix output; add a per-fold raw-log link placeholder (`https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/logs/...`) inside every fold and gate `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/README.md`/`https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999` before posting; remove the semicolon in Fold 4's `<summary>`; decide whether to add a 5th fold for `logs/live/3-stock-again.txt` (stock restoration control) or link it explicitly.
     - In Fold 3 (`still works 4`), the stock log prints `'Exception in callback' lines: 3` followed by `head -6` of a grep that caught 2 unrelated appmenus error lines and only 1 of the 3 `Firewall._expire_rules()` callback exceptions. Verified from `logs/live/journal-firewall-lines-1-before-stock.txt`: all 3 `Exception in callback Firewall._expire_rules()` lines are real and come from 3 stacked timers on removed `test-gone` at `13:28:59Z` (`qvm-firewall` ran 3 saves while an expiring rule existed). Either include the 3 matching lines from `journal-firewall-lines-1-before-stock.txt` or annotate that the `head -6` excerpt is partial and link the journal excerpt.
   - **Trailer & model attribution (GPT #5, Gemini NB 2-3, Opus NB 14):**
     - `release4.3` line: state that cherry-picking onto `release4.3` has two minor context conflicts (`qubes/vm/mix/net.py` and `qubes/tests/vm/mix/net.py`) and link the backport in the proof.
     - Model records verified from `RESUBMIT-ATTRIB/attribution.json`, `DUP-999-ROOTCAUSE/REPORT.md` + `data/provenance.json`, and this lane's transcripts:
       - **Finding (1 Dec, H05A-02):** genuinely unrecorded in every accessible record (`RESUBMIT-ATTRIB/attribution.json`: ledger 08 logged the hunter lane ID but not the model; `DUP-999-ROOTCAUSE/REPORT.md` line 191 confirms the 29 Nov-1 Dec omo session files are in a workstation backup and were not read; `tracker/ledger/08*` is not on `aws`). Do not guess; state the gap honestly and document it for the judge.
       - **Verification:** Claude Fable 5.2 (this lane's live 4.3.2 run and unit/lint checks on `b9dea620`) and Claude Opus 5.5 (earlier L4-e2e-net proof on old head).
       - **Patch:** Claude Fable 5.2 typed every edit in a fresh worktree from `origin/main` after reading attempt-1's uncommitted Claude Opus 5.5 draft (`logs/earlier-draft-not-used.diff`); 60 of 111 added lines (19 of 32 production, 41 of 79 test) match lines in that draft verbatim. Disclose accurately (e.g., `patch by Claude Fable 5.2 after a draft by Claude Opus 5.5`).
       - **Review:** GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (`REV-999-SHAPE` rounds 1-3; `REV-999-TEXT` round 1+).
       - **Text:** the Fable 5.2 / Opus 5.5 session that finishes `REV-999-TEXT`.
     - Note on `firewall:` prefix (Gemini NB 1): already answered with evidence in `NOTES.md` (`git log -- qubes/firewall.py` has 11 `firewall:` commits, 8 by Marek including both original rule-expiry commits).
