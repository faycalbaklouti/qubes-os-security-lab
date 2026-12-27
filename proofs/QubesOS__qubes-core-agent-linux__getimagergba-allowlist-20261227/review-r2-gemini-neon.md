# Independent Cross-Family Code & Shape Review (Round 2) — W2-2-03 (`qubes.GetImageRGBA` coder allowlist)

- **Reviewer:** Gemini 4 Neon (independent cross-family review of Claude Sonnet 5.6 round-2 revision)
- **Target repo:** `/tmp/deep-races-20261227/fix-w2-2-03-getimagergba/repo` (`QubesOS/qubes-core-agent-linux`, read-only verified; all checks run in a fresh `/tmp` scratch clone)
- **Branch:** `fix/getimagergba-allowlist`
- **Base (`origin/main`):** `b7b82087aaf33042bae818978a7606c12079c11d`
- **Reviewed Commit 1:** `9f84fdfb6622d21e30757c6623a88034237f3819` (`qubes.GetImageRGBA: allow only safe image coders`, tree `4af714dbf23ade315fb25699b1e255246b94a5f7`)
- **Reviewed `HEAD` (Commit 2):** `0d990f738dc5fae4a288e853ce1fd7e1a0343d20` (`qubesagent/test_getimgrgba: test image coder allowlist`)
- **Reviewed `HEAD^{tree}`:** `528f296682f0321fcc481390be597f594d709e11`
- **Environment verified on:** GraphicsMagick `1.3.42 2023-09-23 Q16`, `rsvg-convert 2.58.0`, POSIX `/bin/sh` (`dash`), `shellcheck 0.9.0`, `unittest`, `pytest 7.4.4`, `black 26.12.0`, `pylint 4.2.1`, `strace`, `style-check`
- **Shape review verdict (C5.5):** **`ship`** (for exact tree `528f296682f0321fcc481390be597f594d709e11`)
- **Overall verdict:** **`SHIP`**

---

## Summary

All three Round-1 security blockers (**S1**, **S2**, **S3**), all four functional regressions (**R1**–**R4**), temp-file leaks (**D1**), `.svgz` handling (**D2**), commit-message inaccuracies (**D3**–**D4**), and Round-1 shape issues (`fmt=all` sentinel, cosmetic bracing, test deduplication) are resolved cleanly. Independent adversarial probing against real `/usr/bin/gm` 1.3.42 and `/usr/bin/rsvg-convert` 2.58.0 found no remaining bypasses, delegate executions, sibling-file disclosures, or caller regressions. The strict 2-commit split, `git am` replay onto `b7b82087aaf3`, 3-arm tests, `shellcheck`, and `style-check` gates all pass with 0 FAIL.

---

## 1. Round-1 Security Blockers & Adversarial Re-Verification

### 1.1 S1 — `xbm:-` Parser-Differential Polyglots & Full Coder Matrix: **FIXED**
`gm convert` now receives `"${m}:${filename}"` (and `"PNG:${tmpfile2}"` after `rsvg-convert`), preventing magic re-sniffing after `gm identify`.

Verified empirically against real `/usr/bin/gm` 1.3.42 with stub delegate binaries (`gs`, `html2ps`, `dcraw`, `dvips`, `fig2dev`, `wmf2eps`, `ralcgm`, `hp2xx`, `uncompress`, `gzip`, `bzip2`, `lpr`) on `PATH`:
- `xbm:-` + short-bits SVG polyglot referencing `/abs/path/secret.png` (`#00ff00`): `rc=1` (`gm convert: Improper image header`), `green_leak=False`, `delegates_ran=[]`.
- `xbm:-` + valid-20-byte-bits SVG polyglot (`<!--` comment wrapper) and valid XBM followed by `<svg>`: `rc=1`, `green_leak=False`, `delegates_ran=[]`.
- `xbm:-` + PostScript (`%!PS-Adobe-3.0`) polyglot: `rc=0` (decoded strictly as 2x2 monochrome XBM, 20 bytes total), `delegates_ran=[]` (`gs` never executed).
- `xbm:-` + PDF (`%PDF-1.4`) and HTML (`<html>`) polyglots: `rc=1`, `delegates_ran=[]`.
- `xpm:-` + SVG polyglot: `rc=0`, decoded strictly as 2x2 black XPM (`000000ff` pixels only), zero pixels from SVG `<image>`.
- **Full 18-coder x 9-payload matrix (162 combinations):** every allowlisted coder (`png`, `jpg`, `jpeg`, `gif`, `bmp`, `tif`, `tiff`, `webp`, `ico`, `xpm`, `svg`, `svgz`, `pnm`, `pam`, `ppm`, `pgm`, `pbm`, `xbm`) tested against `msl_xml`, `msl_noxml`, `mvg`, `svg_ext`, `ps`, `pdf`, `html`, `gz_msl`, and `gz_svg_ext`: **0 anomalies, 0 file writes, 0 pixel leaks, 0 delegates spawned**.
- **Disallowed coders, flags, relative paths, and dangerous existing absolute paths:** all 43 malformed/disallowed inputs (`msl:-`, `mvg:-`, `gray:-`, `rgba:-`, `rgb:-`, `cmyk:-`, `txt:-`, `label:-`, `caption:-`, `ephemeral:-`, `vid:-`, `mpc:-`, `xc:-`, `ps:-`, `eps:-`, `pdf:-`, `tile:-`, `pango:-`, `fd:-`, `info:-`, `histogram:-`, `http://...:-`, `file://...:-`, `png[0]:-`, `png:foo`, `png:msl:-`, `msl:png:-`, `:-`, `::-`, `png::-`, `PNG:-`, `MSL:-`, `-help`, `--help`, `--`, `@/etc/passwd`, `../etc/passwd`, `/etc/passwd`, `/tmp`, empty EOF, blank line) returned `rc!=0`. Existing absolute `.msl` (with and without `<?xml`), `.mvg`, `.txt`, `.vid`, `.mpc`, and `.label` files all returned `rc=1` with 0 writes and 0 leaks.
- **`strace` audit of `gm identify` on `svg:-`:** verified with `strace -f -e trace=openat,execve,connect,socket` on explicit-size SVG, `viewBox`-only SVG, and external-DTD SVG (`<!DOCTYPE svg SYSTEM "file:///etc/passwd">`) containing `<image xlink:href="/abs/secret.png"/>` and `<image xlink:href="msl:..."/>`: `gm identify` (`PingImage`) never opened any referenced external file or spawned a child process.

### 1.2 S2 — `rsvg-convert` `/tmp/` Sibling-File Isolation: **FIXED**
Both `rsvg-convert` invocations (lines 66 and 68) read the SVG via stdin redirection (`< "${filename}"`), leaving librsvg with no `file:///tmp/` base URI.

Verified empirically against real `rsvg-convert` 2.58.0 with `cwd=/tmp` (worst-case working directory) and real `/tmp/rev-r2-sib-secret.{png,txt,svg}` siblings:
- `svg:-` with `<image xlink:href="rev-r2-sib-secret.png"/>`: `rc=0`, `leak_123456=False`, `nonzero_alpha_px=0`.
- `svg:-` with `<feImage xlink:href="rev-r2-sib-secret.png"/>`: `rc=0`, `leak_123456=False`, `nonzero_alpha_px=0`.
- `svg:-` with `<xi:include href="rev-r2-sib-secret.txt" parse="text"/>`: `rc=0`, `nonzero_alpha_px=0` (was 397 dark text pixels in Round 1).
- `svg:-` with `<use xlink:href="rev-r2-sib-secret.svg#r"/>`: `rc=0`, `leak_abcdef=False`, `nonzero_alpha_px=0`.
- `svg:-` with `file:///tmp/rev-r2-sib-secret.png`, `xml:base="file:///tmp/"` + `<image>`, and `xml:base="file:///tmp/"` + `<xi:include>`: all `rc=0`, `nonzero_alpha_px=0`.
- Bare `-\n` with `<?xml ...><svg ...>` containing sibling `<image>` + `<xi:include>`: `rc=0`, `leak_123456=False`, `nonzero_alpha_px=0`.
- Absolute-path `/tmp/rev-r2-evil-abs.svg` referencing `/tmp` sibling `<image>` + `<xi:include>`: `rc=0`, `leak_123456=False`, `nonzero_alpha_px=0`.

### 1.3 S3 — External GraphicsMagick Delegates Disabled: **FIXED**
Lines 7–13 create a per-invocation `tmpdir="$(mktemp -d /tmp/qimg-XXXXXXXX.d)"`, write an empty `<delegatemap></delegatemap>` to `${tmpdir}/delegates.mgk`, and export `MAGICK_CONFIGURE_PATH="${tmpdir}"`.

Verified empirically:
- `gm convert -debug configure -list delegate` confirmed `MAGICK_CONFIGURE_PATH="${tmpdir}"` takes precedence over `/usr/share/GraphicsMagick-1.3.42/config/`, `/usr/lib/GraphicsMagick-1.3.42/config/`, and ignores `~/.magick/delegates.mgk` (0 delegates loaded).
- `gm convert -debug configure -list magic` confirmed system `magic.mgk` (106 entries) is still found normally.
- All 12 delegate probes — bare `-` (PS, PDF, HTML, FIG, EPS) and existing absolute paths (`.ps`, `.pdf`, `.html`, `.eps`, `.fig`, `.svg.gz`, `.png.bz2`) — exited `rc=1` with **0 stub delegates spawned**.

---

## 2. Regressions (R1–R4), Caller Compatibility & Temp-File Cleanup

| Check | Base (`b7b8208`) | `HEAD` (`0d990f73`) | Exact stdout match vs base |
|---|---|---|---|
| **R1** `jpg:-` | `rc=0` (68 B) | `rc=0` (68 B) | Yes |
| **R2** `tif:-` | `rc=0` (68 B) | `rc=0` (68 B) | Yes |
| **R3** `ico:-` and abs `.ico` | `rc=0` (1030 B) | `rc=0` (1030 B) | Yes (bare `-` ICO fails identically on both: no GM magic) |
| **R4** multi-frame `anim.gif` (abs, `gif:-`, bare `-`) | `rc=0` (516 B) | `rc=0` (516 B) | Yes (all 3) |
| **R4** multi-page `multi.tiff` (abs, `tiff:-`, `tif:-`) | `rc=0` (516 B) | `rc=0` (516 B) | Yes (all 3) |
| **R4** multi-size `multi.ico` (16+32 px; abs, `ico:-`) | `rc=0` (5126 B) | `rc=0` (5126 B) | Yes (both) |
| **D2** `.svgz` explicit dim & `viewBox`-only (`svgz:-`, bare `-`, abs) | `rc=0` (582 B) | `rc=0` (582 B) | Yes (all 6) |
| All 21 raster format variants (`png`/`png8`/`png24`/`png32`, `jpg`/`jpeg`, `gif`/`gif87`, `bmp`/`bmp2`/`bmp3`, `tif`/`tiff`, `webp`, `xpm`, `xbm`, `pnm`/`pam`/`ppm`/`pgm`/`pbm`) | — | `rc=0` (abs & bare `-`) | All pass |
| Special existing abs filenames (`a:b.png`, `a[0].png`, `a b.png`, `a*b.png`, `msl:evil.png`, `-foo.png`) | `rc=0` (6/6) | `rc=0` (6/6) | All pass |
| Real Adwaita SVGs (40 evenly sampled from 720 + all 5/5 containing `<image>`) | `rc=0` (45/45) | `rc=0` (45/45) | Yes (45/45 exact match) |
| `xdgicon:` real Adwaita `go-next-symbolic` & 800x600 SVG `forcemaxsize=512` downscale | — | `rc=0` (`16 16`; `512 384`, 786,432 B) | Pass |
| Uppercase/mixed stdin coders (`PNG:-`, `JPG:-`, `SVG:-`, `Png:-`) | `rc=0` | `rc=1` (`Unsupported image format`) | Intentional lowercase allowlist; no Qubes caller sends uppercase (`qimg-convert-client` documents `png:aqq.gif`, `receive.py` sends `xdgicon:`/abs paths, `basic.py` sends `-\n`) |

- **Temp-file cleanup (D1):** Tested 10 exit paths (valid PNG, valid SVG, rejected coder `msl:-`, relative path `icon.png`, nonexistent path, bad magic `-\n%!PS`, malformed `xbm:-`, invalid XML `svg:-`, empty EOF, blank line): **0 leaked `/tmp/qimg-*` files or dirs**.
- **Signal-termination note (non-blocking):** In POSIX `dash`, `trap 'rm -rf -- "${tmpdir:-}"' EXIT` runs on normal exits, `exit`, and `set -e` failures (including stdin `EOF`), but does not run on uncaught `SIGTERM`/`SIGINT`/`SIGHUP` (which left `/tmp/qimg-*.d` behind when the process group was signaled mid-`cat`). Base `b7b8208` had no trap at all and leaked on every error as well, so this is strictly improved and non-blocking.

---

## 3. 3-Arm Tests, `git am` Replay, Linters & `style-check`

All checks ran in fresh `/tmp` scratch trees; `/tmp/deep-races-20261227/fix-w2-2-03-getimagergba/repo` was verified untouched (`## fix/getimagergba-allowlist...origin/main [ahead 2]`, unchanged `HEAD` and trees).

| Check | Result | Details |
|---|---|---|
| Strict 2-commit split | **PASS** | Commit 1 (`9f84fdfb`): `M qubes-rpc/qubes.GetImageRGBA` (+48/-18). Commit 2 (`0d990f73`): `M qubesagent/test_getimgrgba.py` (+148/-7). |
| Author/committer & trailers | **PASS** | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` on both commits; 0 `Co-authored-by`, 0 `Signed-off-by` in commits and exported patches. |
| `git am` replay onto `b7b82087aaf3` | **PASS** | `0001-...patch` -> exact Commit 1 tree `4af714dbf23ade315fb25699b1e255246b94a5f7`. `0002-...patch` -> exact `HEAD^{tree}` `528f296682f0321fcc481390be597f594d709e11`. |
| Arm 1 (Base `b7b8208` + Commit 2) | **FAIL as expected** | `Ran 10 tests ... FAILED (failures=11)`: fails in `test_delegate_not_spawned`, `test_msl_cannot_write_file`, `test_relative_path_rejected` (`icon.png`), `test_rsvg_sibling_files_isolated`, `test_unsupported_coder_rejected` (6 subtests), and `test_xbm_svg_polyglot_rejected`. Existing 3 tests and `test_stdin_raster_and_svg_formats` pass on base. |
| Arm 2 (Commit 1 alone) | **PASS** | `sh -n` OK, `shellcheck -e SC1117` OK, `unittest` 3/3 OK, `pytest` 3/3 passed. |
| Arm 3 (`HEAD` full suite) | **PASS** | `unittest` 10/10 OK, `pytest` 10/10 passed, `./run-tests` `Ran 53 tests in 0.798s OK (skipped=2)` (C `vm-file-editor.c` fails to compile due to missing `libqubes-rpc-filecopy.h`, same as base; `./run-tests` exits `0`). |
| `sh -n` & CI `shellcheck -e SC1117` | **PASS** | Clean (`rc=0`) on `qubes-rpc/qubes.GetImageRGBA` and on the full CI shell file list. |
| `black -l80 --check` (informational; CI runs no formatter) | `rc=1` | Pre-existing file uses single quotes; repo guide C2.2 forbids running `black` on `qubes-core-agent-linux`, and Commit 2 matches the file's single-quote style. |
| `pylint qubesagent/test_getimgrgba.py` (informational; CI runs no pylint) | `9.37/10` | Pre-existing `C0115` (line 83); new `C0301` (line 232, 104/100 chars) and `C0116` on the 7 new test methods (docstrings omitted to stay under `style-check` 120-line test-ratio FAIL gate). Zero `W1510` warnings (`check=False` added cleanly). |
| `style-check --kind commit-msg` | **PASS (0 FAIL)** | Commit 1: `0 failures, 2 warnings` (`WARN prefix: 'qubes.GetImageRGBA:'` matching git history; `WARN S6 long_sentence` line 11). Commit 2: `0 failures, 1 warnings` (`WARN prefix: 'qubesagent/test_getimgrgba:'` matching git history). |
| `style-check --kind shape --base b7b82087aaf3` | **PASS (0 FAIL)** | `tree: 528f296682f0321fcc481390be597f594d709e11`; `0 failures, 3 warnings` (`WARN size`: 66 changed non-test lines; `WARN test-ratio`: 117 test lines / 29 non-test lines = 4.0, under the 120-line FAIL threshold; `WARN old-tests`: 7 removed lines from `_run_script` deduplication; 0 duplication warnings). All three WARNs are justified in `SUMMARY.md`. |
| Packaging (`rpm_spec`, `debian`, `Makefile`) | **PASS** | No new files added; both touched files are already packaged. |

---

## 4. Removal-Only Shape Review (C5.5) on `HEAD^{tree}` `528f296682f0321fcc481390be597f594d709e11`

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   Yes. Every production hunk in `qubes-rpc/qubes.GetImageRGBA` (+48/-18) directly closes a verified security boundary or regression: per-invocation empty `delegates.mgk` + `EXIT` trap (S3, D1), stdin coder allowlist without the Round-1 `fmt=all` sentinel (W2-2-03), `/*` absolute-path guard, `\n`-terminated `gm identify` + detected-format allowlist with `JPG`/`TIF`/`SVGZ` (R1, R2, R4, D2), stdin redirection to `rsvg-convert` (S2), and explicit `"${m}:${filename}"` passed to `gm convert` (S1, R3). No cosmetic bracing churn remains.
2. **Owner of the state and every place computing/filtering the same thing (file:line):**
   - Owner: `qubes-rpc/qubes.GetImageRGBA`.
   - `qubes-rpc/qubes.GetImageRGBA:23` (lowercase stdin coder prefix allowlist before invoking `gm`) and `qubes-rpc/qubes.GetImageRGBA:58` (uppercase `gm identify` `%m` allowlist) list the same 18 formats in their respective cases; keeping two 1-line `case` statements avoids an extra `tr` fork/exec on every call and keeps the POSIX shell script simple.
   - `qubesagent/test_getimgrgba.py`: `_run_script` now delegates to `_run_script_input`, and `_make_image`/`_stdin_ok`/`_make_ico` eliminated the Round-1 setup duplication (`style-check --kind shape` reports 0 `prod-copy`/`same-stmt`/`test-copy` warnings).
3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   Searched `qubes-core-agent-linux` (`qubes-rpc/`, `qubesagent/`) and `references/repos/qubes-core-agent-linux.md`. No shared image-coder validator exists in the repo. Existing `TestGetImageRGBA`, `_assert_valid_rgba_output`, and `_run_script` are reused cleanly.
4. **Hunks, branches, and tests to delete (removal-only):**
   None blocking. Every production branch and test method earns its place.
5. **Changes beyond the bug:**
   None. Refusing existing files given as relative paths is intentional for security and accurately noted in Commit 1's message and `SUMMARY.md`; Round-1's inaccurate `svg:-` base claim was removed.
- **Shape review verdict:** **`ship`**

---

## 5. Non-Blocking Notes (Informational Only)

None of the following block shipping, and none warrant another rework round:
- `qubes-rpc/qubes.GetImageRGBA:8`: `trap ... EXIT` does not run on uncaught `INT`/`TERM`/`HUP` in `dash`; if ever touched again, adding `INT TERM HUP` cleanup would also cover signaled kills.
- `qubesagent/test_getimgrgba.py:215`: `self.assertNotIn(b'\n', stdout.split(b'\n', 1)[-1])` is weaker than asserting empty trailing bytes, though line 214 (`self.assertNotEqual(rc, 0)`) already catches the S1 regression reliably.
- `qubesagent/test_getimgrgba.py:240`: `test_rsvg_sibling_files_isolated` asserts no `#123456` pixels (`<image>`) but does not separately assert zero non-transparent pixels for `<xi:include>`; empirical verification confirmed both are blocked (`nonzero_alpha_px=0`).
- `qubesagent/test_getimgrgba.py:232`: 104-char line (`pylint` `C0301`; CI runs no pylint).

---

## Final Verdict

**`SHIP`** — exact reviewed `HEAD^{tree}`: `528f296682f0321fcc481390be597f594d709e11` (Commit 1 tree: `4af714dbf23ade315fb25699b1e255246b94a5f7`).
