# Review of Live Traces 43 and 44

- **Reviewer:** `anthropic/claude-fable-5-2` (independent verification lane `verify-fable-v4`)
- **Date:** 9 December 2026, 03:12 to 04:30 UTC
- **Reviewed:** `lane-v4-live-traces/` (40 files). The directory did not change during the review: `lane-snapshot-at-start.sha256` and `lane-snapshot-now.sha256` in this folder are identical.
- **Verdict (round 1): NEEDS-CHANGE**
- **Round 2, same day:** the lane was changed and Trace 44 recorded again. See the [Round-2 Addendum](#round-2-addendum-9-december-2026) at the end: PASS on the evidence, with four small text corrections still required. Sections 1 to 10 below are the round-1 review as delivered and describe the lane as it was then.

## 1. Verdict

**The measurements in both traces are correct. The text around them is not yet fit to publish.**

Every number I could recount, I recounted with my own code, and every one matched: the pixel counts in all 10 screenshots, the `26/45 -> 0/45` QubesDB figures, and every SHA-256 of a tested binary. I downloaded the official packages again and checked their signatures myself. I rebuilt the lane's patched QubesDB binaries from source and got the same files, byte for byte. I re-ran the three `s6` checks on the same binaries and got the same before/after results.

Five things must change before publication:

1. **A wrong statement in `SUMMARY.md`.** It says `qubes-guid` has a short option `-r disabled` (citing `xside.c:4457`). It does not. The signed 4.3.18 and 4.3.20 binaries both reject `-r disabled` with `invalid option -- 'r'`. Only the long form `--override-redirect=disabled` exists, and `-o` is not an option either. The line number is from this project's patched branch, not from an upstream release.
2. **The `/usr/sbin/qubesdb-daemon` disclosure for Trace 44 is not transparent.** The lab `dom0` was not in stock state. The official package ships that path as a symlink. Trace 44's own `stat` line shows a 97,880-byte regular file there, dated 3 December, which matches the lab-built daemon that Trace 26 installed. That is the path `qubesd` uses to start every qube's QubesDB daemon. The trace's `rpm -V ... CLEAN` lines leave out the one package (`qubes-db`) that cannot verify clean with that file in place. The SHA-256 that `SUMMARY.md` quotes for that file (`46b2bb70…`) is not printed anywhere in Trace 44.
3. **The cause of point 2 is missing from the published Trace 26.** The raw log of that 3 December run ends with a failed restore (`cp: cannot stat '/root/live-11322/qubesdb-daemon.orig'`). The published Trace 26 does not contain that line and ends with a banner line that is not in the raw log. This is outside the lane I was asked to review, but it is the reason for point 2, so it is reported here (section 5.4).
4. **Lab assistance in Trace 43 is only visible by reading the test scripts.** Eight assisting steps (section 3.6) are not stated in plain words in the summary, the README or the trace.
5. **Three overstatements:** "`dom0` `/usr` was left 100% untouched", "removed cleanly" (the recording shows `qvm-shutdown` failing after a 60-second wait, then a kill), and "Closes the three caveats" (two remain partly open, section 3.7).

None of this changes any measured result. No item in Trace 44 changes its threat-model folder: `#11322`, the `s6` items and the `Pass-2` items all stay in `02-outside-threat-model-worth-fixing/`.

| # | What I was asked to check | Result |
|---|---|---|
| 1 | Trace 43: decode all 10 PNG screenshots and verify every pixel count | **Verified.** All counts match (section 3.2) |
| 2 | Trace 43: any notification banner over a measured region | **None.** Every pixel is accounted for (section 3.3) |
| 3 | Trace 43: SHA-256 of the four tested `qubes-guid` binaries | **Verified** against Trace 42, the lab build record, and my own download of the signed RPMs (section 3.4) |
| 4 | Trace 43: compile the C reproducers with `-Wall -Wextra -Werror` | **Clean**, on Fedora 41 (gcc 14) and Fedora 44 (gcc 16); my Fedora 44 builds are byte-identical to the helpers the trace ran |
| 5 | Both `.cast` files | **Valid** asciinema v2; replaying them gives exactly the `.txt` files |
| 6 | Trace 43: lab-assistance disclosures | **NEEDS-CHANGE** (section 3.6) |
| 7 | Trace 43: wording for README, advisories, WORKAROUNDS, lab doc | **Exact text given** in section 7; the `-C guid-conf` mechanism is confirmed, `-o` and `-r` are confirmed wrong |
| 8 | Trace 44: SHA-256 of official 4.3.4 and rebuilt binaries | **Verified.** Official: my own signed download. Rebuilt: reproduced byte for byte from `v4.3.4` + the two published patches |
| 9 | Trace 44: compile the C reproducers | **Clean**; my builds are byte-identical to the two helpers the trace ran |
| 10 | Trace 44: `/usr/sbin/qubesdb-daemon` disclosure "100% transparent and accurate" | **No. NEEDS-CHANGE** (section 5) |
| 11 | Trace 44: every pre-fix -> post-fix assertion | **Verified** (section 4.3) |
| 12 | Trace 44: threat-model placement | **Unchanged.** All items stay in folder `02` (section 4.5) |
| 13 | Secret scan of every file in the lane | **Clean.** 0 matches (section 6) |

## 2. How I worked, and what I did not do

- **I did not touch `dom0`, not even to read.** Another session was recording Trace 45 on the shared `dom0` console during my review, and my brief kept me inside this folder. So every statement below about the present state of `dom0` is read from Trace 44's own output lines, not observed by me. Section 5.5 lists the read-only commands that would confirm it.
- **My own checks are not live tests.** They are of three kinds, and I keep them apart below: (a) recounting from the published files, (b) reading upstream source at the release tags, (c) running the very same binaries (same SHA-256) off-line in the Fedora 41 build container against stand-in peers that I wrote.
- **Official packages.** I downloaded the RPMs again from `yum.qubes-os.org` and checked them with `rpm -K -v` in a private RPM database holding only the Qubes OS Release 4.3 Signing Key (fingerprint `F3FA 3F99 D628 1F7B 3A3E 5E87 1C3D 9B62 7F3F ADA4`, key ID `7f3fada4`; the same key file is in four upstream repositories, byte for byte).
- **Repository status I confirmed today by HTTP:** `qubes-gui-daemon-4.3.20-1.fc41` is in R4.3 `current-testing` and `security-testing` and not in `current` (which has `4.3.18-1.fc41`). `qubes-db-4.3.4-1.fc41` is in `current-testing` only. Upstream's newest tags are still `v4.3.20` (`qubes-gui-daemon`, `0542143e1b`) and `v4.3.4` (`qubes-core-qubesdb`, `ec6e82998c`).
- **Two side effects outside this folder, both mine.** Two read-only `git status` calls made git rewrite an index file (its cached file-status data): `tracker-stage/.git/index`, and the index of the 3 December worktree `runs/live-11322/qdb-r43`, which is stored under `repos/qubes-core-qubesdb/.git/worktrees/qdb-r431/`. I checked afterwards: nothing is staged, and no commit, branch, object or source file changed. The second one is still a write under `repos/`, which my brief said not to modify, so I am reporting it. I used lock-free git reads from then on.
- Nothing was written to the lane folder, to `tracker/`, or to `dom0`. No container image was built; every container ran with `--rm`.
- **Other things I did outside this folder.** To look at the screenshots I copied the ten PNG files (400 KB) to the reviewing machine's temporary folder and deleted those copies afterwards. From this host I made read-only network requests: package downloads from `yum.qubes-os.org`, tag and file-list look-ups on GitHub, and one query of this host's own instance metadata for the secret scan (the values were neither stored nor printed).

## 3. Trace 43 (`qubes-gui-daemon` 4.3.20)

### 3.1 What the trace shows, in one line each

- **Part A:** on the same popup window, the installed 4.3.18 `qubes-guid` drew no coloured border (`0/1264` red pixels) and the `qubes-guid` from the signed 4.3.20 package drew all of it (`1264/1264`).
- **Part B:** with the signed 4.3.20 binary, a qube could still cover its own title bar in 5 of 5 trials; with `gui-override-redirect` set to `disabled` it could not in 0 of 5, both when set through `qvm-features` and when given as `--override-redirect=disabled`.
- **Part C:** on a separate test X server, the installed 4.3.18 and the signed 4.3.20 `qubes-guid` both exit when the desktop number points past the end of `_NET_WORKAREA`; the same two versions with this project's fix stay alive.

### 3.2 Screenshots: every count recounted

I wrote my own PNG decoder (`png/fable_png.py`: chunk parser, CRC check on every chunk, inflate, all five scanline filters). It shares no code with the lane's script. All 10 files decode as 1280x800 RGB with valid CRCs and no trailing bytes, and their SHA-256 values match both `SHA256SUMS.txt` files and the lines printed in the trace.

**Part A** (popup at 200x120+200+200; 2-pixel ring = 1264 pixels, inside = 22736 pixels):

| Screenshot | Red `0xcc0000` in the ring | What the ring is | Blue `0x336699` inside | Trace says |
|---|---|---|---|---|
| `partA-01` (installed 4.3.18) | **0 / 1264** | 1264 white `0xffffff` | **22736 / 22736** | `0/1264`, `22736/22736`: match |
| `partA-02` (signed 4.3.20) | **1264 / 1264** | 1264 red | **22736 / 22736** | `1264/1264`, `22736/22736`: match |

The two full screenshots differ in exactly 1264 pixels, all of them in that ring, and nowhere else on the screen. Red appears nowhere in `partA-01` and only in the ring in `partA-02`.

One limit: a screenshot shows the screen (the root window). The trace also read the popup window itself and printed the same numbers; that second reading cannot be recounted from a PNG.

**Part B** (trial 0, the only trial with screenshots). I recounted the four edge strips and the 24-row title band of each of the 8 screenshots from the geometry in the trace. All 8 lines match exactly (`png/partB_check.out`).

| Screenshot | Title band covered by the qube's own pixels | Rows of the title band left clear | Trace says |
|---|---|---|---|
| `partB-01` normal | 0 of 9792 = 0.0% | 24 of 24 | match |
| `partB-01` B (400x300) | 5910 green + 822 red of 9792 = **68.8%** | 7 of 24 (rows 0 to 6) | match |
| `partB-01` C (600x450) | 6120 green + 816 red of 9792 = **70.8%** | 7 of 24 (rows 0 to 6) | match |
| `partB-01` D (fullscreen) | 0 of 30720 = 0.0% | 24 of 24 | match |
| `partB-02` normal, B, C, D | **0.0%** in all four (0 of 9792, 9696, 14496, 30720) | 24 of 24 | match |

In `partB-01` C the red border strips are top `816/816`, bottom `0/816`, left `4/642`, right `4/642`, as the trace says. Looking at the picture: the window's name text and its left, right and bottom frame are covered; a thin red band stays at the top.

What the screenshots cannot confirm: trials 1 to 4 of B1 and B2, and all of B3 (no screenshots were kept). The `5/5` and `0/5` totals rest on the trace lines for those trials. The lines are identical from trial to trial.

### 3.3 No notification banner, and nothing else, overlaps a measured region

I checked this four ways and then looked at all 10 pictures.

1. **Outside each window frame** the only pixels that differ from the empty desktop form one ring 13 to 17 pixels wide. Every pixel in it is darker than the desktop behind it. That is the window manager's drop shadow (22,872 pixels around the centred frame, the same number in four screenshots; 11,864 and 17,559 for the two frames at the top-left corner). Part A has no such pixels at all.
2. **Inside every measured rectangle** every pixel is the window's own: 0 foreign pixels in all 8 Part B client areas (all green or red) and in both Part A popups (all blue inside, with a ring that is all white or all red).
3. **The two "normal" screenshots (B1 and B2)** differ only in the title text (2,275 pixels, x 464 to 767, y 257 to 269) and in the panel.
4. **The panel** (top 31 rows) differs between screenshots only in the task button (x 38 to 237), the workspace-pager thumbnail (x 773 to 819) and one digit of the clock (x 1001 to 1006, `02:44` to `02:45`).

The shape at the lower left is the stock wallpaper logo. It lies under the windows: where a window overlaps it, the window's area is still 100% test colour. The panel clock in the screenshots (`2026-12-09 02:44`, then `02:45`) agrees with the recording's own timestamps.

### 3.4 Binaries

| Binary | SHA-256 in Trace 43 | Checked against | Result |
|---|---|---|---|
| Installed 4.3.18 `qubes-guid` | `9eb7fd93…0e60e` | Trace 42 line 13; `usr/bin/qubes-guid` from my own download of the signed `qubes-gui-daemon-4.3.18-1.fc41` (R4.3 `current`) | match |
| Signed 4.3.20 `qubes-guid` | `dbc92861…c2d04` | Trace 42 line 15; my own download of the signed `qubes-gui-daemon-4.3.20-1.fc41` (the `current-testing` and `security-testing` copies are byte-identical; RPM SHA-256 `4450b097…`) | match |
| `4.3.18+P4` | `770320de…0dd62` | Trace 42 line 14; lab build record `p4-fable-fix/bin/BUILDINFO.txt` | match |
| `4.3.20+P4` | `ed519714…e53b0` | Trace 42 line 16; same build record | match |

- I did not rebuild the two `+P4` binaries. Their link to the published patch rests on the build record, which the two Trace 42 placement reviews already checked.
- The trace calls them "Final Dec-08 F1-revised". The build record is dated 2026-12-06T04:55Z; 8 December is the day the revised patch files were published. Say "F1-revised (built 6 December, published 8 December)".
- **Running only the 4.3.20 `qubes-guid` next to an installed 4.3.18 is a fair test of 4.3.20.** I compared the two signed packages file by file. Between 4.3.18 and 4.3.20 only `qubes-guid` and the `icon-receiver` script (window icons) changed in substance; the man page differs in its date and version line. `shmoverride.so` (which the X server keeps loaded), `X-wrapper-qubes` and `watch-screen-layout-changes` have identical code and data sections and differ only in their build IDs. Upstream changed only `xside.c`, `xside.h` and `icon-receiver` between the two tags, apart from the version and changelog files. The 4.3.20 `qubes-gui-dom0` package holds one policy file.

### 3.5 Reproducers and recordings

- **C code:** `t43_guest_popup_and_p402.c` and `t42_guest_icccm.c` compile with `gcc -O2 -Wall -Wextra -Werror` with no warnings on Fedora 41 (gcc 14.3.1) and Fedora 44 (gcc 16.2.1). On Fedora 41 they also compile and link with `-Wshadow -Wformat=2 -Wconversion -Wstrict-prototypes -Wmissing-prototypes -fsanitize=address,undefined` added (they need Xen to run, so I did not run them).
- **Source matches the binaries that ran:** my Fedora 44 builds have SHA-256 `8cbb58e2…` and `83129ced…`, the same as the two helpers the trace copied into the qube.
- **`.cast`:** 253 lines (1 header, 252 events), valid asciinema v2, times never go backwards, no escape codes. Replaying it gives the `.txt` byte for byte. Header time and the `Date:` line agree (2026-12-09T02:43:48Z); it runs 199.0 seconds.
- **Scripts:** `bash -n` and Python syntax checks pass. `shellcheck` gives one cosmetic warning (unused loop variable, `run_trace_43.sh` line 167).
- `t42_guest_icccm.c` is byte-identical to the copy already published with Trace 42.

### 3.6 Lab assistance that is not stated in plain words (NEEDS-CHANGE)

The summary says "lab-assisted guest helper" and says the 4.3.20 package was unpacked to `/var/tmp` and not installed. That much is disclosed. These eight steps are in the scripts but in no sentence of `SUMMARY.md`, the README or the trace:

| # | Step (where in the scripts) | Does it change a result? |
|---|---|---|
| 1 | In the test qube, `qubes-gui-agent.service` was stopped; a test program spoke the GUI protocol on vchan port 6000 instead (`run_trace_43.sh` line 102). Needs root in the qube. | No. This is the attacker model: a compromised qube. |
| 2 | In the test qube, `qubes.SetMonitorLayout` was replaced by a stub, so that `qvm-start-daemon` returns at once (line 102). | No. It avoids the 651-second hang seen in Trace 42. |
| 3 | In `dom0`, the script pauses the `qvm-start-daemon --all` watcher with `SIGSTOP` for the whole run and resumes it at the end (lines 87 to 90, 215). The trace does not print whether a watcher was found. | No, but it means the normal launcher was not meant to start any `qubes-guid` in this trace. |
| 4 | In `dom0`, the script kills `xfce4-screensaver` if it is running and switches screen blanking off (lines 46 to 47). It does not start it again. | No. It is a change to the running `dom0` that was left in place. |
| 5 | `qubes-guid` was started by hand, in the foreground (`runuser -u user -- ... qubes-guid -f ...`), in A1, A2, B1, B3 and C1 to C4. | No. |
| 6 | The 4.3.20 and `+P4` binaries were run with mode `0755` (line 62). The package installs `qubes-guid` setuid root (`4750 root:qubes`); it uses root only until the vchan is open and then drops it (`xside.c` 5045 to 5053 in `v4.3.20`). | No. Drawing and window handling happen after the drop. |
| 7 | In B2 the real `qvm_start_daemon` module was run with its `GUI_DAEMON_PATH` variable set to the 4.3.20 binary (`t43_dom0_suite.py` lines 456 to 461). The summary calls this "real `qvm_start_daemon`". | No. The module's own code built the options and wrote the config file. |
| 8 | In Part A the measuring script raised the popup (`stack_mode=Above`, `t43_dom0_suite.py` line 190) before reading pixels. | No. The 4.3.18 popup still had no border after it. |

**Required text** (for `SUMMARY.md`, `reproducers/trace43/README.md`, and the "How it was proven" cells that cite Trace 43):

> How the test was set up (lab-assisted). In the test qube the real GUI agent was stopped and a test program spoke the GUI protocol in its place (this needs root in the qube), and the qube's monitor-layout service was replaced by a stub. In `dom0` the test script paused the normal `qvm-start-daemon` watcher for the run, stopped the screensaver, and started `qubes-guid` by hand. The 4.3.20 `qubes-guid` came from the official signed package but was run from a temporary directory, without its setuid bit, next to the installed 4.3.18; `dom0` was not updated to `security-testing`. For the workaround run, `qvm-start-daemon`'s own Python code was used with only its path to `qubes-guid` changed. In part A the measuring script raised the popup before reading its pixels.

### 3.7 Other points on Trace 43

- **"Closes the three caveats" is too strong.** It closes: "upstream's fix re-checked only in `Xvfb`" (now also live, for one of the two popup cases), "workaround tested on 4.3.18 only" (now also on the 4.3.20 binary), and "Trace 39's before-binary carried our earlier patches" (Part C uses the packaged binaries). It does not close: the popup with no image at all, which the earlier `Xvfb` re-check also covered (still `Xvfb` only; Part A sends a `1x1` image before mapping); "a restart of the qube was not tested"; and the step `08-MEDIUM` lists as recommended before any report to the Qubes Security Team (install 4.3.20 in `dom0` and let `qvm-start-daemon` start the daemon the normal way for the faulty runs). In Trace 43 the faulty run B1 was again started by hand and 4.3.20 was again not installed.
- **A Python traceback is in the published trace** after C2 (`BrokenPipeError`, `.txt` lines 185 to 189). It is harmless: the guest helper had already exited when the script tried to send it `QUIT`, and the C2 result line was printed before it. Add one sentence saying so, or catch the error in `run_part_c`.
- **`exits=0` in the C3 and C4 result lines is a fixed string**, printed whenever the process is still alive after 1.6 seconds. The real evidence that the patched daemon handled the event is its own log line (`Invalid _NET_WORKAREA property ... Using old values`), which both runs show.
- **Part C is on `Xvnc :99`, not on the desktop's X server**, and a `dom0` script (as root) set the two properties. The summary says this. Keep "dom0 only; no security impact demonstrated".
- **`run_trace_43.sh` is not self-contained**, though the README says so. It needs seven files placed in `/var/tmp/t43` first (two RPMs, two `+P4` binaries, two compiled helpers, the Python suite) and gives no build commands. Add them (section 8).

## 4. Trace 44 (`qubes-db` 4.3.4)

### 4.1 Integrity

- `.cast`: 178 lines (1 header, 177 events), valid asciinema v2, times never go backwards. Replaying it gives the `.txt` byte for byte. Header time and `Date:` agree (2026-12-09T03:05:32Z); it runs 113.9 seconds.
- All files listed in `SHA256SUMS.txt` verify.

### 4.2 Binaries

**Official packages.** My own download of the four `4.3.4-1.fc41` RPMs from R4.3 `current-testing` has the same four RPM SHA-256 values as the trace (`c101cfb9…`, `c04544fb…`, `d68e3853…`, `d5b4c502…`). All four pass `rpm -K -v` with key `7f3fada4`. Unpacked, the files match the trace:

| File | SHA-256 | Result |
|---|---|---|
| 4.3.4 `usr/bin/qubesdb-daemon` | `d519d8fe…` | match |
| 4.3.4 `usr/lib64/libqubesdb.so` | `99568140…` | match |
| 4.3.4 `usr/bin/qubesdb-cmd` | `c03dcdc0…` | match |
| 4.3.4 Python extension | `26bb4c75…` | match |
| 4.3.3 `usr/bin/qubesdb-daemon` (signed `qubes-db-4.3.3-1.fc41`, R4.3 `current`) | `fb0b4327…` | match |
| 4.3.3 `usr/bin/qubesdb-cmd` | `e5bb9301…` | match |
| 4.3.3 `usr/lib64/libqubesdb.so` (signed `qubes-db-libs-4.3.3-1.fc41`) | `93bd2e90…` | match |

**Rebuilt `4.3.4 + s6 + Pass-2`.** The four files in `qdb-patched-out/` have the SHA-256 values printed in the trace (`6160aa3c…`, `2f58edde…`, `ec31b9cb…`, `08360bf6…`). I then rebuilt them myself: upstream `v4.3.4` (`ec6e82998c`, the same commit GitHub shows for the tag) plus the two published patch files (`657011c1…` and `53f9fe7d…`, both apply with no fuzz and no offset), built off-line in `localhost/live-r43-fc41` at `/tmp/build` with the distribution's build flags. **All four outputs are byte-identical to the lane's.** The build has no warnings. So "rebuilt 4.3.4 + s6 + Pass-2" is exactly that source and nothing else.

**Regression tests.** The lane gives no log for "10/10 ASan/UBSan regression tests passing". I ran the suite from the Pass-2 patch: **10 of 10 pass** on the patched tree with no sanitizer report, and **3 of 10 pass** on unpatched daemon code (`v4.3.4` + s6 only; and plain `v4.3.4`, for which I had to drop `-Werror` from the test Makefile because upstream's daemon code has seven `-Wextra` warnings that the s6 patch fixes). So it is a real fail-before, pass-after test. Logs: `qdbbuild/regress-*.out`.

**Helpers.** `t44_argv_spy.c` and `t44_s6_wire_probe.c` compile clean with `-Wall -Wextra -Werror` (and with the stricter set and sanitizers). My builds have SHA-256 `ec78b3c8…` and `d8dbf071…`, the same as the two helpers the trace ran.

**One cross-lane note.** `lane-v2-rebase-stack-lint` holds another copy of the s6 patch file with a different SHA-256 (`e695a6ac…`). Its code lines are identical; only commit hashes and one word of a commit message differ. If that copy replaces the published one, change the `657011c1…` reference in the Trace 44 text. The tested binaries stay valid.

### 4.3 Every pre-fix -> post-fix assertion

"Source" means I read upstream `v4.3.4` and the patch. "Re-run" means I ran the same binaries (same SHA-256) off-line myself; that is a cross-check, not a live test.

| Assertion | In the trace | Source | My re-run |
|---|---|---|---|
| `#11322`: `26/45` leaked bytes with 4.3.3 daemon + 4.3.3 client | 26 of 45 non-zero | 4.3.3 `verify_hdr()` only forces the last path byte to zero and forwards the rest of the client's header unchanged | Recounted from the raw 72-byte header: **26/45** (42 path bytes after the NUL + 3 padding bytes) |
| `#11322`: `0/45` with signed 4.3.4 daemon + client | 0 of 45 | Upstream commit `671215b`, merged as pull request `#86`, "Fixes: QubesOS/qubes-issues#11322", is in `v4.3.4` | Recounted: **0/45** |
| `#11322`: `0/45` with 4.3.4 daemon + old 4.3.3 client | 0 of 45 | `verify_hdr()` zeroes the bytes after the NUL and the padding (`db-cmds.c` 129 to 132) | Recounted: **0/45** |
| `#11322`: `0/45` with the rebuilt daemon + client | 0 of 45 | as above | Recounted: **0/45** |
| `Q1` on vchan: `RM` with empty path, `OK(7)` -> `ERROR(9)` | yes; post-fix log `CMD_RM requires a non-empty path` | `handle_rm()` passes `""` to `qubesdb_remove()`, which then looks at `path[-1]` | Regression test fails before, passes after |
| `Q1` on the dom0 socket: `NOENT(8)` -> `ERROR(9)`, `/pass2/keep` intact | yes | same function | Regression test fails before, passes after |
| `Q2`: `OK` reply with 79 data bytes; the data is then run as a `WRITE` -> connection dropped, key absent | `b'SMUGGLE'` stored -> `NOENT(8)`; post-fix log `FATAL: OK packet contains some unexpected data` | `case QDB_RESP_OK: break;` leaves the data unread (`db-cmds.c` 763 to 764) | Regression test fails before, passes after |
| `WATCH` with 78 data bytes: data run as a `WRITE` -> rejected and drained | `b'DESYNC'` stored -> `ERROR(9)`, key absent | the `WATCH` case never reads the data (848 to 854) | Regression test fails before, passes after |
| `UNWATCH` with 4 data bytes: next request broken -> rejected, next request fine | `OK, then ERROR(9)` -> `ERROR(9), then OK(7)` | same (856 to 864) | Regression test fails before, passes after |
| `s6-1`: `qubesdb-read -r -e DEFVAL` overwrites the end of its own argument | `nul_corrupted=1`, length 6 -> 18; after: `0`, length 6 | `val[len] = '\n'` on the caller's string (`qubesdb-cmd.c` line 36) | **Same output**, before and after |
| `s6-2`: Python `read()` of an invalid path returns `None` | `None`; after: `qubesdb.Error(22, 'Invalid argument')` | `qdb_read()` returns `NULL` without setting `errno` (`qdb-client.c` 382 to 383) | **Same output**, before and after |
| `s6-3`: `qdb_read()` on a bad reply type, and on length `0xFFFFFFFF` | both `signal=6 (Aborted)`; after: both `EPROTO(71)` | `assert()` at line 408; `malloc(data_len+1)` at line 410 | **Same output**, before and after, on 4.3.3 too |

Three details worth stating correctly in the published text:

- **`Q1`, the `path[-1]` read.** In the real daemon the only caller passes the path field of the message header, and the byte before it is the header's own `type` byte. So the daemon reads a byte of the same message, not foreign memory. AddressSanitizer reports it only in the unit test, which passes a separate one-byte heap string on purpose. "Out-of-bounds `path[-1]` read hygiene" is fair; do not call it a memory disclosure.
- **`s6-3`, the two aborts are different.** With a bad type the library hits an `assert()`. With length `0xFFFFFFFF`, `malloc(data_len+1)` wraps to `malloc(0)`, and the following `read()` is stopped by the C library's fortify check (`*** buffer overflow detected ***`) before anything is written. So on the signed builds both cases end in a controlled abort. Only a local daemon can send such a reply, and a real `qubesdb-daemon` never does; the test used a stand-in on a socketpair with a hand-built handle. "Defensive hygiene, no security impact demonstrated" is right. The summary should say "stand-in daemon".
- **`s6-2`** also returns `None` on a fresh handle in my run, because `errno` is process-wide and some earlier call had already left `ENOENT` there. The trace's description is still correct.

Coverage: the live trace exercises three of the four Pass-2 commits and the three named s6 fixes. Pass-2 commit 3/4 (keep the old value when memory runs out) and the s6 guard in `daemon/buffer.c` were not exercised live. Commit 3/4 is covered by the regression suite (tests 6 and 7 fail before and pass after). The summary does not claim otherwise.

### 4.4 Other points on Trace 44

- **"Removed cleanly" is not what the recording shows.** `.txt` line 172: `qvm-shutdown: error: Failed to shut down: t44-qdb-vm`, after a 60.3-second wait in the `.cast`. The script then fell back to `qvm-kill`. Likely cause: the test had just stopped the qube's QubesDB daemon in `dom0`. Say that.
- **Removal of `/var/tmp/t43` and `/var/tmp/t44`** is claimed in `SUMMARY.md` and the Trace 44 README. Neither script removes them and no trace line shows it. Either show it or say it was done by hand afterwards.
- **A wrong docstring.** `t44_dom0_qdb_tests.py` line 5 says it verifies "`/proc/<pid>/maps` shared-library paths". The code never reads `maps`. This does no harm to the result: the three daemons link only `libsystemd`, `libvchan-xen` and `libc` (not `libqubesdb.so`), and the clients have no RPATH, so `LD_LIBRARY_PATH` decides which `libqubesdb.so` they load. But the file's SHA-256 (`251828a0…`) is printed in the trace, so do not edit the file; correct the claim in the README instead, or fix it when re-recording.
- **`sys-net` was used** to fetch the four RPMs (`curl` inside `sys-net`). So "`sys-net` ... remained undisturbed" should read "was used only to download the four RPMs".

### 4.5 Threat-model placement: no change

- **`#11322` (`18-MEDIUM`) stays in `02`.** Trace 44 adds a live confirmation of upstream's fix on the signed 4.3.4 binaries. It shows nothing new about impact. The 26 bytes come from a one-shot `qubesdb-write` process that has already exited: by their shape, one stack address, two other addresses of that process, and one value shaped like a stack canary. No secret, no kernel address and no exploit chain was shown. Upstream fixed it through a public pull request (`#86`) and has issued no security bulletin for it: the newest bulletin today is QSB-128, and none of the 2026 bulletins mentions QubesDB.
- **`Pass-2` items stay in `02`.** A qube may already send `WRITE` and `RM` on its own QubesDB channel, so hiding a `WRITE` inside an `OK` reply gains it nothing; the hidden command passes through the same checks as a direct one. `WATCH` and `UNWATCH` exist only on the local socket. A read-only local client gains nothing either: the hidden command runs on the same connection with the same write permission (`client->can_write`). The empty-path `RM` removes nothing.
- **`s6` items stay in `02`.** `s6-1` and `s6-2` are local correctness bugs. `s6-3` needs a hostile local daemon.
- Where they are published today: `#11322` is `18-MEDIUM` in folder `02`. The two patch files that carry the `s6` and `Pass-2` fixes are referenced only from folder `02` advisories (`06-LOW-DOS`, `17-INFO`, `41-MEDIUM-OPTIN`, `50-LOW`), the patch READMEs and the top-level README. No folder `01` advisory refers to them, and none of these items should move there.

## 5. The `/usr/sbin/qubesdb-daemon` disclosure (NEEDS-CHANGE)

The question was whether the note about the "pre-existing Dec-03 `/usr/sbin/qubesdb-daemon`" is 100% transparent and accurate. **It is accurate as far as it goes, and it leaves out the facts a reader needs.**

### 5.1 What is accurate

- `/usr/bin/qubesdb-daemon` `fb0b4327…`, `/usr/bin/qubesdb-cmd` `e5bb9301…` and `/usr/lib64/libqubesdb.so` `93bd2e90…` are the files of the signed `qubes-db-4.3.3-1.fc41` and `qubes-db-libs-4.3.3-1.fc41` packages. I checked all three against my own signed download.
- The stock run 2A really ran that stock daemon. The trace prints its `/proc/<pid>/exe` and SHA-256, and the daemon loads no QubesDB library, so the executable alone identifies it.
- `libqubesdb.so` has stock content and a 3 December date (`1796272048` = 2026-12-03T04:27:28Z).
- Trace 44 did not change the four files it compared before and after.

### 5.2 What is left out

1. **In the official package, `/usr/sbin/qubesdb-daemon` is a symlink to `../bin/qubesdb-daemon`** (RPM file list of the signed 4.3.3 and 4.3.4 packages: size 21, mode `0120777`). Trace 44 line 19 shows `size=97880 mode=755` at that path. So in the lab `dom0` the symlink has been replaced by a regular 97,880-byte file. The summary says only that this path "had pre-existing `46b2bb70…`".
2. **That path is the one that matters.** `qubes-core-dom0` 4.3.53 starts every qube's QubesDB daemon from `/usr/sbin/qubesdb-daemon` (upstream source at tag `v4.3.53`: `qubes/config.py` line 58, `qubesdb_daemon_path`). So qubes started in the lab since 3 December will have been given the lab-built daemon, not the packaged one (this is inferred; see section 5.5). The summary does not say this.
3. **What that file is.** It matches, in size and date, the patched daemon that Trace 26 installed there on 3 December: `runs/live-11322/qubesdb-daemon.patched`, 97,880 bytes, SHA-256 `46b2bb70…`, built from `v4.3.3` plus two lab commits (header zeroing for `#11322`, and compiler-warning fixes). Its date `1796272036` is 2026-12-03T04:27:16Z, which is during that run: the run's raw log was last written at 04:27:28Z, the same second as the library's date.
4. **The SHA-256 `46b2bb70…` is not in Trace 44.** The summary introduces the note with "disclosed in trace". Only the size and date are in the trace. The digest is very likely right, for the reasons in point 3, but the published recording does not show it.
5. **The `rpm -V ... CLEAN` lines skip the package that owns the file.** Lines 15 and 16 verify `qubes-db-dom0`, `qubes-db-libs`, `python3-qubesdb` and the GUI packages. They do not verify `qubes-db`, which owns both `/usr/bin/qubesdb-daemon` and the `/usr/sbin/qubesdb-daemon` symlink. With a regular file in place of the symlink, `rpm -V qubes-db` cannot be clean. A reader who sees "CLEAN (content/size/mode/owner 100% stock)" next to three QubesDB package names will conclude that the QubesDB install is stock. It was not.
6. **"`dom0` `/usr` was left 100% untouched"** and the trace label `DOM0_USR_100PCT_UNTOUCHED_VERIFIED` mean only "this run did not change these four files". `/usr` was already not in its packaged state.

### 5.3 Does this weaken the Trace 44 results?

No. Every run in Trace 44 started a daemon chosen by full path and printed that process's executable and SHA-256. The leftover file was never the daemon under test. It will have been the test qube's first daemon when the qube booted (the trace does not show that process); the script killed whatever daemon was running before each run.

### 5.4 Why the file is there: the published Trace 26 omits a failed restore

I compared the raw console log of the 3 December run (`runs/live-11322/live-11322-trace.txt`) with the published `traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt`. After removing colour codes and carriage returns, they differ in exactly two lines (`qdb/dec03-raw-log.normalised.txt` in this folder is the cleaned raw log):

```
34d33
< /usr/bin/cp: cannot stat '/root/live-11322/qubesdb-daemon.orig': No such file or directory
35a35
> === [LIVE #11322 COMPLETE: 26/45 LEAKED BYTES PRE-FIX -> 0/45 POST-FIX] ===
```

- The raw log ends with a failed `cp` from `qubesdb-daemon.orig`, by its name the saved original daemon. The published trace does not have that line.
- The published trace ends with a "COMPLETE" banner that is not in the raw log.

I state only what the two files show; I do not know how the difference arose. The effect is that the published trace gives no hint that `dom0` was left with a patched daemon. The `26/45 -> 0/45` result of Trace 26 itself is not affected: its stock phase ran before the swap.

### 5.5 What I could not check, and the commands that would

I did not look at `dom0`. Points 1 to 3 above rest on one `stat` line in Trace 44 (taken at 03:05 UTC on 9 December) plus the package file list and the size match. These read-only commands in `dom0` would settle it:

```bash
stat -c '%F size=%s mode=%a mtime=%y' /usr/sbin/qubesdb-daemon   # stock: "symbolic link size=21 mode=777"
readlink /usr/sbin/qubesdb-daemon                                # stock: ../bin/qubesdb-daemon
sha256sum /usr/sbin/qubesdb-daemon /usr/bin/qubesdb-daemon       # stock: both fb0b4327…
rpm -V qubes-db qubes-db-libs qubes-db-dom0 python3-qubesdb      # stock: no output
for p in $(pgrep -x qubesdb-daemon); do readlink "/proc/$p/exe"; done | sort | uniq -c
```

### 5.6 Required changes

**(a) Lab owner, in `dom0` (not done by me, and not tested by me):** put the packaged files back, for example by reinstalling the two packages (`sudo qubes-dom0-update --action=reinstall qubes-db qubes-db-libs`), check that the `rpm -V` line above prints nothing, and restart the qubes (or the lab VM) so that no running daemon is the lab build. Record the output of the section 5.5 commands before and after.

**(b) Trace 44.** Preferred: after (a), record it again (it takes two minutes) with three script changes: add `qubes-db` to both `rpm -V` lines; print `stat`, `readlink` and `sha256sum` of `/usr/sbin/qubesdb-daemon`; print the `/proc/<pid>/exe` of the daemon that `qubesd` started before killing it. Minimum, if it is published as recorded: replace the note in `SUMMARY.md` with the text in section 7.1 (item S3) and put the same note directly beside every link to Trace 44.

**(c) Trace 26.** Publish a correction beside it. Suggested text (confirm the state of `dom0` with the section 5.5 commands first):

> Correction, 9 December 2026. The raw log of this run ends with `/usr/bin/cp: cannot stat '/root/live-11322/qubesdb-daemon.orig': No such file or directory`. That line is missing above, and the final `=== [LIVE #11322 COMPLETE ...] ===` line was not part of the raw log. The restore of the packaged daemon failed: from 3 December 2026, 04:27 UTC, `/usr/sbin/qubesdb-daemon` in the lab `dom0` was this test's patched build (4.3.3 plus the `#11322` header-zeroing change and compiler-warning fixes) and not the package's symlink to `/usr/bin/qubesdb-daemon`. The measured result (`26/45` before, `0/45` after) is not affected.

**(d) `docs/aws-qubes-lab.md`.** Add the note in section 7.9. It tells readers that live traces recorded after 3 December 2026, 04:27 UTC, ran on a `dom0` where newly started qubes got that lab-built QubesDB daemon. I have not gone through those traces; someone should check whether any of them states that `dom0` was stock.

## 6. Secret scan

I loaded the ten patterns from `tracker/verification/maintainer-triage/secret_scan.py` (SHA-256 `a75932fb…`) and applied them to every file in the lane: all 40 regular files, including the PNGs, the compiled binaries and the `.pyc` files. `secret_scan.py` has no pattern for bare IP addresses or bare machine IDs, so I added my own checks.

| Check | Result |
|---|---|
| The 10 project patterns (AWS keys, GitHub tokens, private keys, authorization headers, `systemd.machine_id=`, EC2 resource IDs, VPC/subnet IDs, internal host names, EC2 public DNS names) | **0 matches** |
| My 10 extra patterns (SSH keys and fingerprints, ARNs, account IDs, machine-ID assignments, private paths, e-mail addresses, MAC addresses, UUIDs, password/token assignments) | **0 matches** |
| Any IPv4-shaped text at all, in any file | **0** (there is none, public or private) |
| Exact search for this host's own identifiers, read at run time and never printed: instance ID, public and private address (dotted and dashed), host names, MAC, AMI, reservation, zone, account ID, machine ID, boot ID; plus the lab address and the two instance IDs from the standing rules | **0 occurrences** of 20 identifiers |
| Stand-alone 32-hex strings (the shape of a machine ID) in the text files | **0** |
| PNG metadata | none (only `IHDR`, `IDAT`, `IEND`) |
| Text visible in the screenshots | date and time, the word `user`, the test qube's name and window titles |
| Paths inside the rebuilt binaries | only `/tmp/build/...` (the container's build directory) |

Not secrets, but remove before publishing: the `**Workspace:**` line in `SUMMARY.md` (an internal lab path) and the two `__pycache__` folders under `reproducers/` (the tracker's `.gitignore` already excludes them).

One limit: I could not search for the lab `dom0`'s own machine ID, because I did not read `dom0`. There is no 32-hex string in any text file of the lane, so it cannot be there.

## 7. Exact wording

Line numbers are those of `tracker/` at commit `101c354`. In every text below, "Trace 43" should link to `traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt` and "Trace 44" to `traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt`, with the right relative path for the file.

**Fixed facts to use everywhere** (each one checked in this review):

- `qvm-features <qube> gui-override-redirect disabled` reaches `qubes-guid` through a file, not through the command line. `qvm-start-daemon` (`qubesadmin/tools/qvm_start_daemon.py` in `qubes-core-admin-client` 4.3.36, `common_guid_args()`) writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<xid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<xid>`.
- `qubes-guid` itself also accepts `--override-redirect=disabled` (or `--override-redirect disabled`). **There is no short option.** Never write `-o` or `-r`. On the signed 4.3.18 and 4.3.20 binaries: `-o disabled` gives `invalid option -- 'o'`; `-r disabled` gives `invalid option -- 'r'`; `--override-redirect=bogus` gives `Unsupported argument to --override-redirect=`; `--override-redirect=disabled` is accepted (`cli/guid_cli_probe*.out`).
- `<xid>` is the qube's Xen domain ID (`qvm-prefs <qube> xid`).
- Evidence label for Trace 43: **live, lab-assisted, 4.3.20 binary run from a temporary directory (not installed)**. For Trace 44: **live, lab-assisted, 4.3.4 binaries run from a temporary directory (not installed)**; its `s6-3` check used a stand-in daemon.

### 7.1 Lane `SUMMARY.md`

**S1.** Line 26. Replace

> `qubes-guid` also supports the direct CLI flag `--override-redirect=disabled` (short option `-r disabled` in `xside.c:4457`; `-o` is not a `qubes-guid` option).

with

> `qubes-guid` also accepts the long command-line option `--override-redirect=disabled` (`gui-daemon/xside.c` line 4258 in upstream `v4.3.20`, handled at line 4556). It has no short form: the signed 4.3.18 and 4.3.20 binaries reject both `-o` and `-r` as invalid options.

**S2.** Line 11. Replace "Closes the three caveats noted in `README.md` (Rank 4, Rank 8, and Section 2 `47-MEDIUM`):" with

> Narrows three caveats noted in `README.md` (Rank 4, Rank 8, and Section 2 `47-MEDIUM`). Still open afterwards: the popup with no image at all was not run live (only the `1x1`-image popup was); a restart of the qube with the workaround was not tested; 4.3.20 was not installed in `dom0`, and the faulty run B1 was started by hand.

**S3.** The note under "Part 1" of Trace 44. Replace the whole parenthesis with the text below. Its statements about what the file is rest on the evidence in section 5; confirm them with the section 5.5 commands, and print the hash, before publishing.

> *(State of the lab `dom0` before this trace, from lines 15 to 27 of the trace. `/usr/bin/qubesdb-daemon` (`fb0b4327…`) and `/usr/lib64/libqubesdb.so` (`93bd2e90…`) have the content of the official 4.3.3 packages. `/usr/sbin/qubesdb-daemon` does not. The package ships it as a symlink to `/usr/bin/qubesdb-daemon`; in the lab it is a 97,880-byte lab-built daemon, left behind on 3 December 2026 when the restore step of Trace 26 failed. This trace prints its size and date but not its hash (expected: `46b2bb70…`). `qubesd` starts every qube's QubesDB daemon from that path, so the test qube's first daemon will have been the lab build (the trace does not show that process); the script killed it and started each daemon under test by full path, and printed `/proc/<pid>/exe` and the SHA-256 of each. The `rpm -V` lines in this trace do not cover the `qubes-db` package, which owns that file. The trace did not change any of the four files it compared before and after.)*

**S4.** Line 5, the "Lab safety & isolation" paragraph. Replace everything after its first sentence with

> Nothing was installed in `dom0`: the official R4.3 RPMs were checked with `rpm -K -v` against the Qubes R4.3 key `7f3fada4` and unpacked under `/var/tmp/t43/` and `/var/tmp/t44/`. `dom0` was not in fully packaged state beforehand (see the note on `/usr/sbin/qubesdb-daemon` in section 2). The throwaway offline test qubes `t43-gui-vm` and `t44-qdb-vm` (`netvm=""`, `label=red`) were removed after recording; `t44-qdb-vm` did not shut down within 60 seconds (`qvm-shutdown: error: Failed to shut down`) and was killed first. `sys-net` was used only to download the four `qubes-db` RPMs. For Trace 43 the script pauses the `qvm-start-daemon` watcher in `dom0` for the run and stops the `dom0` screensaver, if they are running.

(If `/var/tmp/t43` and `/var/tmp/t44` were deleted by hand afterwards, say "deleted by hand afterwards"; no trace line shows it.)

**S5.** The `s6-3` row (line 78). Replace "Both **`CRASHED signal=6 (Aborted)`**" with

> Both end in an abort (signal 6): the bad type at the library's own `assert()`, the oversized length at the C library's overflow check after `malloc(data_len+1)` wraps to `malloc(0)`. The peer was a stand-in daemon on a socketpair.

**S6.** Rows C3 and C4 (lines 41 and 42): replace "Dec-08 `F1`-revised" with "`F1`-revised (built 6 December 2026, published 8 December)".

**S7.** Add the "How the test was set up" paragraph from section 3.6 to section 1, and this sentence to section 2:

> How the test was set up (lab-assisted). The `dom0` QubesDB daemon of the throwaway qube was killed and started again by hand for each run, as user `user` with group `qubes`, from the binary under test; `qubesd` did not start it. Inside the qube the QubesDB service was stopped and a script (as root) spoke the protocol on vchan port 111. The `s6-3` check used a stand-in daemon on a socketpair.

**S8.** Delete line 3 (`**Workspace:**`, an internal path).

### 7.2 `README.md`, rank 4 (line 21, last sentence of the row)

Replace

> upstream's fix was re-checked here only in `Xvfb` (`1264/1264`), not on a live `dom0`.

with

> upstream's fix was re-checked here on the live lab `dom0` `:0` in Trace 43, part A: on the same popup the installed 4.3.18 painted `0/1264` red border pixels and the `qubes-guid` from the signed `4.3.20-1.fc41` package painted `1264/1264` ([screenshots](../../../../traces/43-shots)). Lab-assisted: a test program replaced the qube's GUI agent, and the 4.3.20 binary was run from a temporary directory next to the installed 4.3.18 (4.3.20 was not installed in `dom0`). Only the popup with a `1x1` image was run live; the popup with no image was checked only in `Xvfb`.

### 7.3 `README.md`, rank 8 (line 25)

In the last cell replace

> (`qvm-features <qube> gui-override-redirect disabled`; tested live on stock 4.3.18 only).

with

> (`qvm-features <qube> gui-override-redirect disabled`; tested live with the installed 4.3.18 in Trace 42 and with the signed 4.3.20 binary in Trace 43, part B: 5 of 5 faulty without the setting, 0 of 5 with it; lab-assisted, 4.3.20 not installed, and a restart of the qube was not tested).

Leave the rest of the row as it is. In particular keep "dom0 not updated to `security-testing`".

### 7.4 `README.md`, section 2, the `47-MEDIUM` row (line 41)

Replace

> Lab-assisted real `qubes-guid` on `Xvfb` (plain `v4.3.20`: exits → stays alive) and an isolated live `dom0` `:99` X server in [Trace 39](../../../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) (`EXITED -> ALIVE`; its "before" binary carried this project's earlier patches);

with

> Lab-assisted real `qubes-guid` on `Xvfb` (plain `v4.3.20`: exits → stays alive) and on a separate `Xvnc :99` server inside the live lab `dom0` in Trace 43, part C: the installed 4.3.18 `qubes-guid` and the one from the signed 4.3.20 package both exit (`BadValue` in `X_GetProperty`, exit code 1); the same two versions built with the fix stay alive and log `Invalid _NET_WORKAREA property`. A test script in `dom0` set the two root-window properties. ([Trace 39](../../../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) showed the same earlier with a "before" binary that carried this project's earlier patches.)

Keep "No qube can cause this; no security impact demonstrated."

### 7.5 `advisories/01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md`

Line 5. Replace

> Upstream's fix was re-checked by this repository only in `Xvfb` (`1264/1264` border pixels on zero-image and `1x1` popups, [Round-3 cross-signoff](cross-signoff-rounds-1-2-3.md)), not on a live `dom0`.

with

> Upstream's fix was re-checked by this repository in `Xvfb` (`1264/1264` border pixels on zero-image and `1x1` popups, [Round-3 cross-signoff](cross-signoff-rounds-1-2-3.md)) and, for the `1x1` popup, on the live lab `dom0` `:0` in Trace 43, part A: the installed 4.3.18 painted `0/1264` red border pixels and the `qubes-guid` from the signed `qubes-gui-daemon-4.3.20-1.fc41` package painted `1264/1264`. That run was lab-assisted (a test program replaced the qube's GUI agent; `qubes-guid` was started by hand) and ran the 4.3.20 binary from a temporary directory; 4.3.20 was not installed in the lab `dom0`. The zero-image popup was not run live.

Line 76. After "(which `qvm-start-daemon` translates into `override_redirect = "disabled"` for `qubes-guid`" add: ", written to `/var/run/qubes/guid-conf.<xid>` and passed with `-C`".

Line 86. Change "shown live with the 4.3.20 binary in Trace 42" to "shown live with the 4.3.20 binary in Traces 42 and 43".

### 7.6 `advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md`

Line 16 (Workaround row). Replace "Tested live on stock 4.3.18 only, with `qvm-start-daemon` on the running qube; a restart of the qube was not tested." with

> Tested live with the installed 4.3.18 (Trace 42, run 5) and with the `qubes-guid` from the signed 4.3.20 package (Trace 43, part B), each time with `qvm-start-daemon` on the running qube: 0 of 5 faulty in each. A restart of the qube was not tested.

Line 28. Add at the end:

> Trace 43, part B, repeated the workaround with the signed 4.3.20 binary: 5 of 5 faulty without the setting, 0 of 5 with it.

Line 252 (first paragraph of "Immediate workaround"). Replace the whole paragraph with

> `qvm-features <qube> gui-override-redirect disabled`. It applies from the next start of that qube's GUI daemon. Tested live twice, each time by running `qvm-start-daemon <qube>` on the running qube: with the installed 4.3.18 (Trace 42, run 5) and with the `qubes-guid` from the signed 4.3.20 package (Trace 43, part B). Result: 0 of 5 faulty each time; with the same 4.3.20 binary and no setting, 5 of 5 faulty. A restart of the qube was not tested. The setting makes that qube's menus and tooltips ordinary windows.
>
> How it works: `qvm-start-daemon` writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<xid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<xid>`. It does not put the setting on the command line. Starting `qubes-guid` by hand with the long option `--override-redirect=disabled` had the same effect (Trace 43, run B3: 0 of 5); there is no short option.
>
> Both tests were lab-assisted. In Trace 42 the monitor-layout call hung because the qube's GUI agent had been stopped for the test; it was killed by hand after 651 seconds, and the recording shows the pause. In Trace 43 the qube's monitor-layout service was replaced by a stub, so the call returned at once; the 4.3.20 binary was run from a temporary directory and `qvm-start-daemon` was pointed at it.

Line 255 (comment in the code block). Replace with

> `# Per qube (tested live with qvm-start-daemon: Trace 42 run 5 on 4.3.18, Trace 43 part B on the 4.3.20 binary):`

Line 277. After "is what Trace 42 shows for run 5 (...)" add: "and what Trace 43 shows for run B2 (`/var/run/qubes/guid-conf.18`)".

Line 299 (limitation 7). Replace the last sentence "Run 5 used 4.3.18 only." with

> Run 5 used 4.3.18 only; Trace 43, part B, repeated it with the 4.3.20 binary, with the monitor-layout service of the qube replaced by a stub.

Line 302. **Keep "not yet done".** Add:

> Trace 43 did not do this either: 4.3.20 was again run from a temporary directory, and the faulty run was again started by hand.

### 7.7 `advisories/02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md`

Line 11 ("How it was proven"). Replace the last sentence, from "Also on an isolated live dom0 X server" to the end of the cell, with

> Also on a separate `Xvnc :99` server inside the live lab `dom0`, with the official binaries (Trace 43, part C): the installed `qubes-guid` 4.3.18 and the one from the signed 4.3.20 package both exit (`BadValue` in `X_GetProperty`, exit code 1); `v4.3.18` and `v4.3.20` with the fix stay alive and log `Invalid _NET_WORKAREA property ... Using old values`. A test script in `dom0` set the two properties. ([Trace 39](../../../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) showed `EXITED -> ALIVE` earlier, with a "before" binary that carried this project's earlier patches.)

Line 29. Replace the first sentence with

> The `_NET_WORKAREA` exit was shown on plain `v4.3.20` and upstream `main` in `Xvfb`, and on the official 4.3.18 and 4.3.20 `qubes-guid` binaries in Trace 43, part C.

Keep line 9 as it is ("dom0 only; no security impact demonstrated").

### 7.8 `advisories/WORKAROUNDS.md`

**§2, line 212.** Replace the parenthesis "(note that `/etc/qubes/guid.conf` is no longer read directly in Qubes OS 4.3; `qvm-start-daemon` translates `gui-override-redirect`)" with

> (`qvm-start-daemon` writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<xid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<xid>`, so `/etc/qubes/guid.conf` is not read for qubes started the normal way; `qubes-guid` has no short option for this setting, only `--override-redirect=disabled`)

**§2, "Upstream status" paragraph (line 224).** Replace "Upstream's fix was re-checked only in `Xvfb` (`1264/1264` border pixels, [Round-3 cross-signoff](cross-signoff-rounds-1-2-3.md))." with

> Upstream's fix was re-checked in `Xvfb` (`1264/1264` border pixels, [Round-3 cross-signoff](cross-signoff-rounds-1-2-3.md)) and live on the lab `dom0` in Trace 43, part A: `0/1264` with the installed 4.3.18, `1264/1264` with the `qubes-guid` from the signed 4.3.20 package (lab-assisted; the popup with a `1x1` image only; 4.3.20 run from a temporary directory, not installed).

**§2, "Verify After Mitigation".** Add the second check that §18.2 already has:

```bash
grep override_redirect "/var/run/qubes/guid-conf.$(qvm-prefs untrusted xid)"
# expected after the qube's GUI daemon has been started again: override_redirect = "disabled";
```

**Summary table, the row for section 2 (line 29).** Replace "or upstream `4.3.20` once it reaches your repositories (checked here only in `Xvfb`)." with

> or upstream `4.3.20` once it reaches your repositories (re-checked here live with the signed 4.3.20 binary in Trace 43, part A; lab-assisted, not installed).

**§18.2, line 1034.** After "(Trace 42, 5 of 5 faulty on each stock build)" add: "; repeated with the 4.3.20 binary in Trace 43, part B (5 of 5)".

**§18.2, the paragraph after the Workaround code block (line 1055).** Replace it with the same three paragraphs as in section 7.6 for line 252, without their first sentence (the command is already in the code block above it), and end with "(Sources: Trace 42, run 5; Trace 43, part B.)"

**§18.2, line 1067.** Replace "The second line is what Trace 42 shows for run 5." with "The second line is what Trace 42 shows for run 5 and Trace 43 for run B2."

**Summary table, the row for 18.2 (line 15).** Replace

> **Yes, on stock 4.3.18 only (tested live in [Trace 42](../../../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), run 5: 0 of 5; the qube's monitor-layout call had to be killed by hand during that run):**

with

> **Yes (tested live, lab-assisted, with the installed 4.3.18 in [Trace 42](../../../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), run 5, and with the signed 4.3.20 binary in Trace 43, part B: 0 of 5 faulty in each):**

Keep "(the test restarted only the qube's GUI daemon with `qvm-start-daemon`; a full restart was not tested)".

### 7.9 `docs/aws-qubes-lab.md`

Line 15. Replace the first sentence after "Verified package versions on the live system." with

> The newest record of the `dom0` packages is Trace 43 (9 December 2026, 02:43 UTC) and Trace 44 (03:05 UTC): still `xen-hypervisor-4.19.6-6.fc41`, kernel `6.18.64-1.qubes.fc41`, `qubes-gui-daemon-4.3.18-1.fc41`, `qubes-gui-dom0-4.3.18-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41` and `qubes-db-4.3.3-1.fc41`. The `qubes-guid` of `qubes-gui-daemon-4.3.20-1.fc41` and the binaries of `qubes-db-4.3.4-1.fc41` were run from temporary directories, not installed. Trace 42 (8 December 2026, 02:24 UTC) recorded the same Xen, kernel and GUI package versions.

Line 17. After the sentence about Trace 42 add:

> Trace 43 did the same for the QSB-128 border fix, the `gui-override-redirect` workaround and the `_NET_WORKAREA` exit. `qubes-db-4.3.4-1.fc41` (in R4.3 `current-testing` only on 9 December 2026) is not installed either; Trace 44 ran its binaries from a temporary directory.

Add this note under the package table. **Confirm it first with the commands in section 5.5**, and complete the last sentence:

> **One `dom0` file is not the packaged one.** From 3 December 2026, 04:27 UTC, `/usr/sbin/qubesdb-daemon` in the lab `dom0` is a lab build (`qubes-db` 4.3.3 plus this project's first `#11322` header-zeroing change and compiler-warning fixes), left there when the restore step of the Trace 26 run failed. In the official package that path is a symlink to `/usr/bin/qubesdb-daemon`, and `qubesd` starts every qube's QubesDB daemon from it. So qubes started in the lab after that time ran the lab build, not the packaged daemon. `/usr/bin/qubesdb-daemon` and `/usr/lib64/libqubesdb.so` have the packaged content. The `rpm -V` lines printed in Traces 43 and 44 do not show this, because they do not check the `qubes-db` package. Put right on [date] by [how].

### 7.10 Optional: rank 10 and `18-MEDIUM` (`#11322`)

Trace 44 is the first run of upstream's own fix on this lab. If it is cited, use:

> Upstream's fix was confirmed live in Trace 44: the binaries of the signed `qubes-db-4.3.4-1.fc41` package, run from a temporary directory in the lab `dom0` (not installed), sent `0/45` such bytes where 4.3.3 sent `26/45`, also when the client was still 4.3.3. Lab-assisted: the qube's `dom0` QubesDB daemon was restarted by hand for each run.

Do not change "No kernel KASLR leak, secret leak, or exploit chain was shown" on the strength of Trace 44; it shows nothing new there.

## 8. Reproducer READMEs: what to add

Neither README says how to build the helpers or what must be in place first. With the commands below I got, byte for byte, the helper binaries whose SHA-256 the traces print.

**`reproducers/trace43/README.md`**: build inside a Fedora 44 qube or container with `qubes-libvchan-xen-devel`, `xen-devel` and `qubes-gui-common-devel` 4.3.1 (for `qubes-gui-protocol.h`). I used gcc 16.2.1-3, `qubes-libvchan-xen-devel` 4.2.8 and `xen-devel` 4.21.2, and supplied the header from `qubes-gui-common` `v4.3.1` with an extra `-I`:

```bash
gcc -O2 -Wall -Wextra -Werror $(pkg-config --cflags vchan-xen) t43_guest_popup_and_p402.c \
    $(pkg-config --libs vchan-xen xengnttab) -o t43_guest_popup_and_p402    # sha256 8cbb58e2…
gcc -O2 -Wall -Wextra -Werror $(pkg-config --cflags vchan-xen) t42_guest_icccm.c \
    $(pkg-config --libs vchan-xen xengnttab) -o t42_guest_icccm             # sha256 83129ced…
```

Also list what `run_trace_43.sh` expects in `/var/tmp/t43` before it starts, and drop the word "self-contained":

- `rpms/qubes-gui-daemon-4.3.20-1.fc41.x86_64.rpm` (SHA-256 `4450b097c85459c1e4abc4d1d4101d59d7b20787d8ec1e94311f8fdf1efca936`) and `rpms/qubes-gui-dom0-4.3.20-1.fc41.x86_64.rpm` (`30f023ad99ba9bc43570b3fff52648abde9a30bec94d375091d9e92c46328653`), from R4.3 `current-testing` or `security-testing`. The second one is only signature-checked; the script never unpacks it.
- `qubes-guid.plain-v4318-post-p4` and `qubes-guid.plain-v4320-post-p4` (the two `+P4` builds; say where their build record is).
- the two compiled helpers above, and `t43_dom0_suite.py`.

Add the "How the test was set up" paragraph from section 3.6, and a warning that the script pauses the `qvm-start-daemon` watcher and stops the screensaver of the machine it runs on.

**`reproducers/trace44/README.md`**: build inside Fedora 41 with `qubes-db-devel` (I used gcc 14.3.1-4 and `qubes-db-devel` 4.3.3, in `localhost/live-r43-fc41`):

```bash
gcc -O2 -Wall -Wextra -Werror -shared -fPIC t44_argv_spy.c -o t44_argv_spy.so   # sha256 ec78b3c8…
gcc -O2 -Wall -Wextra -Werror t44_s6_wire_probe.c -lqubesdb -o t44_s6_wire_probe # sha256 d8dbf071…
```

Also say how the `4.3.4 + s6 + Pass-2` binaries are made, since the script expects them in `/var/tmp/t44/patched/`: upstream `v4.3.4` (`ec6e82998c`), then `qubes-core-qubesdb-r43-v434.patch`, then `qubes-core-qubesdb-pass2-r43-v434.patch`, then, at `/tmp/build` inside the Fedora 41 build image, `eval "$(rpm --eval '%{?set_build_flags}')"; make PYTHON=/usr/bin/python3 all`. That gives `6160aa3c…`, `2f58edde…`, `ec31b9cb…`, `08360bf6…`. Add the sentence from S7 and the `dom0` state note from S3.

## 9. Smaller points (not blocking)

1. **`__pycache__` folders** under both `reproducers/` folders (five `.pyc` files) are not in `SHA256SUMS.txt`. Do not publish them.
2. **`qdb-patched-out/`** (five files) is not in `SHA256SUMS.txt` either. Either add it or state that the binaries are not published and can be rebuilt as in section 8.
3. **Add the regression-suite log** to back "10/10". Mine is in `qdbbuild/regress-patched.out`; the fail-before run is `qdbbuild/regress-s6only.out`.
4. **`shm.id.0` in Part C.** Its date (`1796784351` = 02:45:51 UTC) falls inside the recording, about half a minute before Part C began, while run B3 was using the real display. The trace's before/after comparison covers Part C only, and across Part C the file is unchanged. The stronger evidence that Part C did not touch `:0` is the unchanged `xprop` output, which the trace also shows.
5. **Trials 1 to 4 and run B3 have no screenshots.** If the run is repeated, keeping the state-C screenshot of every trial would make all `5/5` and `0/5` totals recountable.
6. **`s6-1`, a control I added:** without `-r`, the argument is not modified on either build. So the trace's result is specific to raw mode, as the patch message says.
7. **The `#11322` bytes** in Trace 44 (and in the published Trace 26) include one value with the shape of a stack canary (eight bytes, lowest byte zero). It belongs to a `qubesdb-write` process that had already exited. I did not confirm what the value is. It changes nothing about placement; it is noted so that nobody is surprised by it later.
8. **This is the `claude-fable-5-2` review only.** It does not stand in for the `gemini-4-carbon` review that the standing rules also require.

## 10. Files in this folder

| Path | What it is |
|---|---|
| `review.md` | this file |
| `lane-snapshot-at-start.sha256`, `lane-snapshot-now.sha256` | SHA-256 of all 40 lane files when I started and when I finished (identical) |
| `png/fable_png.py` | my PNG decoder |
| `png/partA_check.*`, `png/partB_check.*` | recount of every Part A and Part B figure |
| `png/explain_pixels.*`, `png/overlay_check.*`, `png/blob_check.py`, `png/overview.py`, `png/ascii_crop.py` | the search for anything overlapping a measured region |
| `cast/cast_check.*`, `cast/cast_timing.py` | `.cast` validation and timing |
| `rpm/dl/` | the official RPMs I downloaded (two repositories each where available) |
| `rpm/x/` | the unpacked packages; `rpm/rpmdb/` is the private RPM database with the Qubes R4.3 key |
| `cli/guid_cli_probe*.sh`, `*.out` | what the signed `qubes-guid` 4.3.18 and 4.3.20 do with `-r`, `-o`, `--override-redirect=` and `-C` |
| `build/` | strict compiles of the four C reproducers on Fedora 41 and 44, with outputs |
| `qdbbuild/` | my rebuild of `v4.3.4 + s6 + Pass-2` (`build-patched.out`) and the regression runs (`regress-*.out`) |
| `s6/` | my own wire probe and stand-in daemon, and the off-line re-runs of `s6-1`, `s6-2`, `s6-3` |
| `qdb/hdr_recount.*` | recount of the `#11322` bytes from the raw headers |
| `qdb/dec03-raw-log.normalised.txt` | the 3 December raw log with colour codes removed, for the comparison in section 5.4 |
| `summary/summary_xcheck.*` | every digest, PID and figure in `SUMMARY.md` checked against the trace text |
| `secrets/*.py`, `*.out` | the secret scans (labels and counts only; no identifier is stored or printed) |

## Round-2 Addendum (9 December 2026)

- **Reviewer:** `anthropic/claude-fable-5-2`, 9 December 2026, 04:43 to 05:05 UTC.
- **Reviewed:** the lane as changed after round 1 (31 files; `round2/lane-snapshot-round2-start.sha256`). It did not change while I worked.
- **Verdict: PASS on the evidence. Four small wrong facts in the new text must be corrected before it is published.**

The re-recorded Trace 44, the checksums and all five change requests of section 1 pass. Nothing needs to be recorded again and no result changes. The four corrections in R2.2 are one-line edits with the replacement text given; once they are made I need no further round.

### R2.1 What I verified

| Item | Result |
|---|---|
| `SHA256SUMS.txt` | **29 of 29 OK.** `43-shots/SHA256SUMS.txt` 10 of 10. Only the two manifest files themselves are outside it. |
| Trace 43 `.txt`, `.cast`, the 10 screenshots, and all five Trace 43 scripts and sources | **Byte-identical to round 1.** Sections 3.2 to 3.5 stand. |
| Trace 44 `.txt` (`66414d0f…`) and `.cast` (`9f53435c…`) | Valid asciinema v2: 183 lines (1 header, 182 events), times in order, no escape codes. Replaying it gives the `.txt` byte for byte. Header time = `Date:` = 2026-12-09T04:34:59Z; it runs 66.6 seconds. |
| `dom0` state as the new trace prints it | `rpm -V` now includes `qubes-db` (six packages) and is clean before and after (lines 16 and 179). `/usr/sbin/qubesdb-daemon` is a symbolic link, size 21, to `../bin/qubesdb-daemon`; its hash through the link is `fb0b4327…` (lines 19, 22, 27). `libqubesdb.so` has the packaged date. The daemon that `qubesd` itself started for the test qube is `/usr/bin/qubesdb-daemon`, `fb0b4327…` (line 83). |
| Every digest in the trace | All 23 `sha256sum` lines, 8 `exe=… sha256=…` lines, 8 client references and 6 `s6` binary references equal my own round-1 references (signed downloads, my rebuild, my helper builds). |
| Every assertion | `26/45`, then `0/45` three times, recounted from the new raw headers. Every `Q1`, `Q2`, `WATCH`, `UNWATCH`, `s6-1`, `s6-2`, `s6-3` result line says the same as in round 1, so section 4.3 applies unchanged. |
| Clean shutdown | Confirmed by timing: `T44_VM_SHUTDOWN: CLEAN` comes 4.7 seconds after the previous line, far inside the 30-second limit, so the qube halted by itself. `--force` in `qvm-shutdown` only overrides the "other qubes depend on this one" check. The script now shuts the qube down before it stops the qube's `dom0` daemon. |
| Changed scripts | I read the new `run_trace_44.sh` in full: each new output line is printed by a real check. In `t44_dom0_qdb_tests.py` the wrong docstring line is corrected, and the new hash `bc0ac099…` is the one the trace prints. `record_trace_44_dom0.py` now writes its two files to `/var/tmp`. (The round-1 copies are gone, so I could not diff; the size changes, 21 and 8 bytes, are exactly those of the docstring line and the two paths.) `bash -n`, `shellcheck` and Python syntax checks are clean. |
| The five change requests of section 1 | **All done.** (1) `-r disabled` is gone; the texts say there is no short option. (2) The `dom0` state is disclosed plainly, with a before and after record in `PROPOSED_TRACKER_NOTES.md` §1.1. (3) The Trace 26 note says what the two files I compared show. (4) All eight lab-assistance steps are in plain words in `SUMMARY.md` and the Trace 43 README. (5) The three overstatements are gone, and "not yet done" is kept for the open `08-MEDIUM` recommendation. |
| Smaller round-1 points | Done: build commands with hashes, the staging list, the `s6-3` wording, the F1 dates, the `BrokenPipeError` note, the `Workspace` line, and removal of `__pycache__` and `qdb-patched-out/`. |
| Secret scan, all 31 files | **0 matches**: the 10 project patterns, my 10 extra patterns, any IPv4-shaped text, and 20 literal identifiers of this host and lab. No internal paths in the new text files. |
| Threat-model placement | Unchanged. The notes keep every Trace 44 item in folder `02`. |

### R2.2 Four corrections (required: each is a wrong fact in the new text)

**1. A line number.** "`'r'` is omitted from `optstring` (`xside.c` line 4481)" is wrong for upstream `v4.3.20`, which the sentence names. There the option string is at line **4282**; line 4481 is a closing brace. (4482 is its line in this project's patched branch.) Change `4481` to `4282` in `SUMMARY.md` line 35, `PROPOSED_TRACKER_NOTES.md` line 7 and `reproducers/trace43/README.md` line 8.

**2. Xen is not a `current` package.** `SUMMARY.md` line 4 says "`dom0` `/usr` stayed on `current` (`qubes-gui-daemon-4.3.18-1.fc41`, `qubes-db-4.3.3-1.fc41`, `xen-hypervisor-4.19.6-6.fc41`)". The R4.3 `current` repository today lists Xen only up to `4.19.6-5`. `4.19.6-6` is in `security-testing`, where `4.19.6-7` is newer. Replace that sentence with:

> The installed `dom0` packages were left as they were: `qubes-gui-daemon-4.3.18-1.fc41` and `qubes-db-4.3.3-1.fc41` (the versions in `current`; the newer `4.3.20` in `security-testing` and `4.3.4` in `current-testing` were not installed), and `xen-hypervisor-4.19.6-6.fc41` (a `security-testing` build; the newer `4.19.6-7` was not installed).

In `PROPOSED_TRACKER_NOTES.md` line 104 (the text for `docs/aws-qubes-lab.md`, which lists the same Xen build) replace ", leaving `dom0` `/usr` on `current`" with ", and were not installed in `dom0`". The other "stayed on `current`" phrases each name one package, `qubes-gui-daemon` or `qubes-db`, and are true as written.

**3. Trace 44 README, step 2.** The command given (`make … all && make DESTDIR=/var/tmp/t44/patched … install`) builds the right four binaries but not the layout the README lists. I ran it: the daemon lands in `usr/bin/` and the Python module under `usr/local/lib64/`. `run_trace_44.sh` needs `usr/sbin/qubesdb-daemon` and `usr/lib64/python3.13/site-packages/…`, and would stop at its hash manifest (line 58). This sequence, which I also ran, gives every `patched/` path the script uses and the four stated hashes:

```bash
eval "$(rpm --eval '%{?set_build_flags}')"; make PYTHON=/usr/bin/python3 all
P=/var/tmp/t44/patched
install -D daemon/qubesdb-daemon "$P/usr/sbin/qubesdb-daemon"
make -C client DESTDIR="$P" install
install -D python/build/lib.linux-x86_64-cpython-313/qubesdb.cpython-313-x86_64-linux-gnu.so \
    "$P/usr/lib64/python3.13/site-packages/qubesdb.cpython-313-x86_64-linux-gnu.so"
```

**4. Trace 43 README, line 47.** It says both `+P4` binaries were built "from upstream `v4.3.18` and `v4.3.20` plus `qubes-gui-daemon-p4-r43-upstream.patch`". The build record says otherwise for 4.3.18, and I checked: that file applies to `v4.3.20` but not to `v4.3.18` (two hunks fail). Replace with:

> built on 6 December 2026 (`F1`-revised; patch text published 8 December 2026): `v4.3.20` plus `qubes-gui-daemon-p4-r43-upstream.patch`, and `v4.3.18` plus `plain-v4318-p4.patch` (the same added and removed lines, fitted to 4.3.18; not published; SHA-256 `91287c0c…`).

### R2.3 Four things to add

**1. Are four system qubes still running the lab-built daemon?** §1.1 of the notes says that before the restoration `sys-usb`, `sys-net`, `sys-firewall` and `sys-whonix` were running `46b2bb70…`. It does not say they were restarted afterwards, and a running daemon keeps its old program after the file is replaced. This `dom0` command (not run by me) shows it:

```bash
for p in $(pgrep -x qubesdb-daemon); do printf '%s %s\n' "$(tr '\0' ' ' < /proc/$p/cmdline)" "$(readlink /proc/$p/exe)"; done
```

A line ending in `/usr/sbin/qubesdb-daemon (deleted)`, or in any path other than `/usr/bin/qubesdb-daemon`, is a qube still on the lab build. Then add one of these two sentences to the Trace 26 note and to the lab-document note: "The four system qubes were restarted at [time] and now run the packaged daemon." or "The four system qubes that were already running (`sys-usb`, `sys-net`, `sys-firewall`, `sys-whonix`) keep the lab-built daemon until they are next restarted." This does not touch Trace 44: its test qube was offline, and line 83 shows its daemon was the packaged one.

**2. "Including during Traces 27–43" leaves out Trace 45.** Trace 45 was recorded from 03:57 to 04:18 UTC, before the 04:31 restoration. Write "Traces 27–43 and 45". (Trace 45 itself makes no claim that `dom0` was stock.)

**3. Keep the Trace 42 sentence.** The proposed workaround paragraph (notes §3.2) begins "Both live tests were lab-assisted" and then describes only Trace 43. Where it replaces the present paragraphs in `08-MEDIUM` (line 252) and `WORKAROUNDS.md` §18.2 (line 1055), keep the existing sentence about Trace 42: the monitor-layout call hung and was killed by hand after 651 seconds.

**4. The notes do not cover every stale sentence.** They give the main ones. If only those are applied, the documents will contradict themselves, for example "tested live on stock 4.3.18 only" next to the new summary row. Section 7 above remains the checklist for the rest: `WORKAROUNDS.md` line 224 and §18.2 lines 1034, 1055 and 1067; `08-MEDIUM` lines 16, 28, 255, 277 and 299; `02-HIGH` line 86; `47-MEDIUM` line 29; `docs/aws-qubes-lab.md` line 17.

### R2.4 Limits and cautions

- **I again did not touch `dom0`.** What I know of it is what the re-recorded trace prints (the state after the restoration) and what §1.1 of the notes writes down (the state before). The lane holds no verbatim capture of that 04:30 inspection; keep one if it still exists. The written record is consistent with everything I could check: the hash is that of the 3 December build kept on this host; the size and date are those in the first Trace 44; and `SM5....T.` is what `rpm -V` prints when a regular file stands where a package ships a symlink (I reproduced that in a throwaway container).
- **Do not quote the trace label as proof that all of `/usr` is stock.** `DOM0_USR_100PCT_STOCK_AND_UNTOUCHED_VERIFIED` is printed when the four files' `stat` lines are unchanged and the link points to `../bin/qubesdb-daemon`. The six-package `rpm -V` is the separate line above it. `SUMMARY.md` words this correctly: it names the six packages. In notes line 61, "a strictly `rpm -V`-clean `dom0`" should name the packages, as line 10 does.
- **The script's `CLEAN` test would not always prove a graceful shutdown.** `qvm-shutdown --wait --timeout 30` kills the qube when the limit is reached and can still exit 0. In this recording the 4.7-second timing settles it. For a future run, print the elapsed seconds.
- **The regression figures.** "`10/10` ... vs `3/10` pre-fix" in `SUMMARY.md` line 57 agrees with the project's published patch record (`patches/verified/post-saturation/pass2-unified/README.md`: "3/10 before, 10/10 after") and with my own run of the suite (`qdbbuild/regress-*.out`).
- Round-2 working files are in `round2/`; `round2/review-round1-as-delivered.md` is this file as it stood before the addendum. In this round I wrote nothing outside this folder and ran no git command that takes a lock.
