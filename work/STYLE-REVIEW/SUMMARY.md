# STYLE-REVIEW: Summary

- **Verdict:** `VERDICT: install with the fixes below`
- **Deliverables in `/srv/qubes-lab/runs/completion-20261212/STYLE-REVIEW/`:**
  - `REVIEW.md` — full findings ranked by severity (`High`, `Medium`, `Low`), accuracy audit ledger (20+ repos, 45+ code/CI/packaging rules, 73 PR quotes, 123-repo CI scan), checker evaluation on tests + 5 merged human PRs + 6 of our real long posts from `docs/submissions.md`, and `WIRING.md` audit across all 7 writing surfaces.
  - `fixes.patch` — unified diff against `STYLE-SYNTH/skills` (including `skills/qubes-description-quality/tools`, symlinked at `tools/`), patching 12 files with verified high- and medium-severity fixes only.
  - `STATUS` — `done`.

## Top findings

1. **`style_check.py` hard-FAIL false positives and misses (High, fixed in `fixes.patch`):**
   - `/home/user/` fails as "internal path" (fired 13 FAILs on real Qubes AppVM commands in `core-admin-client#545`).
   - `disp\d{3,5}` fails on every Qubes unnamed disposable (`disp1234`) instead of only our workstation (`<local-dispvm>`).
   - `KSM` fails per-sentence even on `[perf:low]` PR `core-admin#1007` (3 FAILs), conflicting with `AGENTS.md` section 1.
   - CRLF (`\r\n`) breaks `FENCE_RE`, causing `# comment` inside fenced code blocks to FAIL as headings.
   - `MODEL_RE` scans inside folds/fences and flags `opus-1.5.1` / `gpt2`; `public_ipv4` flags `Xen <version>`.
   - `security-grounds` false-positives on valid `sec` descriptions (`core-admin-linux#254`, QSB-128 phrasing).
   - `--kind shape`: `test-ratio` hard-FAILs clean 2-line fixes with 64-line tests (adjusted to WARN 61-120, FAIL >120), and `--pr` ignores `/issues/{num}/comments` where maintainers post reviews.
   - Misses fixed: uppercase `AWS` (`#254`), `nested ... lab` phrases, bare `#N` issue refs in PR bodies (`#545`), wrong `qubes-issues` heading levels (`##` vs `###`), and commit-body detector line numbers off by +2.
   - `[low]` linguistic prompts demoted from `WARN` to `INFO` (with `--all-linguistics` flag) so `WIRING.md` does not force 5-15 boilerplate replies per PR.
2. **Skill contradictions & factual inaccuracies (High/Medium, fixed in `fixes.patch`):**
   - `qubes-code-quality` C0.6 wrongly declared all repositories without `.qubesbuilder` retired (blocking active repos like `qubes-builderv2`, `openqa-tests-qubesos`, `qubes-doc`).
   - `qubes-code-quality` C0.0 let repo guides override general rules without exempting standing user decisions, while `qubes-core-agent-linux.md` section 8 banned folds.
   - `qubes-description-quality` D2.1 vs D2.5 contradiction, D2.6 vs `check_trailer` fold-before-trailer ordering ambiguity, and W10 telling an external contributor to use `we` for the Qubes project.
   - Factual fixes in `qubes-mgmt-salt-dom0-qvm.md` (shifted line numbers and `tests/*` spec claim), `qubes-core-qubesdb.md` + `repos.md` (missing `db-daemon_fuzzer` target), `qubes-vmm-xen.md` (`xen.spec.in:84-91` bands and `#137` quote), `qubes-builder.md` + `qubes-ansible-collections.md` + `repos.md` (mislabeled `Languages`), and 4 unresolved ref links in `security-writing.md`.
3. **`WIRING.md` gaps (High/Medium, documented in `REVIEW.md` for orchestrator to apply):**
   - `ops_sync.py` has a hardcoded flat 5-file map for these skills (copying to `skills/`, not `ops/`) and will NOT back up the new subdirectories (`references/repos/`, `references/families/`, `tools/`).
   - Tracker advisories/proof READMEs and Matrix status-room notes are completely absent from `WIRING.md`, and mailing-list mail is only mentioned in `JUDGE-QUEUE/README.md`.
   - Sections 1-6 invoke system `python3` instead of section 0's `~/venv-style/bin/python`, silently skipping spaCy detectors.
   - `clear-human-communication` section 4 (model-name ban) and section 1 (`On Qubes OS 4.3,` example) still need conflict-clearing edits.
4. **`build/gen_guides.py` `Sources` cleanup (Low, documented in `REVIEW.md`):** 59+ guides retain leftover `data/*.json` paths, `, .`, `PR dataset:  (`, or doubled `the GitHub PR export the PR export`.

## Verification

- `patch -p1 --dry-run -i fixes.patch` inside `STYLE-SYNTH`: exit 0, all 12 files clean with 0 fuzz/offset.
- Patched `test_style_check.py`: `56 passed, 1 skipped` (system `python3`), `57 passed` (spaCy 3.8 venv), plus `175 passed` in `detectors/tests`.
- `STYLE-SYNTH` on `aws` and installed skills under `/root/.omo/agent/skills/` were not modified.
- No posts, comments, pushes, mails, Matrix notes, or subagents were run.
