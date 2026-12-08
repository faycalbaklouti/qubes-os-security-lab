> **Published copy.** Copied on 8 December 2026. This is the `claude-fable-5-2` placement review of `P4-01` after live Trace 42 (verdict: promote to folder `01`, MEDIUM; `P4-02` stays in folder `02`). Source: the lab run directory `verify-fable-p4-placement/review.md` (SHA-256 `c32f4b76414bfd3ac814ea4a4eb672b6a166eeb496db67ee07204b4eca8cabbc`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Independent placement and accuracy review of live Trace 42 (`P4-01`, `qubes-gui-daemon`)

**Reviewer:** `anthropic/claude-fable-5-2` (subagent, read-only). **Date:** 8 December 2026 (UTC).
**Everything this review wrote is under**
`/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p4-placement/` (`review.md`, `logs/`).
`tracker-stage/`, `/srv/qubes-lab/tracker/`, `/srv/qubes-lab/repos/` and dom0 were not modified, and dom0 was
not contacted. This review ran **no new live test**: it re-read the recording, re-counted the 20 screenshots
with its own code, looked at the screenshots, and checked the binaries against the official signed packages.

Independence note: a `gemini-4-carbon` review of the same question appeared at
`../verify-carbon-p4-placement/review.md` while this one was being written. **I did not read it**, so that the
two verdicts stay independent. The parent session must compare them.

## 1. Verdict

| Question | Answer |
|---|---|
| Did Trace 42 really measure the two **stock** `qubes-guid` builds? | **Yes.** I downloaded both official packages and compared the hashes myself (section 2.1). |
| Do the numbers in the trace hold up when recounted from the screenshots? | **Yes, all of them** (section 2.3). Four sentences in `SUMMARY.md` are wrong or loose and need fixing (section 5.3). |
| Does Xfwm4's own coloured left/right/bottom frame stay visible around the clipped window? | **No.** In the 600x450 state all three are 100% covered by pixels the qube controls (section 3). |
| Does any label colour stay visible? | **Yes: a 9-pixel-high red band across the full top** — 7 rows of Xfwm4's title bar with no text in them, plus the 2-pixel `qubes-guid` border. |
| **Folder placement of `P4-01`** | **`PROMOTE TO 01 (MEDIUM)`**, as `08-MEDIUM`, under the conditions in section 4.4. |
| Placement of `P4-02` (`_NET_WORKAREA`) | Unchanged: stays in `02`, "no security impact demonstrated". Advisory 47 has to be split. |
| Contact the Qubes security team? | Only after the conditions in section 4.4 are met, and only with the wording of section 5. |

**In one sentence:** on the default Xfce desktop a compromised qube can show a window whose `[qube-name]`
title text is completely hidden and which has no dom0-drawn coloured edge on its left, right and bottom
sides; only a thin red band at the top still shows the qube's colour. That is the kind of effect QSB-073 was
issued for ("hiding some sides is possible", on XFCE). It was measured live on both stock packages with a
5/5 against 0/5 before/after result. It is less than QSB-072 or QSB-128 (a window with no coloured frame at
all), so `MEDIUM`, not `HIGH`.

## 2. Method and evidence check

### 2.1 The five binaries (checked by this review, not taken from the trace)

| Run | Binary and hash in the trace | What this review checked | Result |
|---|---|---|---|
| 1 and 5 | `/usr/bin/qubes-guid`, `9eb7fd93…ce60e` | Downloaded `qubes-gui-daemon-4.3.18-1.fc41.x86_64.rpm` from `yum.qubes-os.org/r4.3/current/dom0/fc41/rpm/` and extracted `/usr/bin/qubes-guid` | **Same hash.** RPM signature OK with the Qubes OS Release 4.3 Signing Key (`F3FA3F99D6281F7B3A3E5E871C3D9B627F3FADA4`) |
| 3 | `qubes-guid.rpm-v4320`, `dbc92861…2d04` | Downloaded `qubes-gui-daemon-4.3.20-1.fc41.x86_64.rpm` from `…/r4.3/security-testing/…` (the file in `current-testing` is byte-identical; `current` answers 404) | **Same hash.** Signature OK, same key. RPM sha256 `4450b097…a936`, the same file the lane used |
| 2 | `qubes-guid.plain-v4318-post-p4`, `770320de…dd62` | Build record `../p4-fable-fix/bin/BUILDINFO.txt`; `strings` and `objdump` | Lab build of `v4.3.18` (`1fec627cf1`) + P4 only. Lab-prerequisite strings absent (`xfce4-screensaver` 0, `kscreenlocker_greet` 0); 3 `XDeleteProperty` call sites like stock (the lab stack has 5); P4 additions present (`XWithdrawWindow` 1, `XQueryTree` 2, stock has 0 and 1) |
| 4 | `qubes-guid.plain-v4320-post-p4`, `ed519714…53b0` | same | Lab build of `v4.3.20` (`0542143e1b`) + P4 only; same markers |
| — | (for contrast) `qubes-guid.stack-r43-post-p4` | same | Has the lab-prerequisite strings and 5 `XDeleteProperty` call sites. This is the kind of binary Trace 39 used; Trace 42 did **not** use it |

So the objection the earlier review raised against Trace 39 (its "before" binary contained the lab's `h03`
prerequisite) does **not** apply to Trace 42. The two "before" binaries are the official signed ones. The
`strings`/`objdump` lines are binary identification only; they are not a test result.

In every run the trace prints the PID, `/proc/<pid>/exe` and the hash of the `qubes-guid` that was actually
serving the test qube. I checked all five `active_guid_pid` lines against the table above; each matches. The
harness kills that process itself at the end of each run, which is what stops the next run from silently
talking to a different binary (`t42_dom0_measure.py` lines 419–425).

**What 4.3.20 fixes.** `v4.3.20` contains the QSB-128 fix (`5210198 xside: do not skip drawing border if
window image is small`, plus two follow-ups). QSB-128 is a different bug: a white border instead of the
coloured one on an override-redirect window. Run 3 shows that the QSB-128 fix does not close P4-01.

**Upstream freshness, checked at about 03:05 UTC on 8 December 2026:** in `QubesOS/qubes-gui-daemon`,
`release4.3` is `0542143e1b`, which is the tag `v4.3.20` and the base of the patched build of run 4. There is
no newer 4.3 tag. `main` is `4d8c2519ec` (the 4.4 line); Trace 42 did not test `main`, so the live claim
covers 4.3.18 and 4.3.20 only.

### 2.2 Was it a live test on the default desktop?

Yes, with the limits listed below.

- The recording header shows Qubes release 4.3.2 (R4.3), `xen-hypervisor-4.19.6-6.fc41`,
  `xfwm4-4.18.0-4.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`, `qubes-gui-daemon-4.3.18-1.fc41` with
  `rpm -V` clean before and after.
- `_NET_WORKAREA=[0, 31, 1280, 769]` in all five runs. The screenshots show the default Xfce top panel
  (31 pixels high, with the Qubes menu, the window buttons and the tray), the Qubes wallpaper, and a
  compositor shadow around the window. The earlier lab review ran with the compositor off; here it was on.
- The title bar is 24 pixels high and the frame is 4 pixels wide on the left, right and bottom
  (`extents=[4, 4, 24, 4]`), drawn by the Qubes-patched Xfwm4 in the qube's red.
- The `.txt` and the `.cast` match their published hashes. The `.cast` is one recording of 893.2 seconds with
  163 output events, and all 153 non-empty lines of the `.txt` appear in it verbatim. The 20 PNG files match
  `shots.sha256`.

**Limits that the published text has to state:**

1. **Lab-assisted, on both sides.** In the qube, root stopped the real `qubes-gui-agent` and a purpose-built
   helper spoke the GUI protocol instead. In dom0, the harness killed the qube's running `qubes-guid` and
   started the binary under test by hand (runs 1 to 4), as the user `user`, with label colour `0xcc0000` and
   the qube's normal generated config file. A compromised qube has root and can do the qube-side part by
   itself; the dom0-side part is test plumbing that an attacker does not need, because on a real system the
   stock `qubes-guid` is already running. But the trace did not show it that way, so it cannot be called
   unassisted.
2. **dom0 was not on `latest + security-testing`.** The installed package was 4.3.18. The 4.3.20 binary was
   copied out of the official RPM and started from `/var/tmp/t42`; the package was not installed.
3. **Screenshots exist for trial 0 of each run only.** Trials 1 to 4 are text lines. They show the same
   numbers, produced by the same counting code that I checked against the trial-0 screenshots.
4. **One screen size, one window size, one theme, one label colour** (1280x800; 600x450 and 400x300; default
   theme; red). No other panel layout was tested live.
5. **Nothing was tested with a person.** The trace measures pixels and X window state.

### 2.3 Recount of the trace's numbers from the screenshots

Done with my own scripts (`logs/px01_probe.py`, `px03_census.py`, `px05_title_text.py`), which share no code
with the harness. Runs 1 (stock 4.3.18) and 3 (stock 4.3.20) gave identical counts.

| Number in the trace (state C, 600x450) | My recount | Agrees |
|---|---|---|
| Title band 70.8% covered (6,120 green + 816 border of 9,792) | rows 7 to 23 of the band: 6,120 green + 816 `0xcc0000` = 6,936 of 9,792 = 70.8% | yes |
| 7 upper rows not covered | rows 0 to 6: all 2,856 pixels identical to the normal screenshot | yes |
| Border top 816/816 | the two rows directly under those 7 rows are `0xcc0000` across the full 408-pixel width | yes |
| Border bottom 0/816, left 4/642, right 4/642 | no `0xcc0000` on those three edges, except the two ends of the top strip | yes |
| State B: 68.8%, border 792/792, 792/792, 8/600, 600/600 | 5,910 green + 822 border in the band; left frame strip covered, right and bottom frame strips intact | yes |
| State D: border complete, title band 0.0% covered | full title bar with its text and all four border sides are visible | yes |
| Patched runs and run 5: ordinary framed windows | title bar with `[t42-gui-vm]` text visible, client below it | yes |

The source explains the position (a reading of the source, not a further test). `force_on_screen()` first
moves a request for (0,0) to the top-left of the work area, (0, 31); `moveresize_vm_window()` then subtracts
the left and top frame extents. With a 4-pixel left extent and a 24-pixel title bar that gives
(0 − 4, 31 − 24) = (−4, +7) inside the frame, which is what all 14 "bad" lines show. Both functions are
identical in `v4.3.18` and `v4.3.20` (`diff` of the two tags). The earlier review predicted exactly these
values from the source before the live run.

### 2.4 Run 5 (the `qvm-features` workaround) and its stall

The trace and `SUMMARY.md` disclose this correctly; I checked it against `diag/ctrlz.log`,
`diag/resume-output.log` and the `.cast`.

- `qvm-start-daemon` started the stock `/usr/bin/qubes-guid` (PID 2555071) and then waited on
  `qrexec-client … qubes.SetMonitorLayout` (PID 2555076). That call could not finish because the qube's real
  GUI agent had been stopped for the test. The transport gave up after 600 seconds.
- The operator suspended the recorder over `hvc1`, killed only PID 2555076, and resumed. `qvm-start-daemon`
  printed `Failed to send monitor layout: b''` and went on. The `.cast` shows the 651.5-second gap between
  `Sending monitor layout` and that line, in one continuous recording.
- The process that was then measured is PID 2555071, exe `/usr/bin/qubes-guid`, hash `9eb7fd93…`, with the
  generated config `override_redirect = "disabled";`. Result 0/5.

What this supports: with `gui-override-redirect` set to `disabled`, the stock 4.3.18 daemon did not reach the
bad state in 5 of 5 trials. What it does not support: "a clean `qvm-start-daemon` start", or anything about
4.3.20 (the workaround was run on 4.3.18 only). The stall is a fault of the test setup, not of the
workaround. Run 5 also shows that the workaround does not change the first step: after minimize and unmap
the window is still inside its frame (`STILL_IN_WM_FRAME`), as on stock.

## 3. What the screenshots show (the question this review was asked to settle)

I opened all 20 PNG files and counted the six stock ones pixel by pixel against the "normal" screenshot of
the same run (`logs/px03_census.log`, `logs/px05_title_text.log`, zoomed crops in `logs/zoom/`). The window
frame in the normal state is the rectangle 408x328 at +436+251. Runs 1 and 3 are identical in every count.

### 3.1 State C (600x450 request, counted in all 5 trials of both stock runs)

| Part of the dom0-drawn decoration | Normal window | State C on stock 4.3.18 and 4.3.20 |
|---|---|---|
| Title text `[t42-gui-vm] t42-run…` (rows 7 to 18 of the title bar; 619 and 621 glyph pixels) | visible | **gone: 0 glyph pixels left** |
| Title bar rows 0 to 6 (2,856 pixels, red gradient, no text in them) | visible | **still visible, unchanged (2,856 of 2,856)** |
| Title bar rows 7 to 23 (6,936 pixels) | red, with the text and four buttons | 816 pixels of the `qubes-guid` border (`0xcc0000`), then 6,120 qube pixels |
| Xfwm4's left frame strip (4 pixels wide, 1,200 pixels) | red | **1,200 of 1,200 are qube pixels** |
| Xfwm4's right frame strip (1,200 pixels) | red | **1,200 of 1,200 are qube pixels** |
| Xfwm4's bottom frame strip (1,632 pixels) | red | **1,632 of 1,632 are qube pixels** |
| `qubes-guid`'s own 2-pixel border on the override-redirect window | not applicable | top 816/816; **bottom 0/816, left 4/642, right 4/642** |

**So the "other hand" of the question is refuted for the left, right and bottom sides.** Xfwm4's own
coloured frame does *not* remain around the clipped rectangle. The qube's window lies on top of the frame's
own border strips and is cut off only at the frame's outer edge. (The source fits this: the window is a child
of the frame, and `handle_map()` calls `XRaiseWindow()` on an override-redirect window after mapping it, in
both versions. The screenshots are the evidence; the source is only the explanation.) On those three sides the pixels the qube controls
reach the very edge of the window, in the middle of the screen, and the next pixel outside is the
compositor's shadow.

**What does remain in the qube's true colour is one band at the top: 9 rows high and 408 pixels wide.** It
is 7 rows of Xfwm4's red title bar (the dark-red outline and the upper gradient, with the rounded corners and
the top two rows of the button outlines, and no text), and directly under it the 2-row `0xcc0000` strip of
`qubes-guid`. Compare a normal window: a 24-row red title bar with the qube's name in it, and red strips 4
pixels wide on the other three sides.

Two more things in the same screenshots still point to the qube, and the published text should say so:

- The window button in the Xfce panel still shows the qube's red icon and the window title (the panel never
  shows the `[qube-name]` prefix, with or without this bug).
- The window stays inside the work area and does not cover the panel. X still reports it as a framed,
  managed window (`wm_state=1`).

### 3.2 State B (400x300 request, trial 0 only)

The title text is gone here too (0 glyph pixels; 68.8% of the band covered). But the border is mostly there:
`qubes-guid`'s border is complete on the top, bottom and right (792/792, 792/792, 600/600) and clipped on the
left (8/600), and Xfwm4's right and bottom frame strips are untouched (1,200/1,200 and 1,632/1,632); its left
strip is covered except for the lowest 17 rows (68 of 1,200 pixels remain). So when the window is not larger
than its frame, only one side and the name are lost. The three-side loss needs the
second step: a request for a size larger than the frame.

### 3.3 State D (fullscreen request, trial 0 only)

X reports the bad state (override-redirect inside a frame, 93.1% of the screen, which is above the 90% limit
for such windows), but **nothing is hidden**: the full title bar with its text (619 and 621 glyph pixels) and
all four border sides (2,560/2,560, 2,560/2,560, 1,490/1,490, 1,490/1,490 in my recount) are on screen. This state shows no loss of any indicator. It must not be used as evidence of impact.

### 3.4 Patched builds and the workaround

In all nine screenshots of runs 2, 4 and 5 after the sequence (states B, C and D), the window is an ordinary
framed window with its full title bar and `[t42-gui-vm]` text (612, 616 and 889 glyph pixels counted; 0 qube
pixels in the title bar; `logs/px06_other_states.log`). In states B and C the frame sits at x = −4, so its
left 4-pixel strip is off the left edge of the screen. That is ordinary behaviour of a managed window placed
at the screen edge; the title bar, the name and the other sides are there. It is not a leftover of the bug,
but a reader of the screenshots will notice it, so one sentence should explain it.

## 4. Folder placement

### 4.1 What the precedents say

Texts read from `QubesOS/qubes-secpack` `main` on 8 December 2026 (copies and hashes in `logs/qsb/`).

| Bulletin | What a malicious qube could do | What stayed correct | Compared with P4-01 on the default desktop |
|---|---|---|---|
| QSB-072 (2021) | "create a window that has no such colored frame"; also cover panels | nothing on that window | **More** than P4-01: here a top band stays |
| QSB-073 (2021) | "hide its unspoofable colored frame off-screen. Hiding all four sides is prevented … but hiding some sides is possible. The issue is known to affect XFCE and KDE." | the other sides | **Same kind.** P4-01 hides three sides and the name, on XFCE |
| QSB-104, second bug (2024) | wrong colour of the icon in the Xfce taskbar only | "window borders, title bars, or icons in title bars" | **Less** than P4-01 |
| QSB-105 (2024) | windows of a compromised HVM stubdomain without title prefix and border colour, under KDE only, which is not installed by default | icons | A larger loss on the affected window (it looks like a dom0 window), but **much harder to reach**: it needs a second vulnerability and a desktop that is not installed by default |
| QSB-128 (5 December 2026, fixed in `qubes-gui-daemon` 4.3.20) | "show a window with no normal decorations and with a white border instead of a frame in its own color" | nothing on that window | **More** than P4-01. It also shows that the team issues bulletins for this class today |

Two things follow. First, a bulletin has been issued each time a qube could remove or falsify **part** of
the enforced decoration; no bulletin needed a proof that a user was deceived, and QSB-073 was issued for
"some sides" on the same desktop. Second, P4-01 is not a variant of QSB-128 that 4.3.20 already fixes: run 3
used the signed 4.3.20 binary and still gave 5/5. (QSB-128 credits `faycalbaklouti`, the owner of this
repository, as the reporter. That says nothing about how the team would rate P4-01; only they can decide
that.)

### 4.2 The case for keeping it in `02`, weighed

| Argument for `KEEP IN 02` | Does it hold? |
|---|---|
| Xfwm4's coloured frame still surrounds the window, so the colour is never lost | **No.** Refuted by the pixel counts in 3.1: the left, right and bottom frame strips are 100% covered |
| A band in the true colour remains at the top, so the user can still tell the colour | **True**, and it is the reason for `MEDIUM` rather than `HIGH`. But it is 9 rows instead of 24, it has no name in it, and QSB-073 was issued although the remaining sides stayed visible there too |
| The window still belongs visibly to the same qube; no other qube was impersonated | True as far as tested. No bulletin in the table required impersonation to be shown |
| The trace was lab-assisted | True and must be stated. The qube-side help needs only root in the qube, which a compromised qube has. The dom0-side help (starting the daemon by hand) is not something an attacker needs, but it means the run is not an unassisted exploit |
| The fullscreen state exceeds the 90% limit | Irrelevant to impact: nothing is hidden in that state (3.3) |
| A per-qube workaround exists | True; it lowers severity, not placement. QSB-072 and QSB-073 concern the same feature |

### 4.3 Decision

**`PROMOTE TO 01 (MEDIUM)`.** File name `08-MEDIUM-…` in `advisories/01-in-qubes-threat-model-qsb/`.

Reasons:

1. **The earlier criteria are met.** Section 8.5 of the previous Fable review named two gaps. Gap 1 asked for
   a live trace on dom0 `:0`, default Xfce with its panel, stock package binary with `rpm -q` and hash,
   border pixels counted on four sides and the covered share of the title bar; it expected "three sides at or
   near 0, most of the title bar covered" before and an ordinary framed window after. Trace 42 delivers each
   item, and the result is the predicted one (0/816, 4/642, 4/642; 70.8%; client at (−4, +7)). That section
   also said what would keep the item in `02`: a full border and an untouched title bar on the stock binary.
   The opposite was measured.
2. **The effect is of bulletin class by the Qubes project's own precedents** (4.1), in the default desktop,
   in the default configuration, with no user action, reliably (5 of 5 on each stock build).
3. **The repository's claim bar is met for exactly this claim:** a live trace with a binary before/after
   observable (5/5 against 0/5 on two versions), on official signed binaries that I verified independently.
4. **`MEDIUM`, not `HIGH`:** a band in the true colour remains at the top; the panel's window button keeps
   the qube's coloured icon; the window stays inside the work area and stays managed; a workaround exists;
   and no deception of a user was tested.

### 4.4 Conditions (all required before the move is published)

1. **Both reviewers must agree.** Folder `01` requires a passed hostile review by `claude-fable-5-2` **and**
   `gemini-4-carbon`. This file is the Fable half. If the Carbon review of Trace 42 says `KEEP IN 02`, the
   item stays in `02` until the disagreement is resolved, and the texts must say that the reviews differ.
2. **Split advisory 47.** Only P4-01 moves. P4-02 (`_NET_WORKAREA`) stays in `02` with "no security impact
   demonstrated": no qube can create that property mismatch.
3. **Use the wording of section 5** and remove every phrase in its "must not appear" list, in the advisory,
   the root `README.md` row, `WORKAROUNDS.md` and the patch README.
4. **Publish the screenshots** the claim rests on, with `shots.sha256`: at least the normal, B and C
   screenshots of runs 1 and 3 and the C screenshots of runs 2, 4 and 5. The numbers alone do not let a
   reader see that the three frame sides are covered.
5. **Keep the evidence tiers apart:** Trace 42 is live and lab-assisted. The Xvfb results of the previous
   review (for example "all four sides hidden without a top panel") stay labelled lab-only and must not be
   merged into the live claim.
6. **Fix `SUMMARY.md`** as listed in 5.3 before it is copied anywhere.

**Recommended, not blocking the folder move, but do it before writing to the Qubes security team:** install
`qubes-gui-daemon` 4.3.20 from `security-testing` in the lab dom0 and repeat runs 3 and 4 with the daemon
started the normal way by `qvm-start-daemon` (only the qube side replaced, and the monitor-layout call given
a timeout). That removes limits 1 (dom0 side) and 2 of section 2.2, and it gives the team steps they can
repeat on an updated system.

## 5. Exact claim-bar wording

### 5.1 Sentences that must appear

Use them as written; change only link targets. The numbers in them are the ones recounted in section 2.3.

**Title of the advisory:**

> A compromised qube can hide the name in its window's title bar and three sides of the window's coloured frame (default Xfce, `qubes-gui-daemon` 4.3.18 and 4.3.20)

**What breaks, in one sentence (advisory opening and `README.md` row):**

> A compromised qube can make one of its own windows cover the `[qube-name]` text of its title bar and the coloured frame on its left, right and bottom sides; only a thin band in the qube's colour stays visible at the top of the window.

**How it was proven:**

> Live on the lab's Qubes OS 4.3.2 dom0, display `:0`, default Xfce with its 31-pixel top panel (Trace 42, 8 December 2026). The test was lab-assisted: inside the test qube the real GUI agent was stopped and a small test program sent the GUI messages in its place, and in dom0 the test started `qubes-guid` for that qube by hand.

> With the stock `qubes-guid` from the official `qubes-gui-daemon-4.3.18-1.fc41` package (installed) and with the `qubes-guid` binary taken from the official signed `qubes-gui-daemon-4.3.20-1.fc41` package (run from a temporary directory; the package itself was not installed), the window ended in the faulty state in 5 of 5 trials each.

> In that state, counted on screenshots of the screen: the title text was completely covered (17 of the 24 title-bar rows, 70.8% of the title bar); the 2-pixel border that `qubes-guid` draws was complete on the top side (816 of 816 pixels) and missing on the other three (bottom 0 of 816, left 4 of 642, right 4 of 642); and the window manager's own coloured frame on the left, right and bottom was completely covered by pixels the qube controls.

> What stayed visible in the qube's colour: the upper 7 rows of the title bar, without any text, and directly below them the top strip of the border — together a band 9 pixels high across the full width of the window. The window's button in the panel also kept the qube's coloured icon.

> With the same two versions plus our patch, and with the workaround on stock 4.3.18, the window was an ordinary framed window with its full title bar in 5 of 5 trials each (0 of 5 faulty).

**What was not shown (must appear, as a list or a paragraph):**

> Not shown: a window with no qube colour at all; a window that looks like it belongs to another qube or to dom0; a fake frame drawn by the qube (the test painted plain green); covering the panel; a user actually being misled; any desktop other than Xfce with a top panel; any other screen size, theme or label colour. The Xvfb results for a desktop without a top panel are lab-only and are not part of this claim.

**Version and freshness:**

> The 4.3.20 package contains the fix for QSB-128. That fix does not close this issue: the 4.3.20 binary still gave 5 of 5. The lab dom0 itself had 4.3.18 installed and was not updated to `security-testing` for this test.

**Workaround:**

> `qvm-features <qube> gui-override-redirect disabled`. It applies from the next start of that qube's GUI daemon. Tested live on stock 4.3.18 only, by running `qvm-start-daemon <qube>` on the running qube: 0 of 5 faulty. A restart of the qube was not tested. The setting makes that qube's menus and tooltips ordinary windows. During that test run the monitor-layout call hung because the qube's GUI agent had been stopped for the test; it was killed by hand after 651 seconds and the run then finished. The recording shows the pause.

**Classification row:**

> Inside the Qubes GUI threat model. Same kind of effect as QSB-073 ("hiding some sides is possible", on XFCE); less than QSB-072 and QSB-128, where a window had no coloured frame at all. MEDIUM. No official Qubes bulletin exists for this issue.

**Reviews row (fill in the Carbon result; do not write it before it exists):**

> Placement reviewed by `claude-fable-5-2` (promote, MEDIUM) and by `gemini-4-carbon` (<result>).

### 5.2 Phrases that must not appear

| Phrase (or anything equivalent) | Why not |
|---|---|
| "the 2-pixel border … stays visible", "stays visible in every case", "the window still shows where it really comes from" because of the border | False on stock code: three sides are missing in state C |
| "Xfwm4's coloured frame stays visible around the window" | False: left, right and bottom are 100% covered |
| "hides the title bar" / "100% covering the title bar" / "the whole title bar" | 7 of 24 rows stay. Say "the `[qube-name]` text" or "70.8% of the title bar" |
| "no coloured frame", "frameless", "undecorated", "removes all decorations", "border bypass" | A 9-pixel band in the true colour stays. That wording describes QSB-072 and QSB-128, not this |
| "impersonate", "spoof another qube", "looks like dom0", "phishing", "steal a passphrase" | Not demonstrated |
| "cover the whole screen", "growing it past the 90% limit" as an impact, "92.2%–99.3% of the screen", "hides the panel" | In the live trace the oversized state hides nothing, and the panel was never covered |
| "100% deterministic", "zero-race", "always" | Say "5 of 5 trials on each stock build". The earlier lab review saw 14 of 15 |
| "any monitor or workspace where `work_y < 24`", "secondary monitors", "bottom/side/auto-hidden panels", "i3", "awesome", "KDE" | Not tested live. The `work_y < 24` rule describes the lab's patched stack, not stock code |
| "unassisted", "real exploit", "exploit", "an unmodified application can" | The trace was lab-assisted on both sides |
| "Qubes OS 4.3.2 with latest + security-testing", "fully updated dom0", "4.3.20 installed" | dom0 had 4.3.18; only the 4.3.20 binary was run |
| "QSB" as a label for this report ("a QSB", "QSB-class vulnerability confirmed by Qubes", "QSB-129") | Only the Qubes security team issues bulletins. Say "meets this repository's bar for folder `01`" |
| "fixed by 4.3.20", "variant of QSB-128", "QSB-128 bypass" | A separate bug; 4.3.20 neither fixes nor causes it |
| "the workaround was verified on 4.3.20", "clean `qvm-start-daemon` run" | Run 5 used 4.3.18 and needed a manual kill |
| "Trace 39 shows the unpatched behaviour" | Trace 39's "before" binary carried the lab's prerequisites; Trace 42 replaces it for this claim |
| "verified fix" without a tier | Say "live before/after in Trace 42 (lab-assisted) on 4.3.18 and 4.3.20 builds; code review by two models" |

Statements in the current advisory 47 that these rules remove: the whole second paragraph (the `work_y < 24`
sentence, "the thin 2-pixel border in the qube's own colour stays visible"), "does not impersonate another
qube" as the reason for the placement, "The 2-pixel border … stays visible in every case", the
"92.2%–99.3%" figures as impact, and "100% deterministic (`5/5`, zero-race)".

### 5.3 Corrections needed in `live-trace-42/SUMMARY.md`

| # | Sentence in `SUMMARY.md` | Problem | Replace with |
|---|---|---|---|
| 1 | "The red border was then partly or fully missing" | It was never fully missing; the top strip was complete in every bad state | "The qube's 2-pixel border was then missing on three sides in the 600x450 state" |
| 2 | "0-normal: … Red border was not detected at the edges" and the note under it | Reads as if a normal window had no red border. The counter looks for `0xcc0000` inside the client rectangle; a normal window's red frame is drawn by Xfwm4 outside it, in other shades | "For a normal window this count is 0 by design: its red frame is drawn by the window manager outside the counted rectangle" |
| 3 | "so most of the qube's border is not drawn" | It is drawn; the frame clips it | "so three sides of the border are cut off by the frame and are not on screen" |
| 4 | (missing) | The summary never says what happens to Xfwm4's own frame strips, which is the fact the placement depends on | Add: "Xfwm4's left, right and bottom frame strips are 100% covered by qube pixels (1,200, 1,200 and 1,632 pixels); the title text is fully covered (0 glyph pixels left)" |
| 5 | "The sampled title colour changed from `0xff5948` (runs 1 to 3) to `0x000000` (runs 4 and 5) … not explained" | I reproduced it (`logs/px06_other_states.log`). The sampler reports the most common colour in a box 41 pixels wide and 20 rows high at the middle of the title bar. Each gradient row contributes 41 equal pixels; the title text contributes 25, 40 and 32 pure-black pixels in runs 1 to 3 and 44 and 50 in runs 4 and 5, so black wins there. The title bar itself has the same colours in all five runs | State that, or drop the field |

Not an error, but worth one line in the summary: the bad-state count (5/5) is taken from state C only; states
B and D were measured in trial 0 only.

## 6. Limits of this review

- **No new live test and no contact with dom0.** Whether dom0 is reachable now, and what is installed there
  now, was not checked. Everything about the live run comes from the recording, the screenshots and the
  lane's logs.
- **The screenshots cover trial 0 of each run.** For trials 1 to 4 I could only check that the text lines
  repeat the same numbers.
- **I did not rebuild the two patched binaries.** Their content was checked by build record and by
  `strings`/`objdump` markers only. The two stock binaries were checked fully, against the signed packages.
- **The signing key and the bulletins were fetched over HTTPS** from `keys.qubes-os.org` and
  `QubesOS/qubes-secpack`; the two key copies are identical. I did not verify the detached signatures on the
  bulletin texts.
- **Placement is a judgement.** The facts in sections 2 and 3 are measurements; section 4 applies the
  repository's rule and the Qubes precedents to them. A reader who requires that no label colour at all
  remains would keep the item in `02`; QSB-073 and QSB-104 show that the Qubes team has not used that
  stricter reading.
- **One reviewer.** I did not read the parallel `gemini-4-carbon` review.

## 7. Files of this review

All below `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p4-placement/logs/`.

| Path | Content |
|---|---|
| `px01_probe.py`, `px02_run_probe.sh`, `px02_run1.log`, `px02_run3.log` | pixel runs across the four frame edges, normal / B / C, stock 4.3.18 and 4.3.20 |
| `px03_census.py`, `px03_census.log` | per-region counts of the frame rectangle against the normal screenshot |
| `px05_title_text.py`, `px05_title_text.log` | title-text rows and remaining glyph pixels |
| `px06_other_states.py`, `px06_other_states.log` | state D, the patched and workaround states, and the "sampled title colour" field |
| `px04_zoom.py`, `zoom/*.png` | 3x crops of the top and bottom edges (12 files) |
| `cast01_check.py`, `cast01_check.log` | `.cast` against `.txt`: events, duration, the 651.5-second gap |
| `rpm/01-extract-and-hash.sh`, `.log`; `rpm/02-verify-sig.sh`, `.log`; `rpm/*.rpm`; `rpm/key-*.asc` | the official 4.3.18 and 4.3.20 packages, extracted `qubes-guid` hashes, signature checks |
| `bin01_strings.sh`, `bin01_strings.log` | marker strings and call-site counts of the five binaries |
| `qsb/qsb-072-2021.txt`, `qsb-073-2021.txt`, `qsb-104-2024.txt`, `qsb-105-2024.txt`, `qsb-128-2026.txt`, `SHA256SUMS.txt`, `qsb128-commits.json` | the bulletin texts used in section 4.1 |
| `xside-v4.3.18.c`, `xside-v4.3.20.c` | the two source files read for section 2.3 (`git show` of the tags; the repository was not changed) |

To repeat the main count:
`python3 logs/px03_census.py run1-stock-v4318-t0-0-normal.png run1-stock-v4318-t0-C-600x450.png`
(expected: `title_rows_0_6 … same_as_normal=2856`, `left_4px … now={'green': 1200}`,
`right_4px … now={'green': 1200}`, `bottom_4px … now={'green': 1632}`), and
`python3 logs/px05_title_text.py run1-stock-v4318-t0-C-600x450.png`
(expected: `title text rows: NONE (0 glyph pixels in all 24 rows)`).
