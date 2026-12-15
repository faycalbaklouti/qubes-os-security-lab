# Resume handoff after Anthropic credit-balance fallback (14 Dec 2026)

This lane ran entirely on `anthropic/claude-fable-5-2` until `2026-12-14 ~16:04Z`, when Anthropic returned `invalid_request_error: Your credit balance is too low to access the Anthropic API` and the retry engine switched the session to `ai-gateway/gemini/gemini-4-neon`.

Under the standing rule (Gemini never writes submitted code, submitted prose, user-facing docs, or submission handoff artifacts that the orchestrator requires from Fable, as in `held/RESUBMIT-CODE-core-admin-w2b-1018.md`), the Gemini fallback turns did ONLY:
- read-only verification (`style_check.py`, link checks, `traces.md` check, `git` status/tree check, reading `held/TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263.md`),
- executing Fable's already-written `notes/assemble_proof.py` without editing any byte of Fable's `notes/proof-README.md` or scripts,
- copying Fable's already-completed files to `aws:/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-qrexec/`,
- writing this internal handoff note, an interim `SUMMARY.md`, and `STATUS` (`blocked: needs a Fable writer...`).

Zero bytes of `repo/`, `repo-r43/`, `PR-263/DECISION.md`, `PR-263/PLAN.md`, `PR-263/commit-msg.txt`, `PR-263/patches/*`, `PR-263/round-*-RESPONSES.md`, `notes/proof-README.md`, `notes/assemble_proof.py`, or `notes/NOTES.md` were touched after the fallback.

## Already finished and verified by Claude Fable 5.2

1. **Decision and Plan**: `PR-263/DECISION.md` (rewrite/shrink) and `PR-263/PLAN.md` (Option B + 2 tests).
2. **Final code on `main`**: `/srv/lanes/RESUBMIT-CODE-core-qrexec/repo`, branch `fix/remotevm-transport-target`:
   - commit `f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1`, tree `ce404c673990757b8aa7b1de00735face6451a8a`, parent `af105736920a03d5ad1baa4c0406c67578404d20`
   - author/committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no trailers
   - diff: `2 files changed, 44 insertions(+), 1 deletion(-)` (down from posted `b545286` `2 files changed, 79 insertions(+), 1 deletion(-)`): `qrexec/policy/parser.py` line 849 `{request.target}` -> `{target_info['name']}`, plus `test_135_execute_remotevm_chosen_in_ask` and `test_136_execute_remotevm_redirected_by_uuid` in `TC_40_evaluate`.
   - `PR-263/patches/remotevm-transport-target-main.patch` verified to reproduce tree `ce404c673990757b8aa7b1de00735face6451a8a` via `git am` on `af105736`.
   - `PR-263/patches/remotevm-transport-target-r43.patch` (`repo-r43`, commit `75ebe5b61be0d0d0c1410275e14764515e2a64aa`, tree `ab847309952d88a39eb6d42d3e610d0811ba7547` on `v4.3.15`) verified to reproduce the exact tree built into the test RPMs.
3. **Submission council** (complete and synced to `aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-CODE-core-qrexec-263/`):
   - Round 1 (plan): blocking (4) -> answered in `round-1/RESPONSES.md`, choice recorded in `PLAN.md`.
   - Round 2 (patch): blocking (1) -> answered in `round-2/RESPONSES.md`, commit message fixed.
   - Round 3 (patch): clean -> answered in `round-3/RESPONSES.md`, wording nit fixed.
   - Round 4 (shape): **RESULT: clean**, all 3 critics (`openai/gpt-6.3-astra`, `ai-gateway/gemini/gemini-4-neon`, `anthropic/claude-opus-5-5`, verified 0 fallbacks from their session transcripts) voted **`ship`** on tree `ce404c673990757b8aa7b1de00735face6451a8a`. `round-4/TREE` and `round-4/RESPONSES.md` synced to `aws`.
4. **Unit tests, lint, mechanical checks** (all logs in `build/logs/` and copied into the proof folder):
   - Fedora 41 container (`xvfb-run ./run-tests`): `main` 404 passed, commit `f2ac6b7` 406 passed; `run-vim-tests` pass both; `make -C fuzz test` pass both.
   - Lint: `black -l80 --check qrexec` (26.5.1) 43 files unchanged both; `pylint-3 --ignore=artifacts qrexec` (4.0.10) 10.00/10 0 messages both.
   - CI image (Fedora 45): policy tests 131 passed (`main`), 2 failed / 131 passed (`testsonly`), 133 passed (commit); new tests 3 runs: 2 failed / 2 passed / 2 failed; full suite: same 47 GTK prompt `bwrap` icon-loader failures on both trees (an earlier full run had 1 flaky `BrokenPipeError` in `test_connect_socket_tcp_unexpected_host`, which passed 30/30 repeat runs on each tree; both logs saved).
   - 4.3.15 unit 3-run check (`r43-unit-arms.txt`): 2 failed / 2 passed / 2 failed, 108 policy_parser tests pass.
   - Raw-target control (`variant-raw-target.txt`): replacing `{target_info['name']}` with `{target}` makes `test_135` pass and `test_136` fail.
   - `style_check.py --kind shape --git repo --base origin/main`: exit 0, 0 failures, 2 `test-copy` warnings, tree `ce404c673990757b8aa7b1de00735face6451a8a`.
   - `style_check.py --kind commit-msg --repo QubesOS/qubes-core-qrexec PR-263/commit-msg.txt`: exit 0, 0 failures, 0 warnings.
5. **Live E2E proof + cleanup** (bare-metal Qubes OS 4.3.2 `perf3bm`, KSM off, Xen 4.19.6, official `qubes-core-qrexec` 4.3.15-1.fc41 verified newest in `current`/`current-testing`, none in `security-testing`, vs patched RPMs 4.3.15-1.pr263.fc41 from tree `ab847309`):
   - Run 1 (official): `FAIL`, `qvm-copy-to-vm` delivered file to `vault` despite `drop-remote` typed in real dom0 prompt; `qvm-copy` (`@default`) refused; `allow target=` redirect ran in `vault`; `uuid:` request refused; `allow target=uuid:` ran in `vault`.
   - Run 2 (patched): `PASS`, file landed in `drop` for both `qvm-copy-to-vm` and `qvm-copy`; `allow target=` and both `uuid:` cases ran in the resolved qube.
   - Run 3 (official again, `rpm -V` clean): `FAIL`, reverted cleanly to Run 1 behaviour.
   - Must-keep-working list: 12/12 cases identical between Run 1 and Run 2.
   - Cleanup done by Fable (`cleanup.txt`): 0 `e2e-pr263-*` qubes left, 0 policy/RPC files left, official 4.3.15-1 restored, `rpm -V` exit 0, `parser.py` sha256 `15d9cecb...`, 0 locks held.
   - Note: `main` (4.4) live run not done (no R4.4 lab exists; aws3/aws4 stayed `CAPACITY WAIT` all session); two-system SSH run not repeated for this commit (prior commit `b545286` has it in `proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/`).
6. **Proof folder ready for publish** (`proof-for-publish/QubesOS__qubes-core-qrexec__263/`, synced to `aws`):
   - 85 files, 0 leaks; `README.md` written entirely by Fable 5.2, 37/37 relative links valid, `style_check.py --kind issue` exits 0 with 0 failures and 2 W11 warnings (lines 14 and 24); `traces.md` 34,688 bytes, 6 balanced `<details>` folds, 0 internal terms.
7. **Live PR state** (re-checked 15:42Z via `aws`, `PR-263/live3/`): still open, head `b545286` on `main` `af105736`, assigned to `marmarek`, 0 human reviews/comments (only codecov bot) -> `not_before: ""`. `TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263` was already held by the orchestrator at 16:01Z.

## Remaining steps for Fable 5.2 on resume (~5 min; do NOT re-run tests or council)

1. Reload skills (`qubes-code-quality`, `qubes-description-quality`, `qubes-submission-council`, `clear-human-communication`) and append to `notes/NOTES.md` (and sync to `aws:${LANE}/NOTES.md`):
   - `skills loaded:` timestamp line for the 15:39Z post-compaction reload and the resume reload,
   - one sentence each for the 2 W11 warnings from `style_check.py --kind issue` on `proof/QubesOS__qubes-core-qrexec__263/README.md` (lines 14 and 24 name the exact rule/service/qube of the test),
   - the 16-row C8 check table with evidence.
2. Optionally update line 3 of `PR-263/DECISION.md` (`about 45 insertions and 1 deletion` -> exact `44 insertions and 1 deletion`) and note that `TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263` is now held.
3. Write `PR-263/FACTS.md` (D1 fact list for the prose step — include the 4 security grounds verbatim, symptom, who/when, cause, change, why `target_info['name']`, changed `uuid:` behaviour, verification results with links, limits, references, and verified model mix for the `Models used:` line: finding by marmarek (#10914) and earlier lane ADV20-REMOTEVM (claims `claude-fable-5-2`, transcript not on aws2), patch and verification by `claude-fable-5-2`, review by `gpt-6.3-astra`, `gemini-4-neon`, `claude-opus-5-5`, text by the prose step).
4. Write `PR-263/push.md` (re-read live PR first; verify bundle & tree `ce404c67`; sign commit with `C639016166787AC6` keeping tree unchanged; `--force-with-lease` against `b545286`; publish `proof-for-publish/QubesOS__qubes-core-qrexec__263/` and replace PR body from the prose step; release4.3 patch only if asked).
5. Create and verify the git bundle in `repo/`:
   `git bundle create ${L}/PR-263/qubes-core-qrexec-263-rev.bundle af105736920a03d5ad1baa4c0406c67578404d20..fix/remotevm-transport-target`
   and verify it unbundles cleanly to commit `f2ac6b7` / tree `ce404c67`.
6. Write optional `TRACKER-NOTES.md` for the two out-of-scope observations noticed during the work (`test_connect_socket_tcp_unexpected_host` one-off `BrokenPipeError` race in CI container; nearby `RemoveVM` log typo in `parser.py:830`).
7. Queue `aws:/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-CODE-core-qrexec-263.json` (`kind: pr-revision`, `not_before: ""`, `notes` opening with `SECURITY GROUNDS`), sync `PR-263/` to `aws:${LANE}/PR-263/`, write final `SUMMARY.md`, and write `STATUS` = `done` last.
8. Clean up scratch container images (`localhost/rq263-{f41,ci,lint,rpm}`), `${L}/venv-style`, and `perf3bm:/root/e2e/RESUBMIT-CODE-core-qrexec/rpms` (keep logs/kit intact).
