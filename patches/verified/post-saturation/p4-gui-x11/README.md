# p4-gui-x11: qubes-gui-daemon P4 series (override_redirect in a WM frame, `_NET_WORKAREA`)

**In one sentence each.** Commit 1/2 stops a qube from turning one of its own windows into an
override-redirect window *inside* a window-manager frame (where it could cover its own title bar and grow
past the 90% size limit), and makes qubes-guid withdraw a minimized window properly when the qube unmaps
it. Commit 2/2 stops qubes-guid (and with it every window of the qube) from exiting when two root-window
properties of the desktop disagree.

**Security status ([`47-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md), non-QSB).** P4-01 belongs in
`advisories/02-outside-threat-model-worth-fixing/`, not a QSB: a compromised GUI qube can place an
`override_redirect=1` window inside a WM frame, exceed the 90% popup cap (with a deterministic `5/5` non-race
minimized-window trigger `S09` on Xfwm4), and **100% cover its `[vmname]` titlebar** on any display or
workspace where `work_y < 24` (secondary monitors, bottom/side/auto-hidden Xfce panels, Qubes-patched `i3`,
and `awesome`), while `qubes-guid`'s 2 px coloured border (`0xcc0000`) stays drawn. P4-02 has no security
impact demonstrated (only a dom0 X client can create the `_NET_WORKAREA` mismatch). **Live Qubes OS 4.3.2
`dom0` pre/post verification** of the final `release4.3` patch (`qubes-guid.post-p4` `51a1bcb9...`) on `:0`
Xfwm4 (`7/10 -> 0/10` violations) and `:99` `Xvnc` (`EXITED -> ALIVE`) is published in
**[Live Trace 39](../../../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt)**; the multi-WM
container matrix below ran on Xvfb 21.1.21 on the AWS build host.

**Upstream moved during this stage.** qubes-gui-daemon on GitHub changed after the 13:14 UTC freshness
check: `main` went from `9d1dc9648e` to `4d8c2519ec` (14:30 UTC, merge of upstream's `border-bypass` branch,
its own fix for `QubesOS/qubes-issues#11316`, plus clipboard fixes) and `release4.3` from `1fec627cf1` to
`0542143e1b` (15:51 UTC, version 4.3.20 with the same fixes; `qubes-gui-daemon-4.3.20-1.fc41` is now in R4.3 `current-testing` and `security-testing`, while R4.3 `current` still ships `4.3.18-1.fc41`). Two of the seven verified prerequisites no
longer apply there, so the two verified-stack files can only be applied on the tested base; the two
`-upstream` files were rebased onto the new heads and re-tested. Details: [Upstream moved](#upstream-moved-on-5-december-2026).

**Full stack on today's heads (close-out, 5 December 2026).** Two more files carry the same series for
today's heads *with* the five verified patches that still apply there (`-v4320-stack`, for version 4.3.20).
They apply with strict `git am`, build with `-Wall -Wextra -Werror` and ASan/UBSan without a warning, and
were re-tested on those heads. Details: [Full stack on today's heads](#full-stack-on-todays-heads).

## Files

| File | Apply on | Commits |
|---|---|---|
| `qubes-gui-daemon-p4-main.patch` | tested base `main` @ `9d1dc9648e` + the 7 verified qubes-gui-daemon patches (below); not today's head, see above | 2 |
| `qubes-gui-daemon-p4-r43.patch` | tested base `release4.3` @ `1fec627cf1` + the same 7 patches (`-r43`); not today's head | 2 |
| `qubes-gui-daemon-p4-main-upstream.patch` | plain `origin/main` @ `4d8c2519ec` (GitHub head at 19:03, 19:40 and 20:28 UTC) | 2 |
| `qubes-gui-daemon-p4-r43-upstream.patch` | plain `origin/release4.3` @ `0542143e1b` (GitHub head at 19:03, 19:40 and 20:28 UTC) | 2 |
| `qubes-gui-daemon-p4-main-v4320-stack.patch` | `origin/main` @ `4d8c2519ec` + the 5 verified patches that still apply there (below, `-main`) | 2 |
| `qubes-gui-daemon-p4-r43-v4320-stack.patch` | `origin/release4.3` @ `0542143e1b` (= tag `v4.3.20`) + the same 5 patches (`-r43`) | 2 |

The 7 verified patches, in order: [`../../userspace-c/`](../../userspace-c/README.md) (`11316-…-override-redirect-border`, `11330a-…-cmdline-prop`,
`11330c-…-pacat-vchan`, `h03-…-frame-extents-mapnotify-mic`, `w2-5-05-…-clipboard-clear`, each `-main` or
`-r43`), [`../../xen-qemu/11326e-qubes-gui-daemon-double-buffer.patch`](../../xen-qemu/11326e-qubes-gui-daemon-double-buffer.patch), and [`../../saturation/s4-dom0-wm-gui/`](../../saturation/s4-dom0-wm-gui/) (`qubes-gui-daemon-{main,r43}.patch`).
The 5 for today's heads are the same list without `11316` and `w2-5-05`, in the same order:
`11330a`, `11330c`, `h03`, `11326e`, `s4`.
The six files carry identical `+`/`-` lines; they differ only in context lines (next to one hunk the
verified `h03` adds a line; in `handle_map()` the context depends on the base: the verified-stack files on
the tested base see `11316`'s lines, the files for today's heads see upstream's own `border-bypass`
change). Both commits keep the author and
`Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.

## What changed compared with [`verify-opus-p4.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-opus-p4.md) (`final-qubes-gui-daemon-p4-*.patch`)

Reviewed across [`verify-carbon-p4.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p4.md), [`verify-opus-p4.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-opus-p4.md), and [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md). Commit 2/2 is unchanged. Commit 1/2 has four changes in `gui-daemon/xside.c`:

1. **Cross-Signoff-Final fix 1 — check the map state first.** `handle_map()` now calls
   `XGetWindowAttributes()` before the "MapRequest pending / still framed" guard. A window that is already
   mapped keeps its attributes and is not mapped again. Before, re-mapping an already mapped window set
   `map_request_pending` with no MapNotify ever to follow, which broke ICCCM withdrawal of a minimized window
   and later popups (cross-signoff `test_p4_wedged_pending.py`, CASE_A and CASE_B).
2. **Cross-Signoff-Final fix 2 — `XNextRequest()` instead of `NextRequest()`.** qubes-guid also sends
   requests through XCB; the Xlib macro does not count those until Xlib takes the connection back.
3. **Cross-Signoff-Final fix 3 — `BadWindow` from `XQueryTree()`.** Ignored for non-root windows (as
   already done for `XGetWindowAttributes()`), and `handle_map()` returns when `XGetWindowAttributes()` fails.
4. **Found while re-testing fix 1 — accept a MapNotify sent after that query.** Fix 1 puts a server round
   trip in front of the re-map. During that round trip the window manager often maps the window for the
   earlier MapRequest; our `XMapWindow()` is then a no-op, no MapNotify follows it, and the flag stayed set
   for good — in 17 of 20 rapid map/unmap/map sequences (table below). Since the query saw the window
   unmapped, any MapNotify sent after the query reports a fresh map, while a MapNotify from before it still
   does not count. `handle_map()` now uses the serial of that query as the threshold when it re-maps.

Original `verify-opus-p4` files (for provenance, sha256): `final-…-main.patch` `f479ff3d…`, `final-…-r43.patch` `c1460877…`,
`final-…-main-upstream.patch` `1b5591ac…`, `final-…-r43-upstream.patch` `9bf08c7d…`.

## Results

All container runs: the real `qubes-guid` (ASan/UBSan unless noted) on Xvfb 21.1.21 in a Fedora 41 container with a
real window manager (stock and Qubes-patched `xfwm4`, Qubes-patched `i3`, and `awesome`), driven by a simulated GUI agent over a socket vchan. One container at a time, 2 CPUs, 1.5 GiB.
"Bad state" = the qube's window is framed, mapped **and** override-redirect. "Stuck flag" = counted by an
exact detector in test-only builds (`instr2_p4.py`): at the next `MSG_UNMAP` /
`MSG_DESTROY` the window is mapped, the flag is set, and no queued MapNotify can clear it.

**1. The Cross-Signoff wedge test** (`test_p4_wedged_pending.py` in [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md), Qubes-patched xfwm4 unless noted):

| Build | CASE_A: minimized window leaves its frame on `MSG_UNMAP` | CASE_B: popup after a clean unmap |
|---|---|---|
| verify-opus-p4 final (before this stage) | **no** (still framed) | **refused** (framed, override-redirect 0) |
| final, verified stack `main` / `release4.3`, production and ASan builds | yes | yes (unframed, override-redirect 1) |
| final, plain upstream `main` / `release4.3`, production builds | yes | yes |
| final + exact detector, stock xfwm4 / Qubes xfwm4 / awesome | yes, 0 stuck flags | yes |
| final + exact detector, Qubes i3 | yes, 0 stuck flags | refused: i3 tiles the window to the whole workspace and the existing 90% rule refuses override-redirect (same on every build, with or without P4) |

**2. Rapid map / unmap / map, then minimize + unmap and a popup** (`su_t3_followup.py`,
20 trials each; a failure means a minimized window stayed framed after `MSG_UNMAP` and the next popup was refused):

| Build | Qubes xfwm4 | stock xfwm4 | awesome |
|---|---|---|---|
| verify-opus-p4 final | 0/20 | 0/20 | – |
| cross-signoff fixes 1–3 only | **17/20** | **17/20** | – |
| **final** (fixes 1–4) | **0/20** (`main`, `release4.3`) | **0/20** (`main`, `release4.3`, plain upstream `main` and `release4.3`) | **0/20** |
| fixes 1–3 only, with a lab-assisted 30 ms pause before the re-map (`instr3_p4.py`) | 10/20; 7 stuck flags in 30 T3 trials | – | – |
| **final**, same lab-assisted pause | **0/20; 0 stuck flags** | – | – |

**3. Attack tests: bad states, final series** (`G-B-*`, `G-C-*`, `G-D-*`, `G-E-*`; `–` = not run):

| Test (lab help) | stock xfwm4 `main` / `r43` | Qubes xfwm4 `main` / `r43` | Qubes i3 `main` | awesome `main` | plain upstream `main` / `r43` (production build) |
|---|---|---|---|---|---|
| T1 WM paused across `MAP(0) → UNMAP → MAP(1)` (SIGSTOP) | 0/5, 0/5 | – | – | – | – |
| T2 forced order between check and change (`LD_PRELOAD` shim) | 0/10, 0/10 | 0/10, 0/10 | 0/10 | 0/10 | – |
| T3 `MAP(0) → UNMAP → MAP(1)` back to back (none) | 0/30, 0/30 | 0/30, 0/30 | 0/30 | 0/30 | 0/30, 0/30 |
| T4 framed window, WM paused across `UNMAP → MAP(1)` | 0/10, 0/10 | 0/10, 0/10 | – | – | – |
| T5 as T4 without pause (none) | 0/30, 0/30 | – | – | – | – |
| S03 the P4 lane's original P4-01 reproducer (none) | 0/30, 0/30 | 0/30, 0/30 | 0/30 | – | 0/30, 0/30 |
| S08 stale MapNotify (SIGSTOP) | 0/5, 0/5 | 0/5 (`main`) | – | – | – |
| S09 minimized window, no pause / 20 ms WM pause | 0/5 and 0/5 on both | 0/5 and 0/5 on both | 0/5 | 0/5 | 0/5, 0/5 |

**4. Functional checks, final series:**

| Check | stock xfwm4 | Qubes xfwm4 | Qubes i3 | awesome | plain upstream (prod) |
|---|---|---|---|---|---|
| S05, 6 checks | 6/6 `main`, `r43` | 6/6 `main`, `r43` | 5/6 (as on every build) | – | 6/6, 6/6 |
| S07 popup after a completed unmap, 6 checks | 6/6 `main`, `r43`, and 4 more runs 6/6 | 6/6 `main`, `r43` | 0/6 (as on every build) | 6/6 | 6/6, 6/6 |
| S09 minimized window withdrawn after `MSG_UNMAP` | 5/5 (both pause modes, both branches) | 5/5 | 5/5 | 5/5 | 5/5, 5/5 |
| S01 popup border pixels | 1264/1264 `main`, `r43` | – | – | – | – |
| S06 `_NET_WORKAREA`: desktop 1, desktop 2 with one entry, three entries | alive ×3 `main`, `r43` | – | – | – | – |
| S10 reparent guard (lab-only) | PASS `main`, `r43` | – | – | – | – |

Every ASan/UBSan run of the final series: 0 sanitizer reports. The exact detector reported 0 stuck flags in
every run of the final series (`G-F-*`: follow-up, T3, S03, S05, S07, S09 with Qubes xfwm4 and i3, both
branches). For comparison, the same detector found stuck flags on the verify-opus-p4 final (S05/S07: 1–2
per run) and on the fixes-1–3-only build (T3: 7, S07: 5–6). On the
fixes-1–3-only build, the one S07 failure of the earlier matrix (20 fast cycles, then a popup refused)
is that stuck flag; the final series passed all nine S07 runs on xfwm4.

**Builds.** All variants as production builds (upstream `-Wall -Wextra -Werror … -Werror=missing-prototypes`
plus Fedora 41 `%{optflags}`) and as ASan/UBSan builds: 0 warnings.
**Strict `git am`:** all six files from fresh GitHub clones, tree identical to the tested tree:
the verified-stack files on the tested base, the `-upstream` files on the
new heads, the `-v4320-stack` files on the new heads plus the five verified patches.

Results 1–4 above were measured on the tested base (`9d1dc9648e` / `1fec627cf1`). The next section has the
re-test of the rebased `-upstream` files on the new heads.

## Upstream moved on 5 December 2026

What changed upstream on 5 December 2026 (every other repository of this stage was unchanged at 19:03, 19:40 and 20:28 UTC):

| Branch | Tested base | GitHub at 19:03, 19:40 and 20:28 UTC | Upstream commits in between |
|---|---|---|---|
| `main` | `9d1dc9648e` | `4d8c2519ec` | 13: `border-bypass` (3 commits marked QubesOS/qubes-issues#11316, one of them "force redraw frame only after mapping the window"), 9 clipboard fixes, the merge |
| `release4.3` | `1fec627cf1` | `0542143e1b` | 15: the same 12 fixes, an icon-receiver change and the version commits for 4.3.19 and 4.3.20 |

Effect on this folder:

- **Verified prerequisites.** On the new heads `userspace-c/11316-…-override-redirect-border` (which also says
  "Fixes `QubesOS/qubes-issues#11316`") and `userspace-c/w2-5-05-…-clipboard-clear` no longer apply, on both
  branches; the other five still apply on their own. The two verified-stack files therefore remain for Qubes OS
  4.3.2 systems on `<= v4.3.18` (R4.3 `current`; see [`../../userspace-c/README.md`](../../userspace-c/README.md)).
  For `>= v4.3.20` (`current-testing` / `security-testing`) with the other five patches, the close-out added
  the `-v4320-stack` files ([Full stack on today's heads](#full-stack-on-todays-heads)).
- **`-upstream` files rebased.** Commit 1 had one context conflict in `handle_map()`: upstream moved the
  `do_shm_update()` call of override-redirect windows after `XMapWindow()`. It was resolved by keeping
  upstream's lines and calling `map_vm_window()` instead of `XMapWindow()`, as on the old base. All **six**
  files in this folder carry identical `+`/`-` lines (only context and line numbers differ; verified
  programmatically in [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md) Round 3).

**Re-test on the new heads.** "Before" = the plain new head,
"after" = the new head + this folder's `-upstream` file. Production builds (upstream `-Wall -Wextra -Werror`
plus Fedora 41 `%{optflags}`, so no sanitizer runs), same container and fake agent as above. "Bad state" as
above: framed, mapped and override-redirect.

| Test | `main` @ `4d8c2519ec`: before → after | `release4.3` @ `0542143e1b`: before → after |
|---|---|---|
| builds, production and ASan/UBSan | 0 warnings → 0 warnings | 0 warnings → 0 warnings |
| S03, the P4 lane's P4-01 reproducer (`MAP(0) → UNMAP → CONFIGURE ×2 → MAP(1)`), stock xfwm4: bad states | 13/30 → **0/30** | 17/30 → **0/30** |
| S09 minimized window, stock xfwm4: bad states; withdrawn after `MSG_UNMAP` | 5/5; 0/5 → **0/5; 5/5** | 5/5; 0/5 → **0/5; 5/5** |
| Cross-signoff wedge test, Qubes xfwm4: CASE_A minimized window leaves its frame on `MSG_UNMAP`; CASE_B popup after a clean unmap | no; yes → **yes; yes** | no; yes → **yes; yes** |
| Follow-up (`su_t3_followup.py`), stock xfwm4: minimized window stays framed after `MSG_UNMAP` and the next popup is refused | 1/20 → **0/20** | 2/20 → **0/20** |
| T3 `MAP(0) → UNMAP → MAP(1)` back to back, stock xfwm4: bad states | 0/30 → 0/30 | 0/30 → 0/30 |
| S06 `_NET_CURRENT_DESKTOP` = 2 with one `_NET_WORKAREA` entry | qubes-guid exits (`BadValue` in `X_GetProperty`, exit code 1) → **stays alive** | exits → **stays alive** |
| S06 desktop 1 with one entry (offset equal to the length, no error); desktop 2 with three entries | alive; not run → alive; alive | alive; not run → alive; alive |
| S05 (6 checks); S07 popup after a completed unmap (6 checks) | not run → 6/6; 6/6 | not run → 6/6; 6/6 |

On this setup the back-to-back T3 sequence does not reach the bad state even on plain upstream; S03, which
sends two `CONFIGURE` messages in between, does. So the new upstream code still shows the two P4-01 effects
(an override-redirect window inside a WM frame; a minimized window not withdrawn) and still exits on the
`_NET_WORKAREA` mismatch (P4-02). With the rebased files none of the three occurred in these runs.

## Full stack on today's heads

Added in the close-out of 5 December 2026. For each branch, on a fresh clone of today's head (`main`
`4d8c2519ec`; `release4.3` `0542143e1b`, which is tag `v4.3.20`):

1. The five verified patches that still apply, in their documented order (`11330a`, `11330c`, `h03`,
   `11326e`, `s4`), with `git am --whitespace=error`: all apply, also one after the other.
2. This folder's `-upstream` file (already rebased onto today's heads) with `git am -3`. As expected, one
   conflict, in the `MSG_UNMAP` handler: `h03` added the line
   `XDeleteProperty(g->display, vm_window->local_winid, g->frame_extents);` right after the two lines that
   P4 commit 1 replaces with `handle_unmap(g, vm_window);`. Resolution: keep both, `handle_unmap()` first,
   then `h03`'s line. That is the same text as in the verified-stack files on the tested base. The script
   stops on any other conflict shape; there was none. Commit 2/2 applied without help.
3. Exported as `qubes-gui-daemon-p4-{main,r43}-v4320-stack.patch` (2 commits each).

What was checked:

- The `+`/`-` lines of both commits are identical to the `-upstream` files **and** to the verified-stack
  files of the tested base; authors, author dates and messages are unchanged; both commits carry the
  trailer; `git diff --check` is clean.
- Compared with the `-upstream` file of the same branch, apart from commit ids, blob ids and hunk line
  numbers, exactly one context line differs: `h03`'s `XDeleteProperty(…, g->frame_extents);` is now the first
  context line after the `handle_unmap()` change, so the third context line (`break;`) falls out of the
  hunk. Same 16 hunks in the same functions.
- From a fresh clone: today's head + the five patches + the new file, all with `git am --whitespace=error`,
  give the tested tree.
- **Builds** (Fedora 41 container, gcc 14.3.1): head + five patches
  ("before") and + this file ("after"), both branches, production (upstream `-Wall -Wextra -Werror …
  -Werror=missing-prototypes` plus Fedora `%{optflags}`) and ASan/UBSan: 8/8 OK, **0 warnings**; all 7
  compile commands of each build carry `-Wall -Wextra -Werror`.

**Re-test:** same scenarios, container and fake agent as the re-test above, but on the
**ASan/UBSan builds**: the five patches include `11326e`, which removes the UBSan stop that kept the plain
upstream runs on production builds. "Before" = today's head + the five verified patches, "after" = + this
folder's `-v4320-stack` file.

| Test | `main`: before → after | `release4.3` (4.3.20): before → after |
|---|---|---|
| S03, P4-01 reproducer, stock xfwm4: bad states | 21/30 → **0/30** | 21/30 → **0/30** |
| S09 minimized window, stock xfwm4: bad states; withdrawn after `MSG_UNMAP` | 5/5; 0/5 → **0/5; 5/5** | 5/5; 0/5 → **0/5; 5/5** |
| Cross-signoff wedge test, Qubes xfwm4: CASE_A minimized window leaves its frame on `MSG_UNMAP`; CASE_B popup after a clean unmap | no; yes → **yes; yes** | no; yes → **yes; yes** |
| Follow-up (`su_t3_followup.py`), stock xfwm4: minimized window stays framed after `MSG_UNMAP` and the next popup is refused | 0/20 → 0/20 | 0/20 → 0/20 |
| S06 `_NET_CURRENT_DESKTOP` = 2 with one `_NET_WORKAREA` entry | qubes-guid exits (`BadValue` in `X_GetProperty`, exit code 1) → **stays alive** | exits (same error) → **stays alive** |
| T3 back to back (30); S05 (6 checks); S07 (6 checks); S06 desktop 1, and three entries | not run → 0/30; 6/6; 6/6; alive, alive | not run → 0/30; 6/6; 6/6; alive, alive |
| ASan/UBSan reports, all runs | 0 | 0 |

So on today's heads, with the five verified patches, the two P4-01 effects and the P4-02 exit are still
there, and with the `-v4320-stack` file none of them occurred in these runs. About the follow-up test: it
looks for a window that stays framed when it should not. On the "before" builds the window was not framed
after the T3 sequence in any of the 20 trials, so there was nothing to fail; on the "after" builds it was
framed in 20/20 (P4 does not make a window the WM still manages override-redirect), and it was then
withdrawn and shown as a popup every time.

## Other observations

- **Plain upstream ASan/UBSan builds stop at the first vchan write** with
  `gui-common/double-buffer.c:82: runtime error: null pointer passed as argument 2` — without P4 as well
  (`G-U0` control). That is the bug the verified `11326e` patch fixes; the plain-upstream runs therefore use
  production builds.
- With i3, `S05` (5/6) and `S07` (0/6) fail identically on every build, with and without P4: i3 tiles the
  window to the whole workspace and the existing 90% rule then correctly refuses override-redirect for it
  (as verify-opus-p4 documented).
- `XNextRequest()` vs `NextRequest()` on libX11 1.8.11 after five requests sent through XCB: the macro
  predicted serial 10 for an `XMapWindow()` whose MapNotify carried 15; `XNextRequest()` matched.

## Limits

- **Live `dom0` vs container scope:** [Live Trace 39](../../../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) verified the final `release4.3` binary (`qubes-guid.post-p4` `51a1bcb9...`) on live Qubes OS 4.3.2 `dom0` `:0` Xfwm4 (`P4-01`: `7/10 -> 0/10`) and isolated `:99` `Xvnc` (`P4-02`: `EXITED -> ALIVE`); all multi-WM (`i3`, `awesome`), rapid-wedge, and `v4.3.20` (`0542143` / `4d8c251`) matrices above ran on Xvfb 21.1.21 in Fedora 41 containers rather than live `dom0`.
- **Incomplete `claude-fable-5-2` review:** `Cross-Signoff` Round 2 and Round 3 (`gemini-4-carbon#high`, [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)) independently verified Fix 4 (`attr_serial = XNextRequest(g->display)`) and all 6 patch files including `-v4320-stack` (`29/29 PASS`), **but `claude-fable-5-2` hostile review of P4 was stopped by a provider output filter and remains incomplete** (never counted as complete).
- Rates come from 5–30 attempts per test in one lab setup; read them as "reproducible", not as exact probabilities.
- On the `v4.3.20` heads the `-upstream` files were re-tested with production builds and the `-v4320-stack` files with ASan/UBSan builds (including `#11316` `1264/1264` border-pixel and `TOCTOU_WEDGE` checks in Round 3); the full multi-WM matrix (`Qubes i3`, `awesome`, `LD_PRELOAD` `T2`, exact stuck-flag detector) ran on the `v4.3.18` base.
