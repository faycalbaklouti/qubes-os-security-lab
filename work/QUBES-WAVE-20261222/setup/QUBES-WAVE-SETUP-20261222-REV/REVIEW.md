# Phase 1 engineering review, 22 December 2026

Changes are needed. The chunk files account for every row the extractors wrote, but those rows don't represent every definition. The ledger checker can also report success on empty input.

I checked the local snapshot in `/srv/lanes/qubeswave` on `aws2`, boot ID `e8ad5338-df7d-4ce8-b79d-67546ebeb636`. The setup was read-only. I used no SSH, subagents, public posts or pushes. I checked the answer key's mode with `stat` only.

This review covers data integrity, parsing, unit tests and local search. It does not certify the automated vulnerability-finder workflow. For the runner I checked input schemas and metadata only, not finder prompt behavior, worker detection, dispatch, subprocess handling or retries. I launched no workers.

## Trees and release differences

All 27 unique manifest entries matched `git rev-parse HEAD` and `git branch --show-current`: 14 `r44/main`, 11 `r43/release4.3` and both `ref` clones on `main`. `git --no-optional-locks status --porcelain -uall` was empty in every checkout, including after the checks. This establishes the pinned snapshots, not upstream freshness.

I compared `git ls-tree -rz HEAD` entries by repository and path in all 11 pairs. Of 1,447 shared paths, 1,191 matched and 256 changed content. No shared path changed mode. Another 19 paths were release-only and 70 main-only. These totals include tests, documentation and other files outside the source inventory.

`r43-delta.tsv` is a release-side source comparison, not a two-way Git diff. Of 573 release-side regular files matching the source extension or interpreter rules, 169 are exclusions, including ten release-only test paths. All 404 remaining paths occur once with correct source line counts:

| Comparison | Files | Marked for separate inventory |
|---|---:|---:|
| Same Git object | 294 | 0 |
| Only a blank line at `qubes-core-agent-linux/qubes-rpc/qubes-open:27` | 1 | 0 |
| Other content change | 103 | 103 |
| Release only | 6 | 6 |

The 109 marked paths equal the `R43D` set. I found no material release-side omission under the stated exclusions. Eight eligible main-only additions appear in `r44` scope, not in this table. If the table must describe both directions, it is incomplete by design.

Five changed and five unchanged spot checks, using the first ten hex digits of SHA-256 on checkout bytes. I also compared the changed text.

| Repository | Changed path | Release / main | Unchanged path | Both |
|---|---|---|---|---|
| qubes-gui-daemon | `qubesguidaemon/mic.py` | `ce590b1739` / `36107e6e54` | `include/error.h` | `95945f8fcd` |
| qubes-core-qrexec | `libqrexec/open_logger.c` | `2bc7e80843` / `3e6a06f172` | `libqrexec/replace.c` | `04bcdb946c` |
| qubes-linux-utils | `qrexec-lib/libqubes-rpc-filecopy.h` | `e64b274d92` / `3852acd444` | `dracut/full-modules/mount_modules.sh` | `f93521835b` |
| qubes-core-admin | `qubes/tools/qubes_create.py` | `4af62cc8e8` / `673a202058` | `qubes/qmemman/__init__.py` | `cfbf7bfde1` |
| qubes-core-agent-linux | `vm-systemd/mount-dirs.sh` | `3cb38e6738` / `306169848f` | `vm-systemd/network-proxy-setup.sh` | `5648a5969b` |

`scripts/build_wave.py:189-202,906-908` strips indentation, collapses whitespace inside literals and drops C lines starting with `*`, including `*p = 1;`. The two numeric diff columns count distinct normalized lines, not edit counts. These are limitations for future snapshots, not evidence of another skipped change here.

## Extraction and scope

I compared the complete `r44` files below with their per-file TSVs. All 46 rows had exact endpoints, counting decorators as the start. The scripts were read, not executed.

| Source | Rows | Examples checked |
|---|---:|---|
| `qubes-gui-daemon/gui-common/double-buffer.c` | 5 | `double_buffer_init` 35–43, `double_buffer_substract` 96–119 |
| `qubes-core-qrexec/libqrexec/log.c` | 4 | static `log_time` 36–52, attributed static `qrexec_logv` 54–73 |
| `qubes-linux-utils/qrexec-lib/ioall.c` | 6 | static `perror_wrapper` 29–34, `copy_fd_all` 97–117 |
| `qubes-core-admin/qubes/qmemman/client.py` | 7 | `QMemmanClient._send` 28–36, `close` 53–55 |
| `qubes-desktop-linux-common/qubesappmenusext/__init__.py` | 21 | Both `provides_network_setter` definitions, 166–172 and 184–193 |
| `qubes-core-agent-linux/qubes-rpc/qvm-run-vm` | 2 | `print_usage` 24–42, `<script-main>` 45–82 |
| `qubes-core-agent-linux/qubes-rpc/qubes.GetDate` | 1 | `<script-main>` 20–24 |

An independent `ast.walk` over all 190 included Python files found 4,010 `def` or `async def` nodes. Matching by short name, earliest decorator or definition line, and end line gave 3,948 exact rows and no extras. The other 62 definitions in 35 tree/file pairs are nested (41 on `r44`, 21 on `r43`). All 62 lie within an inventoried enclosing function. For example, `handle_exception` at 432–436 in `qubes-gui-daemon/window-icon-updater/icon-receiver` lies inside `main` at 414–445. No source line is lost there, but the separate definition is missing.

The Python module-block rule at `build_wave.py:274-281` selects runs over 15 executable lines or one largest run, not every statement outside definitions. The C parser skips strings and comments and tracks brace depth across conditional branches. Its deliberate header cutoff at line 525 omits functions of five lines or fewer as separate rows. Rechecking included headers with the cutoff off found no additional short definition using that parser. This is not an independent compiler check of all C files.

I reviewed all 195 `NB` paths (77,849 lines), checked source indicators and inspected ambiguous helpers and their uses. There are 126 test/fixture/fuzz-directory entries, 33 packaging candidates, six CI files, five documentation helpers, two `contrib` development tools and 23 other test/build files. The socket helpers are imported by socket tests. The local SMTP server uses the Evolution test port. I found no production daemon or RPC handler among the exclusions. One packaging candidate runs at boot, as detailed below. This is a classification review, not a build of every package.

## Chunk accounting

I read the 545 inventory files and 307 chunk files from disk, comparing multisets keyed by tree, class, path, name, start, end and language. No inventory or chunk file was missing or orphaned. Counts, function lengths and containment in the declared spans matched. Every nonempty source line was in a scheduled span.

| Class | Inventory rows | Chunks | Largest span total | Missing / duplicate / extra |
|---|---:|---:|---:|---|
| G | 3,066 | 171 | 899 | 0 / 0 / 0 |
| R43D | 2,136 | 99 | 900 | 0 / 0 / 0 |
| S | 310 | 37 | 844 | 0 / 0 / 0 |

Seven empty `__init__.py` files produce reversed `1-0` spans, for example in `Q44-G-0020`. They add zero rows and zero lines. Omit them from the range display or explicitly mark them empty. This is separate from the definition-count problem.

## Ledger

From the review directory, with `Q=/srv/lanes/qubeswave`:

```sh
PYTHONDONTWRITEBYTECODE=1 TMPDIR="$PWD/tmp" "$Q/venv/bin/pytest" -p no:cacheprovider -q "$Q/test_ledger_check.py"
# 32 passed in 0.26s
```

I called `ledger_check.main` with in-memory TSV streams. Only file reads were substituted. The fixture had `alpha.py:format` and `beta.py:format` both at 10–20, `<script-main>` at 1–5 and `<module-top>` at 1–7.

| Input | Exit | Result |
|---|---:|---|
| Four qualified or unique rows, including 13–17 for 10–20 | 0 | `OK sample rows=4` |
| Repeat first row | 1 | `FAIL sample missing=0 extra=1 bad=0` |
| Bare tied name, four-line drift on another row and `TODO` checks | 1 | `FAIL sample missing=1 extra=0 bad=4` |
| Change only script start to `-2` | 0 | Incorrect `OK sample rows=4` |
| Empty ledger with header-only or zero-byte chunk | 0 | Incorrect `OK sample rows=0` in both cases |
| Append a one-cell line `function` | 0 | Incorrect `OK sample rows=4` |

Exact path qualification preserves colons in names. The nearest-range rule rejects ties across files; same-file ties take the first candidate. The supplied tests cover close definitions, literal placeholders and the conditional `built=yes` check. The actual detail schema has no `built` column, so the latter check cannot establish build status here.

## Local index

The raw counts **do not match one-to-one**. This is expected: `qubesidx.py:85-94,104-119` maps each record through `vector` before ranking. The 5,669 window rows cover exactly the 5,512 inventory keys. They reference every ID from 0 through 4,064, with 1,604 IDs reused. Each shared ID mapped to a single distinct path, function name and window text. Both counts match `index/meta.json`.

The matrix is `4065 × 1024` float16. I found zero NaNs, infinities, zero norms, invalid IDs or unused vectors. Norms computed in float32 ranged from 0.9997709 to 1.0002093.

I ran `venv/bin/python qubesidx.py query --tree r44 -k 5` separately for each text below, with offline mode enabled. All three exited 0. Results are in rank order, with the first score shown.

| Query | Top five |
|---|---|
| `update application menus when a virtual machine starts` | `AppmenusExtension.update_appmenus` (0.7815), `on_feature_set_appmenus_dispvm`, `qubes.UpdateAppMenusFor:<script-main>`, `appmenus_update`, `appmenus_init` |
| `format and print a timestamp in log messages` | `log_time` (0.7568), `pacat_log`, `timestamp_to_revision`, `Formatter.__init__`, `gettime` |
| `request memory from the memory manager over a socket` | `QMemmanClient.request_mem` (0.7671), `QubesVM.send_qmemman`, `QubesVM.request_mem`, `QMemmanClient.claim_mem`, `QMemmanClient.__init__` |

The first results match the code read in the desktop, qrexec and admin samples. The logging results span four repositories, but ranks three and five relate to time more than logging. This is a smoke test, not a retrieval accuracy estimate.

## History and calibration data

`history.tsv` has 635 unique IDs, five fields per physical row and no blank fields. All reference paths exist after removing the submission state suffix. There are 132 secpack entries and 503 tracker entries (119 advisories, 48 audits, 336 submissions). All submission IDs appear in the reference table. The terms column uses `-` for 372 rows, so it isn't populated with useful terms everywhere.

`ledger_check.load_chunk` returned the same rows from the normal fallback and the explicit calibration base. All 78 path/name/range identities are unique within their chunks and within source bounds.

| Chunk | Rows | Declared lines | Sum of per-file function envelopes |
|---|---:|---:|---:|
| QC-01 | 18 | 669 | 667 |
| QC-02 | 51 | 877 | 877 |
| QC-03 | 9 | 472 | 426 |

Both summary tables use `chunk_id, tree, class, files_and_line_ranges, functions, lines, priority`. Detail files use `path, function, start, end, lines, lang, repo`. `qubeswave_run.py:49-65` recognizes the detail fields. Its min/max calculation measures function envelopes, not declared file spans. QC-01 omits a blank line and a modeline from this calculation; QC-03 omits shebangs, comments and blanks. The stored class/priority are `G` / `CAL calibration`, not the derived `CALIB` / `C00 calib`. These are metadata differences, not missing functions.

I found five read-only (`0444`) source files and four TSVs, no symlinks, hidden files or Git metadata. Scanning all nine files found no explicit answer key, ground-truth labels, advisory IDs or commit references. The two generic comment hits were a pylint setting and a D-Bus TODO outside QC-02's declared slice. The external key was mode `0600`. I did not read it, so this is a check for visible leakage, not a comparison with the answers.

## Required corrections

1. Reject empty reference chunks and invalid ledger coordinates. `ledger_check.py:84-97,122-126,142-187` treats an empty expected set as success and checks distance without enforcing one-based lines. Require a readable schema, at least one expected row and positive ordered coordinates. At lines 108–111, don't discard a lone `function` as a header. Add regression cases for the false passes above.
2. Reconcile the Python inventory with the claim of a row for every definition. `scripts/build_wave.py:215-235` stops at a function body. Account separately for the 62 nested definitions and distinguish their identities from the enclosing rows. Do not count those lines twice when reporting source size.
3. Correct the blanket packaging exclusion at `scripts/build_wave.py:78-87`. `qubes-linux-utils/archlinux/PKGBUILD.in:61-64` installs `PKGBUILD-initcpio-hook.sh` as `/usr/lib/initcpio/hooks/qubes`. Its `run_earlyhook` at 3–10 runs two helpers at boot. Distinguish that runtime script from the build-time install script.
4. Fix the shell range parser at `scripts/build_wave.py:537-650`. Two `bash -n`-valid synthetic cases fail: `f() { echo ok; }` followed by `f` yields only `<script-main>`. A four-line script with `a() {`, ` echo ${x#y}`, `}`, `echo ok` yields only `a` at 1–4. The `#` truncates the expansion, unbalancing the brace count. Expect `a` at 1–3 and `<script-main>` at 4. These are parser regressions demonstrated on fixtures, not failures of the two sampled RPC files.

VERDICT: changes
