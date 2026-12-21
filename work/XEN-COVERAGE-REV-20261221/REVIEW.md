VERDICT: changes

Review of `/srv/lanes/xenwave/orchestrator/coverage-review/xenwave_coverage.py` (written by Claude Opus 5.5) against the sandbox inputs, live lane files in `R = /srv/qubes-lab/runs/completion-20261212` on `aws`, verifier transcripts under `/srv/lanes/` on `aws2`, and synthetic edge-case runs under `/tmp`.

The collector ran once cleanly into `/tmp/xen-cov-rev-out` (`python3 -B`) and emitted 1,134 leads, 11 findings, 99 pending `needs-lab` leads, 1,043 spot checks (1,025 agree, 18 disagree), and 10 pending second passes. Manual spot-checks and code inspection found 9 blocking defects (including real live-data loss and miscounts today) and 6 non-blocking issues.

## Blocking points

### B1. Finished verifiers missing from `xenwave.queue` (`XV-001B`, `XV-PILOT-C`) have all verdicts silently dropped
- Lines: `xenwave_coverage.py:95-97, 122`
- Failing case (live on `aws`): `covers` is built strictly from `xenwave.queue`, and line 122 skips any verifier with `vlane not in covers`. On `aws`, `XV-001B` is `done: 14 leads verified, 6 needs-lab, 0 redo` (14 `VERIFY.md` verdicts + 5 `VARIANTS.md` verdicts `V-001B-01..05`, including 4 `confirmed-source` and 8 `needs-lab` queued in `XL-001`/`XL-002`), and `xenwave-secondpass.json` maps `"XV-001B": "XV-001C"`. Because `xenwave.queue` lists `XV-001` (blocked) and `XV-001C` (not done yet) rather than `XV-001B`, all 19 verdicts of `XV-001B` are dropped: all 14 leads of `XF44-0001..XF44-0010` show as `no verdict yet`, `V-001B-01..05` disappear completely (leaving `XL-001`/`XL-002` pointing to 2 missing variants and 6 `no verdict yet` leads), and 4 `confirmed-source` findings are lost. The same bug drops all 10 verdicts (9 finder leads + `V-PILOT-01`) of `XV-PILOT-C` (`done`, 0 Gemini turns on `aws2`), because `xenwave.queue` only lists blocked `XV-PILOT`.
- Proposed fix: When a `done` verifier `vlane` is absent from `covers`, resolve its finder list via `covers.get(replaced_by.get(vlane))` (which maps `XV-001B` to `XV-001C`'s exact finder list) and fallback prefix/pilot mapping (e.g. `XV-PILOT-C` -> `XV-PILOT`), or read covered lanes from the verifier's brief/lane metadata. Fail loudly or warn if any finished `XV-*` lane on `aws` still has no `covers` entry instead of silently discarding it.

### B2. A finished second pass does not replace its first pass's `V-...` variants (and double-counts spot checks)
- Lines: `xenwave_coverage.py:116-130, 165-171, 173-177`
- Failing case (all 10 groups in `xenwave-secondpass.json` have first-pass `V-*` variants, 34 total; reproduced synthetically in `/tmp`): Line 128 keys variant verdicts as `(first, lead)` expecting the second pass to overwrite the first pass. However, second-pass prompts instruct verifiers to name variants with the second-pass group ID (`V-001C-<nn>` in `/srv/lanes/XV-001C/out.jsonl`, `V-002B-<nn>` in `XV-002B`, `V-008S-<nn>` in `XV-008S`), whereas the first pass wrote `V-001B-<nn>`, `V-002-<nn>`, `V-008-<nn>`. Because the `lead` strings differ, `('XV-002', 'V-002-01')` is never overwritten by `('XV-002', 'V-002B-01')`. In a synthetic run where `XV-002` wrote `V-002-01: confirmed-source` and finished `XV-002B` wrote `V-002B-01: code-note`, both variants remained in `leads` and the superseded Gemini-contaminated `V-002-01` stayed in `summary['findings']`. If a second pass also omits a `VERIFY.md` lead, the stale first-pass verdict similarly survives. Lines 173-177 likewise sum `SPOTCHECK.tsv` from both `XV-002` and `XV-002B`, double-counting every group with a finished second pass.
- Proposed fix: Compute `superseded = {first for first, second in replaced_by.items() if data['verifiers'].get(second, {}).get('status', '').startswith('done')}` (handling multi-hop chains transitively) and skip `vlane in superseded` before processing both verdicts and `SPOTCHECK.tsv`. Drop the `(first, lead)` remapping so a finished second pass cleanly replaces the entire first pass.

### B3. `cross_family` defaults to `True` for any verifier missing from `xenwave-secondpass.json['models']`
- Lines: `xenwave_coverage.py:100, 129` (and `xenwave_prompts.py:183`)
- Failing case (live on `aws` and structural): Line 129 sets `'cross_family': gemini.get(vlane, 0) == 0`. Any verifier absent from `state['models']` defaults to `0` Gemini turns and is reported as cross-family. Today `XV-042` (14 verdicts) and `XV-043` (13 verdicts) are `done` and absent from `xenwave-secondpass.json['models']`, yet all 27 verdicts are marked `cross_family: true` without any model check (their `aws2` transcripts happen to have 0 Gemini turns today, by luck). Upcoming `XV-040`, `XV-044..XV-050`, and `XV-R01..XV-R04` have no `writer` flag in `xenwave.queue`, so any Gemini fallback in those lanes will be falsely reported as `cross_family: true` until `followups` runs. Moreover, `xenwave_prompts.py:183` explicitly excludes second passes (`lane not in state['second_pass'].values()`) from `state['models']`, so no second pass is ever verified, and an entry with `gemini=0, other=0` (missing transcript) would also evaluate to `True`. Also note `state['models']` can be stale after a resume (`XV-026` records `gemini: 38` in JSON vs `54` Gemini turns in `/srv/lanes/XV-026/`).
- Proposed fix: Fail closed when a verifier has no model record: require `vlane in state['models'] and counts['gemini'] == 0 and counts.get('other', 0) > 0` (setting `cross_family: None` and excluding it from `verdicts_cross_family` when unknown). Better yet, when `/srv/lanes/<vlane>/` exists locally on `aws2`, read the transcript model counts directly for every `done` verifier (including second passes), or warn/fail on any `done` verifier missing from `state['models']`.

### B4. `SPOTCHECK.tsv` aggregation counts blocked pilot rows, comment-preceded header rows, placeholder rows, and qualified `clean` rows as errors
- Lines: `xenwave_coverage.py:30-34, 66, 173-177`
- Failing case (live on `aws`): The script reports `sampled: 1043, agree: 1025, disagree: 18`, but 11 of the 18 disagreements and 12 of the 1,043 sampled rows are bogus:
  - `XV-PILOT-G` has `STATUS: blocked: ledger checks passed...` and 9 rows with `your verdict = 'not-reviewed'`; lines 173-177 do not check `status.startswith('done')`, adding 9 fake `disagree` rows.
  - `XV-004/SPOTCHECK.tsv` has two `#` comment lines before the header on line 3 (`lane\tfunction\treviewer verdict\tyour verdict\treason`); `rows()` only strips line 0 (`[1:]`), so line 3 is counted and `'reviewer verdict' != 'your verdict'` adds 1 fake `disagree`.
  - `XV-028/SPOTCHECK.tsv` has `clean` vs `clean (row text incomplete)` (reason explicitly says `Verdict unaffected`); exact string equality at line 177 adds 1 false `disagree`.
  - `XV-017/SPOTCHECK.tsv` lines 26-27 are placeholder rows `XF44-0161 | (no clean rows) | none | none`, adding 2 fake `sampled` and `agree` rows.
  - True counts over finished non-blocked verifiers are `sampled: 1031, agree: 1024, disagree: 7` (6 `clean -> lead` and 1 `unreachable -> lead` substitute row in `XV-042`).
- Proposed fix: Aggregate `SPOTCHECK.tsv` only from active, `done`, non-superseded verifiers. Filter out blank lines, `#` comment lines, and header rows (`row[0].strip().lower() == 'lane'` or `row[2].strip().lower() == 'reviewer verdict'`), skip placeholder rows where column 2 or 3 is `none` or `not-reviewed`, and compare leading verdict words `(col.strip().split() or [''])[0].lower()` just as `LEDGER.tsv` does at line 43.

### B5. Empty or unreadable remote directory `R` silently writes all-zero counts with exit code 0
- Lines: `xenwave_coverage.py:24-34, 46-52, 58-64, 71-77, 91-92`
- Failing case (reproduced synthetically in `/tmp`): Empty stdout or truncated JSON from `ssh` does fail loudly via `JSONDecodeError` (or `CalledProcessError` on non-zero `ssh` exit) before writing `coverage.json`/`coverage.md`. However, `COLLECT` never checks `os.path.isdir(R)` and swallows every `OSError` (including `EACCES`, `EIO`, `ESTALE`) across all file opens. If `/srv/qubes-lab` is unmounted, misconfigured, or unreadable on `aws`, `COLLECT` exits `0` with `{"finders": {}, "verifiers": {}, "labs": {}}`, and `main()` exits `0` after overwriting `coverage.json` and `coverage.md` with all-zero counts (`finder done: 0`, `verdicts: {}`, `findings: 0`). Similarly, an I/O or permission error on `STATUS` or `VERIFY.md` silently drops that lane's results.
- Proposed fix: In `COLLECT`, assert `os.path.isdir(R)` (failing non-zero if missing) and catch only `FileNotFoundError`, not broad `OSError`. In `main()`, validate that `data` is a dict with non-empty `finders` (and optionally sanity-check that a `done:` finder/verifier whose `STATUS` reports >0 leads/verdicts did not parse 0). Write `coverage.json` and `coverage.md` atomically via temp file + `os.replace` only after validation passes.

### B6. Unmatched verdicts silently dropped, conflicting duplicate verdicts in one file silently overwritten, and broken `XFC-` prefix calculation
- Lines: `xenwave_coverage.py:125-130, 154-171`
- Failing case (live duplicates + synthetic unmatched/conflict):
  - Five finished verifiers on `aws` repeat `VERDICT` lines in the same file (summary block + body: `XV-009` 15 leads, `XV-010` 3 variants, `XV-012` 16 leads, `XV-027` 16 leads, `XV-033` 1 lead). They happen to agree today, but line 129 silently overwrites `verdict[key]` (last write wins). In our synthetic test (`needs-lab` then `refuted` for `X44-0044-01` in `XV-005/VERIFY.md`), the conflict was silently collapsed to `refuted` with no error or warning.
  - Any `VERDICT` line whose lead is in no finder of `covers[vlane]` (wrong group prefix like `X44-9999-01`, matching chunk prefix with non-existent lead index like `X44-0044-99`, or a non-`V-` lead placed in `VARIANTS.md`) is stored in `verdict` at line 129 and silently dropped because neither the finder loop (line 154) nor the `V-` loop (line 166) emits it.
  - Line 126-127 computes `'X' + re.sub(r'-R\d*$', '', f)[2:4] + '-' + re.sub(r'-R\d*$', '', f)[5:9]`. For `XFC-0001`, that produces `'XC--001'` instead of `'C-0001'`. It also matches by prefix without a delimiter (`-` or `R-`) or lead-membership check.
- Proposed fix: Match `VERIFY.md` verdicts directly against the actual lead IDs declared in `{f: {l[0] for l in data['finders'].get(f, {}).get('leads', [])} for f in covers[vlane]}` (using a shared `chunk_id(finder_lane)` helper only as diagnostic fallback, handling `XFC-NNNN` -> `C-NNNN`). Record any unmatched verdict in `summary['unmatched_verdicts']` and warn/fail loudly. When the same `vlane` emits two `VERDICT` lines for the same lead with different verdict words, raise an error (or record in `summary['conflicting_verdicts']` and fail loudly).

### B7. Variant `where` and `summary` fields are blank or wrong because `VARIANTS.md` `## LEAD` headers are ignored
- Lines: `xenwave_coverage.py:57-64, 165-171, 206-209`
- Failing case (live on `aws`): Line 169 sets `'where': v['note'][:80]` and `'summary': '(variant found by the verifier)'`. In `VARIANTS.md`, `VERDICT V-xxx-nn: confirmed-source` carries no path/line; the path and summary live on the `## LEAD V-xxx-nn | <path>:<line> | <summary>` header (129 matching headers across 45 `VARIANTS.md` files on `aws`). As a result, 98 of 123 variants in `coverage.json` (including `V-003-01` in `coverage.md`'s Findings table, actual location `xen/common/sched/credit2.c:2664`) have an empty `where` string, and the remaining 25 put duplicate references or parenthetical notes (e.g. `"upstream f294e3abe4..."`, `"(not built for Qubes: ...)"`) into `where`.
- Proposed fix: Parse `## LEAD (\S+) \| ([^|]+?) \| (.*)` lines from `VARIANTS.md` in `COLLECT` (same regex as `FINDINGS.md` at line 48) into a per-verifier dict, and populate `where` and `summary` from it at line 169.

### B8. Lab-result lookup ignores lab `STATUS`, hardcodes 3-digit `XL-NNN` filenames, uses unsorted glob order, and attaches labs without verifier checks
- Lines: `xenwave_coverage.py:68-78, 102-107, 158-161, 167-168`
- Failing case (live + synthetic):
  - Lines 161 and 168 read `data['labs'][lab]['results']` without checking `data['labs'][lab]['status']`. In a synthetic test, an unfinished lab lane (`XL-003` with `STATUS == ''`) containing a draft `LAB X44-0011-02: reproduced` line promoted the lead into `summary['findings']`. Also, `XL-*.prompt.md` specifies `HARDWARE-NEEDED <lead id>: ...` with `STATUS: blocked: hardware <platform>` when hardware is missing, which `COLLECT` does not parse, and line 161 silently uses first-match (`next`) if a `LAB.md` has duplicate `LAB` lines.
  - Line 103 uses unsorted `glob('XL-[0-9][0-9][0-9].prompt.md')` and `path.name[:6]`. Any suffixed retry (`XL-001B`, mirroring `XV-001B`) or 4-digit lane (`XL-1000`) is missed or truncated, and two lab prompts for the same lead resolve in nondeterministic filesystem order.
  - Line 167 (for `V-` variants) skips the `k[0] == v['verifier']` preference used at line 158. Meanwhile, line 160's fallback across verifiers attaches `XL-001`/`XL-002` to `X44-0003-01..X44-0005-04` even when `v.get('verifier') is None` (`no verdict yet`), and would also mis-attach an original finder's lab lane to a redo finder if the redo finder omitted `R` from its lead ID.
- Proposed fix: Iterate `sorted((HERE / 'briefs').glob('XL-*.prompt.md'))` and extract the lane name via `path.name.removesuffix('.prompt.md')`. Ignore `LAB.md` entries when `status == ''` (running); accept results only when `status.startswith(('done', 'blocked'))`, parse `HARDWARE-NEEDED` lines if needed, and check for conflicting duplicate `LAB` lines. Apply the same verifier-scoped lookup (accepting the active verifier or its `replaced_by` predecessor) to both finder leads and `V-` variants, and don't attach a lab lane when `v.get('verifier') is None`.

### B9. Redo finder ledgers never replace superseded finder ledgers in `functions`, and unfinished finders' partial leads enter `leads`
- Lines: `xenwave_coverage.py:142-155`
- Failing case (reproduced synthetically in `/tmp`):
  - Lines 150-151 count a finished `XF...-R*` redo lane under `per_class[key]['redone']`, but lines 143-147 still sum only the original `finder`'s `LEDGER.tsv` into `functions[key]`. With `XF44-0044` (`29 clean, 1 lead`) and finished `XF44-0044-R` (`28 clean, 2 lead`), `functions['r44 G']` stayed on the old `29 clean, 1 lead` counts. If an original finder never finished while `-R` did, `finder done` would also stay `0`.
  - Line 154 loops over all `data['finders'].items()` without checking `info['status'].startswith('done')`. A running finder (`XF43-0099`, `status == ''`) is correctly shown as not done in `per_class`, yet any partial `## LEAD` lines already written to its `FINDINGS.md` enter `leads` and inflate `verdicts['no verdict yet']`.
- Proposed fix: For each chunk, choose the latest finished lane among `[finder] + done_redos` (ordered by redo round number) when populating `finder done` and `functions[key]`. In the `leads` loop at line 154, skip finders whose `status` does not start with `'done'` so `per_class` and `leads` agree on completion state.

## Non-blocking points

### N1. `ledger written in one go` uses stale `xenwave-onego.tsv` while `COLLECT` fetches unused `REDO.tsv`
- Lines: `xenwave_coverage.py:67, 101, 148-149`
- Failing case (live on `aws`): `xenwave-onego.tsv` lists 65 finders, but finished `XV-042` and `XV-043` on `aws` record 19 additional one-go finders in `REDO.tsv` (4 in `r43 D0`, 15 in `r44 BOOT`; 84 total on `aws`). Line 67 collects `redo` (truncated to `r[:2]`, dropping `r[2]` needed by `xwp.ONE_GO_RE`) and never uses it.
- Proposed fix: Collect `r[:3]` from `REDO.tsv` and derive `one_go` live from active `done` verifiers via `xwp.ONE_GO_RE` (or remove the unused `redo` collection if `xenwave-onego.tsv` is intentionally authoritative after `followups`).

### N2. Calibration leads (`XFC-0001..0003`, 9 leads) permanently inflate `verdicts['no verdict yet']`
- Lines: `xenwave_coverage.py:154-164, 182`
- Failing case (live on `aws`): Calibration chunks are scored by `XFC-SCORE-20261220` (`xenwave_prompts.py:40`), never by an `XV-*` verifier, yet their 9 leads (`C-0001-*`, `C-0002-*`, `C-0003-*`) appear in `leads` as `no verdict yet` (9 of the 117).
- Proposed fix: Exclude `calib` leads from the wave's `verdicts` / `no verdict yet` totals (or emit them under a separate `calibration_leads` key).

### N3. Nondeterministic output order in `coverage.json` and `coverage.md`
- Lines: `xenwave_coverage.py:36, 54, 68, 154, 165`
- Failing case: `glob.glob()` in `COLLECT` returns entries in filesystem order, so `leads` and the `Findings` table in `coverage.md` shuffle across runs/hosts.
- Proposed fix: Use `sorted(glob.glob(...))` in `COLLECT` and sort `leads` and `summary['findings']` deterministically (e.g. by `(lead, finder or '')`).

### N4. `coverage.md` omits `second_passes_pending` and does not escape Markdown table cells
- Lines: `xenwave_coverage.py:191-210`
- Failing case: `second_passes_pending` (10 groups) appears in `coverage.json` and stdout, but is absent from `coverage.md`. Also, `table()` joins cells directly with `' | '`; any pipe `|` or newline in `where` or `lead` breaks table columns.
- Proposed fix: Render `second_passes_pending` in `coverage.md` when non-empty, and escape `|` and newlines in `table()`.

### N5. Minor parser and resource hygiene in `COLLECT` and `main`
- Lines: `xenwave_coverage.py:27, 32, 47, 54, 59, 68, 72, 93-94, 116-117`
- Failing case: `COLLECT` opens ~2,000 files without `with` context managers; `XV-*` and `XL-*` globs have no name regex (unlike `XF*`, letting non-standard dirs like `XV-PILOT-G` enter `data['verifiers']`); `chunks` at line 93-94 would raise `IndexError` on a trailing blank line in `xenwave-chunks.tsv`; and `second_passes_last` returns a bool, which cannot order a 3-pass chain (`A -> B -> C`, moot once B2 skips superseded passes).
- Proposed fix: Use `with open(...)` in `COLLECT`, filter `XV-*`/`XL-*` directory names (or restrict to known/active lanes), guard empty rows in `xenwave-chunks.tsv`, and adopt B2's superseded-set skip.

### N6. Variant `tree` and `class` are always `'?'`
- Lines: `xenwave_coverage.py:170`
- Failing case (live on `aws`): Every variant row in `coverage.json` and `coverage.md` (`V-003-01`, etc.) shows `tree = '?'` even when every finder in `covers[vlane]` belongs to a single tree (e.g. `XV-003` covers only `r44 G`).
- Proposed fix: If all finders in `covers[vlane]` share one `tree` (or `class`), populate it from `covers[vlane]` and fall back to `'?'` only for mixed groups.

## Checklist summary (CHECK 3)

1. Second pass replacement and pending preservation: **Fails (B1, B2).** While pending, `XV-002`'s verdicts stay, but `XV-001B`'s 19 verdicts are dropped (`XV-001B not in covers`). Once a second pass finishes, its `VERIFY.md` verdicts overwrite matching `(finder, lead)` keys, but the first pass's `V-*` variants (`V-002-01` etc.) are never replaced by `V-002B-*` and stay in `leads`/`findings`, and `SPOTCHECK.tsv` is double-counted.
2. Variant (`V-...`) counting and attribution: **Partially fails (B1, B2, B7).** Without a second pass, duplicate `VERDICT V-...` lines in one file (`XV-010/VARIANTS.md`) deduplicate to one entry attributed to the right verifier, but `V-001B-*` and `V-PILOT-01` are dropped (B1), second passes keep superseded first-pass variants (B2), and `where`/`summary` are blank or wrong (B7).
3. Redo lane attribution: **Partially passes, with gaps (B6, B9).** When a redo verifier `XV-R01` covers `XF44-0044-R`, `X44-0044R-01` maps to `('XF44-0044-R', 'X44-0044R-01')` rather than `XF44-0044`. However, prefix matching without lead-membership checks can misbind if an original/redo share a group or a calibration redo `XFC-NNNN-R` runs (`XC--001`, B6), `functions` keeps the superseded finder's ledger (B9), and partial leads from a running redo finder leak into `leads` (B9).
4. Cross-family marking: **Fails (B3).** Verifiers in `xenwave-secondpass.json['models']` with `gemini > 0` (`XV-002`, `XV-007`, etc.) are correctly marked `cross_family: false`, but any verifier missing from `state['models']` (`XV-042`, `XV-043`, all second passes, upcoming `XV-040`/`XV-044..050`/`XV-R*`) silently defaults to `gemini = 0` (`cross_family: true`).
5. Unmatched verdict lines and duplicate verdicts in one file: **Fails (B6).** Unmatched verdict lines (not in any finder of `covers[vlane]`) are silently dropped; duplicate `VERDICT` lines for one lead in one file silently keep the last write even if they conflict.
6. Lab-result lookup: **Fails (B1, B8).** No lab lane has finished on `aws` yet (`XL-001` and `XL-003` have only `NOTES.md`, `logs/`, `scripts/`). On current pending data, `XL-003` matches all 3 leads (`X44-0011-02`, `X44-0020-01`, `V-002-01`), but `XL-001`/`XL-002` drop `V-001B-04`/`V-001B-03` and attach to `no verdict yet` leads (B1), and the lookup ignores lab `STATUS` (draft `LAB.md` counts as final), ignores `HARDWARE-NEEDED`, hardcodes 3-digit `XL-NNN` names, and uses unsorted glob order (B8).
7. Per-class chunk tables, data-only chunks, and running finders: **Mostly passes, with gaps (B9, N1).** All 508 chunks in `xenwave-chunks.tsv` are counted once (`3+18+16+84+70+52+265 = 508`), all 11 `DATA_ONLY` chunks (`10` in `r44 BOOT`, `1` in `r43 BOOT`) are counted and marked `data only, not reviewed`, and running finders (`XF43-0099`, `XF43-0110`, `XF43-0112`, `XF43-0115`, `XF43-0116`) are correctly excluded from `finder done` and `functions`. Gaps: `functions` ignores finished redo ledgers (B9), partial leads from running finders enter `leads` (B9), and `ledger written in one go` misses 19 finders from `XV-042`/`XV-043` (N1).
8. Fail loudly on truncated or empty remote report: **Partially fails (B5).** Empty stdout or truncated JSON fails loudly via `JSONDecodeError` (and non-zero `ssh` exit via `CalledProcessError`) before writing outputs, but a missing/unmounted `R` directory or remote `OSError` returns valid empty JSON with exit `0` and silently overwrites `coverage.json`/`coverage.md` with all-zero counts.

## Manual spot-checks (CHECK 2)

- **Normal finders (`XF44-0159`, `XF44-0021`, plus running `XF43-0099`):**
  - `XF44-0159`: `STATUS` says `done: 36 functions, 7 leads`; `LEDGER.tsv` has 36 rows (`11 clean, 7 lead, 18 unreachable`); `FINDINGS.md` has 7 `## LEAD` entries. All 7 appear in `coverage.json` with matching `where`/`summary`, `tree='r44'`, `class='G'`, and `XV-017` verdicts (`2 confirmed-source, 4 refuted, 1 code-note`, `cross_family=True`).
  - `XF44-0021`: `STATUS` says `done: 51 functions, 2 leads`; `LEDGER.tsv` has 51 rows (`26 clean, 2 lead, 23 unreachable`); both leads match `XV-003` (`1 code-note, 1 confirmed-source`).
  - `XF43-0099`: `STATUS` absent, `LEDGER.tsv` header-only (0 rows). Counted in `r43 BOOT` `chunks` (18) and excluded from `finder done` (11 at run time; 12 one minute later in the raw snapshot as another `r43 BOOT` finder finished).
- **Redo finder (`XF44-0044-R`, plus `XF44-0045-R`, `XF44-0053-R`, `XF44-0117-R`, `XF43-0010-R`):**
  - None of the 5 redo finder dirs on `aws` has finished yet (`R/XF44-0044-R/` exists and is empty; no `STATUS`, `LEDGER.tsv`, or `FINDINGS.md`), so `redone = 0` matches current disk state. Original `XF44-0044` (`done: 30 functions, 11 leads`) has all 11 leads attributed to `XF44-0044` with `XV-005` verdicts. Post-completion redo behavior was verified synthetically (see B6, B9).
- **Verifiers with variants (`XV-003`, `XV-017`):**
  - `XV-003`: `done: 15 leads verified, 0 needs-lab, 0 redo`; `VERIFY.md` has 15 verdicts, `VARIANTS.md` has 5 (`V-003-01..05`), `SPOTCHECK.tsv` has 22 rows (all agree). All 20 leads appear in `coverage.json` attributed to `XV-003` (`cross_family=True`), except `V-003-01` (`confirmed-source`) has blank `where` instead of `xen/common/sched/credit2.c:2664` (B7).
  - `XV-017`: `done: 43 leads verified, 7 needs-lab, 1 redo`; `VERIFY.md` has 43 verdicts, `VARIANTS.md` has 10 (`V-017-01..10`); all 53 appear under `XV-017`, except `SPOTCHECK.tsv` lines 26-27 (`none`/`none` placeholders) inflated `sampled` and `agree` by 2 (B4).
- **Verifiers with a second pass (`XV-002`/`XV-002B` and `XV-001B`/`XV-001C`):**
  - None of the 10 second passes has finished yet (`XV-001C`, `XV-002B`, `XV-015S` dirs exist and are empty; the other 7 dirs do not exist on `aws` yet).
  - `XV-002`: `done: 22 leads verified, 2 needs-lab, 0 redo` (22 `VERIFY.md` + 3 `VARIANTS.md`, 66 Gemini turns). All 25 verdicts stay in `coverage.json` with `cross_family=False`, and `XV-002` is listed in `second_passes_pending`. Synthetic completion of `XV-002B` reproduced the variant-leak and spotcheck double-counting bugs (B2).
  - `XV-001B`: `done: 14 leads verified, 6 needs-lab, 0 redo` (14 `VERIFY.md` + 5 `VARIANTS.md`, 44 Gemini turns; `XV-001C` unfinished). All 19 verdicts were dropped because `XV-001B not in covers` (B1).
- **Lab lanes (`XL-001`, `XL-003`):**
  - No lab lane has finished yet on `aws` (`XL-001` and `XL-003` contain only `NOTES.md`, `logs/`, `scripts/`; no `LAB.md` or `STATUS`; the other 39 queued `XL-*` lanes have no directory on `aws` yet).
  - `XL-003` (`X44-0011-02`, `X44-0020-01`, `V-002-01` from `XV-002`): all 3 carry `lab_lane='XL-003'`, `lab=None` (`pending`).
  - `XL-001` (`X44-0003-01`, `X44-0003-02`, `X44-0004-01`, `V-001B-04` from `XV-001B`): the 3 finder leads carry `lab_lane='XL-001'` despite `verdict='no verdict yet'`, while `V-001B-04` is missing from `coverage.json` entirely (B1, B8).
