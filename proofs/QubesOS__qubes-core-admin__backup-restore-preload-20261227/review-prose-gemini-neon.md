# Independent Cross-Family Prose Review — R5-03 (backup-restore preloaded disposables)

- **Reviewer model:** Gemini 4 Neon (read-only independent cross-family review)
- **Author model:** Claude Sonnet 5.6 (with earlier cross-family prose review by GPT-6.3 Astra noted in `prose/STATUS`)
- **Reviewed files** (`/tmp/deep-races-20261227/fix-r5-03-backup-preload/prose/`):
  - `issue-body.md` (`QubesOS/qubes-issues`, `Bug report (Markdown template)`, `[sec:mid]`)
  - `pr-client-body.md` (`QubesOS/qubes-core-admin-client`, `[sec:mid]`)
  - `pr-admin-body.md` (`QubesOS/qubes-core-admin`, `[sec:mid]`)
  - `README.md` (`proofs/QubesOS__qubes-core-admin__backup-restore-preload-20261227/README.md`)
- **Verdict:** **`CHANGES_NEEDED`**

---

## Concrete Blockers (`B1`–`B8`)

### B1. `README.md`: `render_md.py --check` fails (1 ERROR, 2 WARNs)
- **Evidence:** Running `python3 /srv/lanes/tools/render_md.py --check /tmp/deep-races-20261227/fix-r5-03-backup-preload/prose/README.md` exits `1`:
  - `ERROR README.md:9: table is 1604px wide but the desktop view is 838px, so it scrolls sideways`
  - `WARN README.md:20: code block has no language (use ```text for plain output)`
  - `WARN README.md:53: code block has no language (use ```text for plain output)`
- **Cause:** Line 9 packs 5 columns containing four full 40-character commit/tree SHAs plus two full commit subjects into one horizontal table (`Repository | Base | Commit 1 | Commit 2 | Final tree`).
- **Required fix:**
  1. Replace the 5-column table at line 9 with a narrow layout that fits comfortably within 838px on desktop (for example, one compact 2-column `Field | Value` table per repository, or a short bulleted block per repository).
  2. Label the plain-output fences at lines 20 and 53 as ```` ```text ````.
  3. Re-run `python3 /srv/lanes/tools/render_md.py --check .../prose/README.md` and confirm exit `0` with `0 errors, 0 warnings`.

### B2. `issue-body.md:144`: Factually false claim about `QubesOS/qubes-core-admin#720`
- **Draft text (`issue-body.md:144`):**
  > `An earlier change, QubesOS/qubes-core-admin#720, skipped only the runtime preload feature during backup, not the preload maximum or delay features.`
- **Ground truth (`git -C .../repo-admin show 7b9becbf70ee01194c81bdfadd2992dc2e65a828 -- qubes/backup.py`, unchanged at `qubes/backup.py:859-864` on base `8e45f31d`):**
  ```python
  for feature in backup_app.domains[qid].features.copy():
      if (
          feature.startswith("preload-dispvm")
          and feature != "preload-dispvm-max"
      ):
          del backup_app.domains[qid].features[feature]
  ```
- **Why this is false:** PR `#720` deletes **every** `preload-dispvm*` feature except `preload-dispvm-max` during backup creation — which **already strips `preload-dispvm-delay`** (along with `preload-dispvm-threshold` and runtime features `preload-dispvm`, `preload-dispvm-in-progress`, `preload-dispvm-completed`). Claiming `#720` did not skip `preload-dispvm-delay` contradicts the upstream code that `@ben-grande` himself authored.
- **Required fix:** Rewrite the sentence accurately: `QubesOS/qubes-core-admin#720` strips all `preload-dispvm*` features except `preload-dispvm-max` when creating a backup, so `preload-dispvm-max` is still backed up and restored during normal restore (and in paranoid mode, an untrusted restore disposable is not constrained by backup creation and can set both `preload-dispvm-max` and `preload-dispvm-delay` directly).

### B3. `pr-client-body.md:11` and `pr-admin-body.md:11`: Overclaimed live dom0 policy test (`preload-dispvm-delay` was never evaluated in live Step 4c)
- **Draft text:**
  - `pr-client-body.md:11`: `The policy evaluation now denies preload-dispvm-max and preload-dispvm-delay from the restore disposable`
  - `pr-admin-body.md:11`: `After the patch, policy evaluation denies both features`
- **Ground truth (`live-proof/dom0_r503.sh:40-41` and `live-proof/live-qubes-4.3.2-clean.log:69-77`):**
  - `eval_policy()` loops `for arg in ("preload-dispvm-max", "preload-dispvm-delay"):` with **no `try/except AccessDenied`**.
  - On the first iteration (`+preload-dispvm-max`), `pol.evaluate(...)` raised an uncaught `qrexec.exc.AccessDenied: denied by policy /etc/qubes/policy.d/85-admin-backup-restore.policy:16` (line 16 of dom0's overlaid policy = `+preload-dispvm-max ... deny`), terminating Python before the second iteration (`+preload-dispvm-delay`, line 17) ever executed.
  - Only offline `StringPolicy` evaluation against `qubes-rpc-policy/85-admin-backup-restore.policy` (documented in `review-r3-gemini-neon.md`, lines 19 and 20) evaluated both `+preload-dispvm-max` and `+preload-dispvm-delay`.
- **Required fix:** Either state accurately what each run actually checked (live dom0 Step 4c aborted on the first denied feature `+preload-dispvm-max` at line 16, while offline `qrexec.policy.parser.StringPolicy` evaluation verified both `+preload-dispvm-max` and `+preload-dispvm-delay` deny rules), OR re-run Step 4c with `try/except AccessDenied` so both denials appear verbatim in the live log. Never claim an unexecuted live check.

### B4. All four files: Internal audit ID (`r503`) and lab qube names (`ta-r503-src`, `ta-r503-net`) leaked, plus inconsistent edited output in `issue-body.md` `Actual behavior`
- **Policy:** `AGENTS.md` rule 5 and `qubes-description-quality` D2.5 / D6 row 8 forbid internal audit/lane IDs (`R5-03` / `r503`) and lab qube names everywhere, **folds included** ("name test qubes by role").
- **Leaks found:**
  - `issue-body.md:77-80` (inside `<details>`): `ta-r503-src`, `ta-r503-net` (4 lines)
  - `pr-client-body.md:25-28, 40-41, 56-57` (inside `<details>`): `ta-r503-src`, `ta-r503-net` (8 lines)
  - `pr-admin-body.md:40-41` (inside `<details>`): `ta-r503-src` (2 lines)
  - `README.md:31` (live verification table): `ta-r503-net`
- **Additional inconsistency in `issue-body.md:52-61` vs `issue-body.md:77-82`:**
  - In `### Actual behavior` (lines 52-54), the draft silently rewrote `ta-r503-src` -> `test-dvm-src` and `ta-r503-net` -> `test-net`, dropped `disp147|Halted|DispVM|ta-r503-src|-`, kept `BEFORE_RESTORE_RC=0` (which Step 1's commands never print), and stripped `BEFORE_POLICY ` from lines 60-61 — and then 20 lines later in `<details>` (lines 77-82) quoted the same `disp8982` with `ta-r503-src|ta-r503-net` and `BEFORE_POLICY ...`, plus inserted a synthetic `...` line at line 75.
- **Required fix:**
  1. Scrub lab/audit identifiers consistently in the published proof log (`live-qubes-4.3.2.log` derived from `live-qubes-4.3.2-clean.log`) and across all four prose files (`ta-r503-src` -> `test-dvm-src`, `ta-r503-net` -> `test-net`, `ta-r503-mgmt` -> `test-mgmt`, `ta-r503-work` -> `test-work`), so zero `r503` / `ta-*` strings appear anywhere while every quoted trace line matches the published `live-qubes-4.3.2.log` verbatim.
  2. In `issue-body.md` `### Actual behavior`, remove the `BEFORE_RESTORE_RC=0` wrapper artifact (Step 1 doesn't print it), include the actual `qvm-ls` lines consistently (including `disp147` or explaining clearly why two disposables exist: `disp8982` started on `test-net` before `netvm` was restored, then `disp147` was created offline after `netvm` changed), and remove the synthetic `...` line inside the verbatim `<details>` block (split or quote contiguous lines).

### B5. `issue-body.md:117, 129, 144`: GitHub commit-SHA permalinks are not standalone lines and end with trailing periods
- **Evidence:**
  - `issue-body.md:117`: `See https://github.com/QubesOS/qubes-core-admin-client/blob/e25f8150ed9631953c43d79fd1939bcd8ce3d510/qubesadmin/backup/restore.py#L2150-L2169.`
  - `issue-body.md:129`: `See https://github.com/QubesOS/qubes-core-admin/blob/8e45f31d198d5e70a991e77ab38395ea60424ada/qubes-rpc-policy/85-admin-backup-restore.policy#L17-L21. The server then checks preload vacancy in \`can_preload()\`:`
  - `issue-body.md:144`: `See https://github.com/QubesOS/qubes-core-admin/blob/8e45f31d198d5e70a991e77ab38395ea60424ada/qubes/vm/mix/dvmtemplate.py#L714-L723. An earlier change, ...`
- **Why this blocks:** GitHub only renders a blob permalink as an inline code embed when the bare URL stands **alone on its own paragraph/line** with no `See ` prefix, no trailing `.`, and no following sentence on the same line. Trailing punctuation on URLs also violates the standing URL hygiene rule.
- **Required fix:** Place each of the three commit-SHA permalinks alone on its own blank-line-separated line with no `See ` and no trailing period, paired with its inline code snippet (also trim `restore.py` to `#L2150-L2168` to drop the trailing empty line 2169, and optionally expand `dvmtemplate.py` to `#L713-L723` so `def can_preload(self) -> bool:` is included).

### B6. `issue-body.md:13-23`: `Steps to reproduce` Step 1 fails as pasted on a clean dom0
- **Evidence (compared against `live-proof/dom0_r503.sh`):**
  1. Line 18 runs `qvm-backup --yes --compress --passphrase-file /tmp/test-pass.txt /tmp/test-backup test-dvm-src`, but `/tmp/test-backup` is never created (`mkdir -p /tmp/test-backup` is missing).
  2. Line 16 sets `qvm-features test-dvm-src preload-dispvm-max 1`, which triggers `qubesd` to start preloading a disposable referencing `test-dvm-src`; lines 19-20 immediately run `qvm-features --unset` and `qvm-remove -f test-dvm-src` without waiting for or removing any spawned preloaded disposable (unlike `dom0_r503.sh`, which runs `sleep 2` + `remove_r503_disps` before backup and before `qvm-remove -f`).
  3. Line 23 runs `qvm-ls` immediately after `qvm-backup-restore` with no brief wait (`sleep 5`) for async preloading to create the disposable (`dom0_r503.sh:91` uses `sleep 6`).
- **Required fix:** Add `mkdir -p /tmp/test-backup`, add cleanup/wait for any preloaded disposable before `qvm-remove -f test-dvm-src`, and add `sleep 5` before `qvm-ls` so a maintainer can paste Step 1 verbatim on Qubes OS 4.3.2 without hitting avoidable setup errors (`qubes-description-quality` D3.5).

### B7. Incomplete `Models used` disclosure (missing `GPT-6.3 Astra` prose review) and missing `review-prose-gemini-neon.md` in `README.md` `## Files`
- **Evidence (`prose/STATUS` vs `README.md:71`, `issue-body.md:152`, `pr-client-body.md:75`, `pr-admin-body.md:57`):**
  - `prose/STATUS` records: `Cross-family prose review: gpt-6.3-astra (deep category) returned corrections; all applied (...)`.
  - Yet `README.md:71` credits ONLY `Gemini 4 Neon` for `Prose review`, omitting `GPT-6.3 Astra`.
  - All three upstream disclosure trailers (`issue-body.md:152`, `pr-client-body.md:75`, `pr-admin-body.md:57`) likewise omit `GPT-6.3 Astra` from the reviewing models.
  - `README.md` `## Files` (lines 53-61) lists `review-r3-gemini-neon.md` and `review-admin-r4-gemini-neon.md`, omitting `review-prose-gemini-neon.md`.
- **Required fix:**
  1. In `README.md` `Models used` table, update the `Prose review` row to `GPT-6.3 Astra, Gemini 4 Neon` (keep Discovery `Gemini 4 Carbon` and Adversarial QSB triage `Gemini 4 Neon`, which are already accurate).
  2. Update the one-sentence `Written with AI assistance:` lines in `issue-body.md`, `pr-client-body.md`, and `pr-admin-body.md` so they accurately reflect all models that wrote and reviewed the code and prose (e.g., `Claude Sonnet 5.6` wrote the code, tests and text; `Gemini 4 Neon` reviewed the code and prose, and `GPT-6.3 Astra` also reviewed the prose).
  3. Add `review-prose-gemini-neon.md` to `README.md` `## Files`, and ensure the published proof folder ships the scrubbed `live-qubes-4.3.2.log` matching that filename.

### B8. `issue-body.md:146`: Dangling `<CLIENT_PR>` / `<ADMIN_PR>` placeholders on initial issue filing
- **Evidence (`issue-body.md:146`):**
  > `The fix is split into QubesOS/qubes-core-admin-client#<CLIENT_PR> and QubesOS/qubes-core-admin#<ADMIN_PR>.`
- **Why this blocks:** `QubesOS/qubes-issues` is opened **before** either PR is opened (so both PRs can reference `Fixes QubesOS/qubes-issues#<ISSUE_NUM>`). Putting raw `#<CLIENT_PR>` / `#<ADMIN_PR>` placeholders in the initial issue draft invites publishing literal unresolved placeholders if not manually rewritten at filing time.
- **Required fix:** Write line 146 cleanly for initial filing without unresolved PR placeholders — e.g.:
  > `The fix spans QubesOS/qubes-core-admin-client and QubesOS/qubes-core-admin; companion pull requests will be linked here once opened.`
  Then edit the issue body in place (`PATCH`) once both PRs are opened (and once the proof folder commit yields the final `<PROOF_SHA>`) to fill in the exact `QubesOS/qubes-core-admin-client#N`, `QubesOS/qubes-core-admin#M`, and proof permalinks.

---

## Evaluation of `issue-body.md` Title (Prompt Item 9)

- In `prose/style-check.log`, the title tested was **99 characters before the tag** (~109 characters total) and produced:
  `WARN title: issue titles carry no component prefix; maintainers set the C: label`
- Although the 24 Dec standing rule permits naming the component/project in `QubesOS/qubes-issues` titles when it clarifies scope, a colon prefix (`backup-restore: ...`) both triggers the `style-check` warning and makes the title 99 characters long.
- **Recommendation (drop the colon prefix, keep `qvm-backup-restore` naturally, stay under 80 chars):**
  `qvm-backup-restore starts preloaded disposables before restore finishes [sec:mid]`
  - 71 characters before the tag (81 total).
  - Names the exact tool/component (`qvm-backup-restore`) up front, covers both normal and paranoid restore, and passes `style-check --kind issue --repo QubesOS/qubes-issues` with **0 failures, 0 warnings** (verified empirically).

---

## Non-Blocking Recommendations (`R1`–`R5`)

1. **R1 — Standard Qubes companion PR trailers (`pr-client-body.md:73`, `pr-admin-body.md:55`):** Replace `Paired with QubesOS/qubes-core-admin#<ADMIN_PR>` in `pr-client-body.md` with `Requires: https://github.com/QubesOS/qubes-core-admin/pull/<ADMIN_PR>` (matching `qubes-description-quality` D2.1 item 6, `qubes-core-admin-client.md`, and `review-r3-gemini-neon.md`), and in `pr-admin-body.md` use `Related to QubesOS/qubes-core-admin-client#<CLIENT_PR>` (or `For:` / `Related:` full URL).
2. **R2 — Include unit-test commands and fence language tags (`pr-client-body.md:62-68`, `pr-admin-body.md:46-50`, all files):** Add the exact 1-line command inside each `Unit tests` fold (`python3 -m unittest discover -s qubesadmin/tests/backup -p '*.py'` and `pytest -p no:cacheprovider -v qubes/tests/vm/mix/dvmtemplate.py`) per D2.1 item 5, and tag all plain-text code blocks with ```` ```text ````.
3. **R3 — Avoid invented "Pass 3" wording (`issue-body.md:92`, `pr-client-body.md:3`):** `qubesadmin/backup/restore.py` does not use "Pass 3" anywhere; both loops sit inside `_restore_vms_metadata()` (second loop restores properties/features; third loop restores `netvm` and `default_dispvm`). Saying "before `netvm` and the volume data are restored" (or naming the second and third loops of `_restore_vms_metadata()`) matches the code directly.
4. **R4 — KSM boilerplate in PR bodies (`pr-client-body.md:9`, `pr-admin-body.md:9`):** Keep `DOM0_KSM=0` in `README.md` (required for proof pages) and in `live-qubes-4.3.2.log`, and consider removing the `Kernel samepage merging was off in dom0 (DOM0_KSM=0), so memory accounting was not affected.` sentence from both PR bodies per `qubes-description-quality` D2.5 / D6 row 8 (neither PR makes a timing or memory-accounting claim).
5. **R5 — Trim/expand inline code ranges in `issue-body.md`:** Use `restore.py#L2150-L2168` (drops the trailing blank line 2169) and `dvmtemplate.py#L713-L723` (includes `def can_preload(self) -> bool:`).

---

## Verified Items (Passing Checks)

- **Six official `QubesOS/qubes-issues` headings:** Exact match in `issue-body.md` (`### Qubes OS release`, `### Brief summary`, `### Steps to reproduce`, `### Expected behavior`, `### Actual behavior`, `### Additional information`).
- **`### Brief summary`:** 3 short sentences, 60 words, leads directly with security grounds (attacker, control, boundary, precondition, what was shown).
- **Rule 7d (`@ben-grande`):** Verified via `git log -n 20 --format=%an` that recent upstream commits on `qubes/vm/mix/dvmtemplate.py` and `85-admin-backup-restore.policy` are authored by Ben Grande (and topic is preloaded disposables). `@ben-grande` is mentioned once in `issue-body.md:146` and 0 times in `pr-client-body.md`, `pr-admin-body.md`, and `README.md`.
- **Two-tier PR folds:** Both `pr-client-body.md` and `pr-admin-body.md` put `<details><summary><strong>Testing and verification</strong></summary>` (with blank line after `</summary>`) above plain trace folds, with zero headings or bold-label lists in visible prose.
- **Exact commit/tree SHAs and test counts:**
  - `repo-client`: base `e25f8150ed9631953c43d79fd1939bcd8ce3d510`, Commit 1 `67711d438012700ab08b11611c262c4800dc9d87`, Commit 2 `0181e37577c607c90dbce8634d307abb8cc90364`, `HEAD^{tree}` `30daf2fe65884a0ac094dac0bfc97a2a17095a8b` — all verified exact.
  - `repo-admin`: base `8e45f31d198d5e70a991e77ab38395ea60424ada`, Commit 1 `0921b300279b336c0a6b8f1cb85456c08b22d13a`, Commit 2 `ff2cc31cee1f920ae4b3cd33b6b570ddd995af31`, `HEAD^{tree}` `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab` — all verified exact.
  - Unit, lint, and type-check counts (`53 tests, OK (skipped=20)`, `3 failed and 1 errored` on base; `16 passed`, `2 failed and 14 passed` on base; `36` `dispvm`, `11` `backup`; `mypy` 0 errors in `dvmtemplate.py`, 3 pre-existing; `black -l80 --check`; `pylint` `10.00/10`) match `SUMMARY.md`, `review-r3-gemini-neon.md`, and `review-admin-r4-gemini-neon.md`.
  - Package versions (`Qubes OS 4.3.2`, `qubes-core-dom0-4.3.51-1.fc41.noarch`, `qubes-core-admin-client-4.3.35-1.fc41.noarch`, `python3-qubesadmin-4.3.35-1.fc41.noarch`) and rollback labels (`RPM_V_CLI=0`, `RPM_V_DOM0=0`, `TA_QUBES=0`, `TA_TMP=0`) match `live-qubes-4.3.2-clean.log`.
- **Exact inline code snippets:** All three snippets in `issue-body.md` (`restore.py#L2150-L2169`, `85-admin-backup-restore.policy#L17-L21`, `dvmtemplate.py#L714-L723`) match their cited commit blobs byte-for-byte.
- **Honest caveats:** All files disclose the dom0 file overlay without RPM rebuild, the lack of a full paranoid-mode `disp-backup-restore` workflow run, and that the pre-existing `DispVM.start()` / `QubesVM.cancel_start()` leak is out of scope.
- **No hostnames / internal tool names / `shape review`:** Zero occurrences of lab hostnames (`ovhvm1`, `aws*`, `perf*bm`, `e2e1`), internal tool/lane names, `shape review`, em dashes, or emojis across all four files (the only leak is `ta-r503-*` / `r503` documented in B4).
