> **Published copy.** Copied on 8 December 2026. This is the final pre-push audit by `claude-fable-5-2` of the staged repository update; its required edits (`R1`–`R4`) and recommended edits (`S1`–`S7`) are applied in this tree. Source: the lab run directory `verify-fable-prepush/review.md` (SHA-256 `e19734b6f28f6e2fb167cd6fa962376bf50d9218787fb3f72d618eb5c2ddf447`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Inline code that quotes Markdown link syntax is written as an HTML `<code>` element with character references; it reads the same when rendered. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Final pre-push audit of the staged repository update (`stage-p401-draft/tree/`)

| | |
|---|---|
| **Reviewer** | `anthropic/claude-fable-5-2` (subagent, sceptical read-only audit) |
| **Date** | 8 December 2026, 05:58–06:55 UTC |
| **Reviewed** | The staged index of `stage-p401-draft/tree/` (HEAD `2bc39bd`; 146 staged paths = 43 added + 103 modified; `+12,790 / −1,270`; 0 unstaged; SHA-256 of `.git/index` `16ea1857…f59e`) and `stage-p401-draft/SUMMARY.md` (`a108a052…d7d4`) |
| **Written** | Only this file and helper scripts and logs in `verify-fable-prepush/scratch/` |
| **Not changed** | `stage-p401-draft/` (a listing of all 3,145 entries with size, time and mode is identical before and after: `scratch/before-stage-listing.tsv` = `after-stage-listing.tsv`), `/srv/qubes-lab/tracker/` (`2bc39bd`, clean), `tracker-stage` (93 staged), `/srv/qubes-lab/repos/` (two read-only `git log` / `grep` queries). `dom0` was not contacted. Nothing was committed or pushed. |
| **Kind of evidence** | Reading; byte and SHA-256 comparison; my own scans (not the stage's scripts); the repository's gates run on a private copy of the tree; `git ls-remote`, GitHub API and `yum.qubes-os.org` queries; `gpg` and `rpm` signature checks; a pixel recount of the published screenshots with my own PNG decoder; one compile of the published C file with the documented command in a container that was thrown away. **No live test. The package level of the lab `dom0` was not checked.** |
| **Source of the three reproducer files** | As asked, `t42_guest_icccm.c`, `t42_dom0_measure.py` and `run_trace_42.sh` were checked by SHA-256 against `live-trace-42/`. No C source is quoted in this file. |

Line numbers below are those of the files as staged in `tree/`.

---

## 1. Verdict: **NEEDS-CHANGE** (text only: 4 small fixes, 8 one-line edits in 7 Markdown files)

**Everything that is hard to repair is right.** All patch files, all 20 patch manifests, the Trace 41 and Trace 42 files, the 20 screenshots, the three reproducer files and all 11 new or refreshed review copies are byte-correct. All gates pass. Every earlier review item (`N1`–`N3`, `L1`–`L11`, `D1`–`D6`, Fable placement review section 5) is closed in the text. The 12 required sentences are in `08-MEDIUM` byte for byte, and no phrase of the "must not appear" list is used in any `P4-01` claim. The upstream facts in the text are true today (checked again at 06:10–06:30 UTC).

**Four things in the Markdown are wrong and should be fixed before the push.** None changes a claim, a number or a placement.

| # | Where | What is wrong | Why it has to be fixed |
|---|---|---|---|
| **R1** | `08-MEDIUM…md:82` | The sentence about dom0 notifications in the screenshots is false in two ways: they are in **seven** screenshots, not two, and in one of them they **do** lie on top of the test window. | A false sentence about the published evidence in the new folder-`01` advisory. One of the seven is the "patched, state C" screenshot that the advisory itself shows inline. |
| **R2** | `patches/verified/README.md:21` | Two Markdown links have a space between `]` and `(` and are shown as plain text. | Broken links in the master patch index (the link checkers cannot see them). |
| **R3** | `README.md:47`, `advisories/02-…/README.md:27`, `advisories/02-…/41-MEDIUM-OPTIN…md:14`, `patches/README.md:14` | Four patch-file counts were not raised when the two `-r43-v434` files were added (`21` → `22` for `s6`, `131` → `132` for the saturation suite). | The same pages give the new totals elsewhere (`132`, `324`), so they now contradict themselves. `SUMMARY.md` says the counts were updated "consistently everywhere"; they were not. |
| **R4** | `verification/verified-patches/post-saturation/README.md:137` | Trace 39 is still described as run "against baseline `release4.3`". | Its "before" binary was `v4.3.18` plus this project's earlier patches. This is the last place that presents Trace 39 as a picture of unpatched code, which the Fable placement review (section 5.2) rules out. |

**After these edits:** re-run `_tools/rebuild.sh`'s gate block and confirm that only the seven Markdown files changed against the current index (`git diff --stat` must name nothing else). Then this is **PASS**; a new full review is not needed for these lines. Mind that `_tools/rebuild.sh` deletes and re-creates `tree/`: put the edits into the build inputs (the R1 sentence is in `_tools/content/08-MEDIUM.md`; the other lines are written by `_tools/p401_build.py` or come from `tracker-stage`), or apply them after the build and re-run only the gate block. Otherwise a rebuild throws them away.

Section 3 lists further small improvements. They are recommendations, not conditions.

---

## 2. Required fixes, with exact text

Each "old" string occurs exactly once in its file (checked).

### R1 — `advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md`, line 82

**What I measured** (`scratch/px3.log`, `px2.log`; own decoder, no code shared with the harness or the earlier reviews):

| Screenshot | Notification boxes (`Qube Status: pb-platform-2 …`) | Touches the test window? |
|---|---|---|
| `run2-post-v4318-t0-0-normal.png` | 1 (x 942–1263, y 47–112) | no |
| `run2-post-v4318-t0-B-400x300.png` | 3 (x 942–1263, y 47–276) | no (window ends at x 403) |
| `run2-post-v4318-t0-C-600x450.png` — **shown inline in the advisory** | 3 (same place) | no (window ends at x 603) |
| `run2-post-v4318-t0-D-fullscreen.png` | 3 (same place) | **yes**: 2,570 pixels of the title bar (its lower 8 rows, y 47–54, at x 942–1263; 8.4% of the 30,720) and about 49,000 pixels of the green client area |
| `run3-stock-v4320-t0-0-normal.png`, `-B-400x300.png`, `-C-600x450.png` | 1 each (x 1037–1263, y 47–112) | no (window is x 436–843, y 251–578) |
| the other 13 screenshots | none | – |

No published number changes: the run 3 window is far from the box, and the run 2 fullscreen line reports 0 qube pixels and 0 border pixels in the title bar, exactly like run 4, whose screenshot has no notification. The title text of that screenshot is complete (582 dark text pixels). The published `gemini-4-carbon` placement review has the same two mistakes (it names two screenshots and puts the boxes at y 55–276); it is a verbatim copy and stays as it is.

**Old:**

```markdown
**Unrelated detail in two screenshots:** `run2-post-v4318-t0-D-fullscreen.png` and `run3-stock-v4320-t0-C-600x450.png` also show a dom0 notification from other lab work in the top-right corner. It does not overlap the measured window.
```

**New:**

```markdown
**Unrelated detail in seven screenshots:** all four screenshots of run 2 (including the patched state-C picture shown above) and the normal, B and C screenshots of run 3 also show dom0 notifications from other lab work in the top-right corner (`Qube Status: pb-platform-2 …`). In six of them the notifications do not touch the test window. In `run2-post-v4318-t0-D-fullscreen.png` they lie on top of the fullscreen window: on its client area and on the lower 8 rows of the right part of its title bar (x 942–1263, y 47–276). They are drawn by dom0, not by the qube, and no number in this advisory depends on them: that trace line reports 0 qube pixels and 0 border pixels in the title bar, the same as run 4, whose screenshots show no notification.
```

### R2 — `patches/verified/README.md`, line 21 (two places)

| Old | New |
|---|---|
| ``[`frontiers/qubes-manager-r43.patch`] (frontiers/qubes-manager-r43.patch)`` | <code>&#91;&#96;frontiers/qubes-manager-r43.patch&#96;&#93;(frontiers/qubes-manager-r43.patch)</code> |
| ``[`saturation/s4-dom0-wm-gui/qubes-manager-r43.patch`] (saturation/s4-dom0-wm-gui/qubes-manager-r43.patch)`` | <code>&#91;&#96;saturation/s4-dom0-wm-gui/qubes-manager-r43.patch&#96;&#93;(saturation/s4-dom0-wm-gui/qubes-manager-r43.patch)</code> |

### R3 — stale counts (the folder `saturation/s6-ipc-unpacker-usb-auth/` now holds 22 patch files; the saturation suite 132)

| File:line | Old | New |
|---|---|---|
| `README.md:47` | ``(`21` patches) + [self-check §17]`` | ``(`22` patches) + [self-check §17]`` |
| `advisories/02-outside-threat-model-worth-fixing/README.md:27` | ``[`s6-ipc-unpacker-usb-auth/` (`21` patches)]`` | ``[`s6-ipc-unpacker-usb-auth/` (`22` patches)]`` |
| `advisories/02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md:14` | ``(`21` patch files; note`` | ``(`22` patch files; note`` |
| `patches/README.md:14` | `**131 newly verified & adversarially reviewed patch files` | `**132 newly verified & adversarially reviewed patch files` |

### R4 — `verification/verified-patches/post-saturation/README.md`, line 137

| Old | New |
|---|---|
| ``against baseline `release4.3` on live `dom0` `` | ``against the lab's `qubes-guid.pre-p4` binary (`v4.3.18` plus this project's earlier patches including `h03`, not the stock package) on live `dom0` `` |

---

## 3. Recommended small edits (not conditions for PASS)

Each "old" string occurs exactly once in its file.

| # | File:line | Problem | Suggested text |
|---|---|---|---|
| **S1** | `advisories/02-…/47-MEDIUM…md:29` | "Every released `qubes-gui-daemon` up to and including 4.3.20 has this code." Not checked for every release, and not true for old ones: the work-area code came into upstream in December 2020 (`3d7afe1`, `e0f969f`; first in the 4.1 line; my `git log -S` in the lab mirror). | "The `_NET_WORKAREA` exit was shown on plain `v4.3.20` and upstream `main` and on a `v4.3.18`-based lab build. The code was added upstream in December 2020, so 4.0-era releases do not have it; other releases were not tested." |
| **S2** | `08-MEDIUM…md:16`, `:255`, `:257`; `advisories/WORKAROUNDS.md:15` | Three short forms put "tested live" next to "restart the qube". The test restarted only the GUI daemon (`qvm-start-daemon`); the full text two lines away says "A restart of the qube was not tested". | `:16` → "`qvm-features <qube> gui-override-redirect disabled` in dom0; it applies from the next start of the qube's GUI daemon, for example after a restart of the qube (WORKAROUNDS.md §18.2). Tested live on stock 4.3.18 only, with `qvm-start-daemon` on the running qube; a restart of the qube was not tested." · `:255` → "# Per qube (the setting was tested live in Trace 42, run 5, on stock 4.3.18, with qvm-start-daemon):" · `:257` comment → "# makes the new setting take effect (a full restart was not tested)" · `WORKAROUNDS.md:15` → "…`disabled`, then restart the qube (the test restarted only the qube's GUI daemon with `qvm-start-daemon`; a full restart was not tested); its menus and tooltips become ordinary windows." |
| **S3** | `README.md:79`, last sentence | "All of these are apply-only checks: nothing was built or tested on the new heads." The same paragraph reports container builds and tests of the rebased `qubes-core-admin`, `qubes-manager` and QubesDB files on the new heads. An understatement, but it contradicts the lines before it. | "All of these "still apply" results are apply-only checks: apart from the rebased files named above (container builds and tests), nothing was built or tested on the new heads." |
| **S4** | `README.md:27`; `advisories/02-…/18-MEDIUM…md:9` | "whether 4.3.4 is in the R4.3 repositories yet was not checked". I checked at 06:22 UTC: `qubes-db-4.3.4-1.fc41.x86_64.rpm` answers HTTP 200 in R4.3 `current-testing` and 404 in `current` and `security-testing` (dom0, fc41 only; `scratch/rpm-check.log`). | "(on 8 December 2026 the dom0 package `qubes-db-4.3.4-1.fc41` was in R4.3 `current-testing`, not yet in `current`)". Repeat the one `curl -I` before writing it. |
| **S5** | `SECURITY.md:6` (not staged); `patches/README.md:9` and `:10` | "322-file verified patch suite" (now 324); "Traces 26–40" and "Traces 39–40" (Traces 41 and 42 exist; `patches/verified/README.md` already says 39–42). | "324-file"; "Traces 26–42"; "Traces 39–42". If `SECURITY.md` is touched, the staged path count becomes 147. |
| **S6** | `08-MEDIUM…md:5`; `:289`; `p4-gui-x11/README.md:3`; ledger `:31`, `:98` | (a) "On the default Xfce desktop the title bar is the only place on screen where the qube's name is shown" is wider than what the screenshots show. (b) The warning not to use `qubes-gui-daemon-p4-{main,r43}.patch` names files that also exist, as the current fix, in the published folder. (c) "both … moved `P4-01`": reviewers vote, the repository moves. | (a) "In the screenshots of this test the title bar is the only place on screen where the qube's name is shown (the panel button shows the window's own title without the `[qube-name]` prefix)". (b) add "; the files of the same name in the published `p4-gui-x11/` folder are the later, reviewed fix". (c) "voted to move". |
| **S7** | ledger `:144`; `pass2-unified/README.md:3` | "All 90 … pass … `Cross-Signoff` Rounds 1–3" and "All 15 … signed off in … (Rounds 2 & 3)": the counts were raised, but the files added or replaced on 6–8 December were passed in Rounds 4–9, not 1–3. Section 0 of the ledger has the right record. | Add "(files replaced or added on 6–8 December: Rounds 4–9, see section 0 / the update box below)". |

---

## 4. Check 1 — closure of the earlier review items

### 4.1 Fable final-docs review (`verify-fable-final-docs/review.md`)

| Item | Closed? | Where (staged file:line) |
|---|---|---|
| **N1** QSB-127 and QSB-128 | **Yes** | `README.md:3`, `:9`–`:12` (box), `:21`, `:61`; `advisories/01-…/README.md:7`, `:22`; `02-HIGH…md:5`, `:12`; `04-MEDIUM…md:5`, `:12`, `:15`; `advisories/02-…/README.md:8`, `:37`, `:50`, `:54`; `advisories/README.md:24`, `:44`; `WORKAROUNDS.md:224`, `:851`. "126 bulletins" and "No Qubes Security Bulletin has been published" occur nowhere any more. `04-MEDIUM` stays in folder `02` and says why (this repository's own bar; "Placement to be reviewed again"). |
| **N2** upstream state | **Yes** | QubesDB `v4.3.4`: `README.md:27`, `:79`; `advisories/README.md:29`; `userspace-c/README.md:5`, `:11`; `pass2-unified/README.md:6`, `:26`, `:27`; `patches/verified/README.md:11`; `18-MEDIUM…md:9`, `:12`; `17-INFO…md:11`. `qubes-core-admin` `73933dd1f5`: `README.md:79`; `advisories/README.md:30`; `pass2-unified/README.md:7`; `core-python/README.md:5`; `p6-qubesd-net-whonix/README.md:7`, `:23`; ledger `:25`. `qubes-core-admin-linux` `a2ff2c3b28`: `README.md:79`; `pass2-unified/README.md:8`. The two files that no longer applied were rebased, reviewed twice and published (section 5.2). |
| **N3** P4 / Advisory 47 | **Yes** | Solved the first way (Trace 42 lands in the same commit): `08-MEDIUM` (new), Advisory 47 split with six visible withdrawals (`47-MEDIUM…md:37`–`:44`), `p4-gui-x11/README.md:3`, `:5`, `:13`, `:61`, `:253`, `:254`. "Final" labels for the 5 December revision are gone (`51a1bcb9` is called "the 5 December revision" in all 5 places; only **R4** remains). The six interim "Open corrections" notes were rightly not applied. |
| **L1** Trace 41 dates | Yes | `05-MEDIUM…md:30` ("5 December 2026 (23:55 UTC)"); `01-MEDIUM…md:13`; `p6-qubesd-net-whonix/README.md:5`; ledger `:164` |
| **L2** pull request `#86` is this project's fix | Yes | `advisories/README.md:29` |
| **L3** `11322-01` still applies but must not be used | Yes | `userspace-c/README.md:11`; `pass2-unified/README.md:6` |
| **L4** old test counts and hashes | Yes | `core-python/README.md:5`; `verification/verified-patches/core-python/SUMMARY.md:16` |
| **L5** P7 rounds 5–6; Round 6 `10/10` | Yes | `README.md:80`; `pass2-unified/README.md:9`; ledger `:15`, `:17`, `:50`; `patches/verified/README.md:20` |
| **L6** "`18/18` with its one-sentence `0017` correction" | Yes | `README.md:43`, `:80`; `advisories/02-…/README.md:32`; `patches/verified/README.md:20`; ledger `:46` |
| **L7** `F1` and `F2`–`F8` | Yes | `README.md:80`; `45-MEDIUM…md:13` |
| **L8** cold starts in Trace 41 | Yes | `traces/README.md:68`; `49-MEDIUM…md:110`; `p6-qubesd-net-whonix/README.md:8` |
| **L9** "one `firewall.py` hunk left out" | Yes | `README.md:48`; `WORKAROUNDS.md:17`, `:791`; `advisories/02-…/README.md:15`, `:35`; `01-MEDIUM…md:14`; `49-MEDIUM…md:24` |
| **L10** QSB-104 wording | Yes | `01-MEDIUM…md:11`; `advisories/02-…/README.md:55` |
| **L11** "contains pull requests `#992` and `#979`" | Yes | `README.md:79`; `advisories/README.md:30` |

### 4.2 Carbon final-docs review (`verify-carbon-final-docs/review.md`)

| Item | Closed? | Where |
|---|---|---|
| **D1** P4 README: "remains incomplete", "final" | Yes | `p4-gui-x11/README.md:253`, `:254` |
| **D2** "2-commit" QubesDB `r43`, replaced-file list, "final" labels | Yes | ledger `:97`, `:137` (label fixed; see **R4** for the rest of that line), `:148`, `:149`, `:154`, `:187` |
| **D3** "standalone" `11319` on `main` | Yes | `05-MEDIUM…md:3`, `:18`, `:151` |
| **D4** review count and Trace 41 | Yes | `patches/verified/README.md:7` ("Traces 39–42"), `:19` ("24 review records"; the folder holds 24 files) |
| **D5** `WORKAROUNDS.md` §18.6 | Yes | `WORKAROUNDS.md:1135` (the heading and its anchor are unchanged) |
| **D6** QubesDB sync in `17-INFO`, `18-MEDIUM`, folder-`02` index | Yes, and brought up to `v4.3.4` (Carbon's own text still said "unmerged on `release4.3`", which N2 overtook) | `17-INFO…md:11`; `18-MEDIUM…md:9`, `:12`; `advisories/02-…/README.md:14` |

### 4.3 Fable placement review of Trace 42 (`verify-fable-p4-placement/review.md`, sections 4.4 and 5)

| Requirement | Result |
|---|---|
| Both reviewers agree (4.4, item 1) | **Yes.** `verify-carbon-p4-placement/review.md`: "`PROMOTE TO 01 (MEDIUM)`" for `P4-01`, "`KEEP IN 02`" for `P4-02`. |
| Advisory 47 split (item 2) | **Yes.** `P4-01` is `08-MEDIUM` in folder `01`. `47-MEDIUM` keeps its path, covers only `P4-02`, and says "dom0 only; no security impact demonstrated" in its title (`:1`) and its classification row (`:9`); the same words are in `advisories/02-…/README.md:33` and, split over two sentences, in `README.md:41`. |
| The 12 sentences of section 5.1 | **12 of 12 present in `08-MEDIUM`, byte for byte** (my own comparison, `scratch/banned_scan.log`): title `:1`, one sentence `:3`, five "how it was proven" paragraphs `:20`–`:28`, "not shown" `:214`, version `:220`, workaround `:252`, classification `:11`, reviews `:12` (Carbon result filled in). The one-sentence impact is also in `README.md:25`, `WORKAROUNDS.md` §18.2 and `p4-gui-x11/README.md:13`; the workaround paragraph is in §18.2. |
| The phrases of section 5.2 (and Carbon section 3.4) | **0 in any `P4-01` claim.** My own list of 19 patterns, wider than the stage's, run over the whole of `08-MEDIUM`, `47-MEDIUM`, `reproducers/trace42-gui-p401/README.md` and §18.2, and over every line of every other Markdown file (not only changed ones) that names `P4-01`, Trace 42 or 39, `08`/`47`, `p4-gui-x11`, `[qube-name]`, title bar or `S09`: 56 candidates, each read. All are verbatim trace lines, negations ("not an attack shown end to end"), the six withdrawn statements quoted as withdrawn in `47-MEDIUM`, statements about QSB-072/128 or state B/D, Trace 39's own numbers with their label, or other subjects (the `i3-settings-qubes` repository name, Advisory 43). The one sentence I count as a leftover is **R4**. |
| Screenshots published with hashes (item 4) | **Yes**, all 20 (section 5.3). |
| Evidence tiers kept apart (item 5) | **Yes.** `08-MEDIUM` has "Earlier lab-only results (not part of this claim)"; Trace 39 is labelled everywhere except **R4**. |
| `SUMMARY.md` of the trace lane fixed before it is copied (item 6, section 5.3) | **Yes.** It is not in the tree. The corrected copy (`trace-42-corrected-summary.md`, `4973a65d…2b41`) has all five corrections; none of the four old sentences occurs in the tree. |

### 4.4 The facts the task named

| Fact | Result |
|---|---|
| QSB-128 ↔ `02-HIGH`, QSB-127 ↔ `04-MEDIUM` | Stated correctly. I fetched both bulletins from `qubes-secpack` `61a418d387ff`: 128 bulletin files; titles, dates (2026-12-05), "version 4.3.20" and both credit sentences match the quotes; SHA-256 `d8722ce3…` and `a7c90088…` as in the earlier review. Both have good detached signatures by the two security-pack keys of that repository (`gpg --verify`, `scratch/qsb-sig-check.log`; keys taken from the same repository, not checked against the master key). QSB-127 was last changed and re-signed on 7 December, as the text says. |
| Trace 41 / `P6-2` kept in folder `02` | Yes: `README.md:48`, `:70`; `advisories/02-…/README.md:15`, `:35`, `:55`; ledger `:16`. Both placement reviews are published. The `.txt` and `.cast` are byte-identical to the lane's files. |
| Trace 42 / `P4-01` promoted, `P4-02` kept | Yes (4.3). Every number in the advisory re-derives from the trace: 5/5, 0/5, 5/5, 0/5, 0/5; state C identical in all 5 trials of each run; all 77 lines of the seven excerpt blocks are verbatim lines of the `.txt`, in order (`scratch/check_excerpts.log`). The `.cast` has 163 events, 893.2 s, one 651.46 s gap, and contains every non-empty line of the `.txt`. |
| Pixel numbers | Recounted from the PNG files (`scratch/px.log`): title rows 0–6 unchanged (2,856 of 2,856); rows 7–23 = 816 border + 6,120 green; left, right, bottom frame strips 1,200 / 1,200 / 1,632 green; 0 dark title-text pixels in state C (589 and 592 in the normal windows); runs 1 and 3 identical inside the frame rectangle. |
| The two stock binaries | I downloaded both RPMs again from `yum.qubes-os.org` (06:22 UTC): `qubes-guid` in `qubes-gui-daemon-4.3.18-1.fc41` is `9eb7fd93…ce60e`, in `4.3.20-1.fc41` it is `dbc92861…2d04`, the hashes of runs 1/5 and 3. Signatures good with key `F3FA3F99…7F3FADA4`. `current` has 4.3.18 and no 4.3.20; no 4.3.21 exists in the testing repositories. |
| Patch used in the "after" runs | `p4-fable-fix/bin/BUILDINFO.txt`: run 4 = `v4.3.20` + the published `-r43-upstream` file; run 2 = `v4.3.18` + `plain-v4318-p4.patch` (`91287c0c…40cb`, same `+`/`-` lines as the published files, my comparison). As the advisory says, that second file is not published. |

---

## 5. Check 2 — patches, manifests, traces and review copies: **PASS**

### 5.1 Manifests (`scratch/check_manifests.log`)

- All **20** `SHA256SUMS.txt` files under `patches/verified/` verify (`sha256sum -c --strict`). **324** patch files, 324 manifest lines; every patch file is listed exactly once; no patch file lies in a folder without a manifest.
- Counts: `core-python` 25, `userspace-c` 25, `linux-kernel` 14, `xen-qemu` 18 (= 82); `frontiers` 20; `saturation` 132 (`s6` 22); `post-saturation` 90 (`pass2-unified` 15). 82 + 20 + 132 + 90 = 324.
- `traces/42-shots/SHA256SUMS.txt`: 20 of 20 PNG files OK. The manifest is byte-identical to `live-trace-42/shots.sha256` (`169e36e0…f984`), and each PNG is byte-identical to its file in `live-trace-42/shots/` (845,536 bytes in total; no text chunk or other metadata in any PNG).
- Trace 42 `.txt` (`2ed6cfb2…63b4`) and `.cast` (`c7f145be…6b63`), Trace 41 `.txt` (`34ce07f1…`) and `.cast` (`decbcfe2…`): byte-identical to `live-qsb-traces/`.
- Reproducers: `t42_guest_icccm.c` `e0656089…c0c3`, `t42_dom0_measure.py` `ed25fd07…de72`, `run_trace_42.sh` `a59675aa…dab5` — identical to `live-trace-42/`. The Python hash is also the one the trace header prints for the script it ran.

### 5.2 Promoted patch files (`scratch/check_promoted.log`, `dualpass-matrix.log`)

**48** patch files differ from HEAD (46 modified, 2 added, 0 deleted). Each one is byte-identical to a file in one of the six reviewed `out/` folders, and all six source manifests verify:

| Source | Files | Destination |
|---|---:|---|
| `p4-fable-fix/out/` | 6 | `post-saturation/p4-gui-x11/` |
| `fix-p3-fable/out/` | 18 | `post-saturation/p3-qemu-902/` |
| `fix-r3-lint-and-p3/out/` | 8 | `core-python/` (`11317c`, `11318`, `11319` `main`), `pass2-unified/` (3), `s5` (`qubes-core-admin-linux-s5b-{main,r43}`) |
| `fix-p7-fable/out/` | 8 | `s2` (2), `s4` (`qubes-desktop-linux-manager-main`), `s6` (`qubes-core-qubesdb-main`), `pass2-unified/` (4) |
| `rebase-dec08/out/` | 4 | `s5/qubes-core-admin-s5b-main` (`9802242d…66cb`), `p6/qubes-core-admin-main` (`31414820…64d3`), new `s6/qubes-core-qubesdb-r43-v434` (`657011c1…9f6f`), new `pass2-unified/qubes-core-qubesdb-pass2-r43-v434` (`53f9fe7d…1740`) |
| `rebase-qubes-manager/out/` | 4 | `frontiers/qubes-manager-{main,r43}` (`5b3bd6ef…99ed`, `632be6dc…d2ff`), `s4/qubes-manager-{main,r43}` (`9653fbaf…29a8`, `84113304…d03b`) |

The two older files of `fix-r3-lint-and-p3/out/` that the 8 December rebases replace (`70c88153…`, `1fa8ae3a…`) are correctly no longer in the tree. All eight files of the two rebase folders are published; none is left out.

**Both reviews name these bytes:**

| Files | `claude-fable-5-2` | `gemini-4-carbon` |
|---|---|---|
| 4 files of `rebase-dec08/out/` | `verify-fable-rebase-dec08/review.md` section 1.1 (round 1 = P7 round 7): PASS, full SHA-256 of each | cross-signoff Round 8: PASS, 16-digit prefixes equal |
| 4 `qubes-manager` files | Round-2 addendum A.1 (= P7 round 8): 4 of 4 PASS, full SHA-256 "now" equal to the staged files. (Round 1 had NEEDS-CHANGE for the author line of the two `main` files; they were re-authored and only lines 1–2 changed.) | Round 9: 4 of 4 PASS, prefixes equal. (Round 8: one author-line-only NEEDS-CHANGE, resolved.) |
| 6 P4 files, 8 + 8 files of the 6–7 December rounds, P3 `0017` and `0018` | hash named in the Fable review or its inventory logs (30 of the 48 files have a direct hash reference) | hash named in the cross-signoff (32 of 48) |
| P3 `0001`–`0016` | Fable round 2 names the manifest `4b481970…` of the series it reviewed; that is `fix-p3-fable/out-pre-r25/`, and I compared: `0001`–`0016` are byte-identical to the published files | Round 6: "`0001..0016` byte-identical" |
| P3 `0017`, `0018` | Against the Fable-reviewed files: `0017` differs in line 1 and in the one corrected sentence, same `git patch-id` (`8d57c95e…`), and from line 2 on equals the reviewer's own proposed file; `0018` differs in line 1 only | Round 6: PASS for `3708c5db…` and `3f8fe058…` |

Other facts about the 48 files: every commit carries the `Co-authored-by: sisyphus-dev-ai` trailer except the known pure upstream cherry-pick `p3-qemu-902/0016`; none carries the `audit@qubes-os.local` author line.

### 5.3 Review copies (`scratch/check_reviews.log`)

All **11** review files that this update adds were compared with their raw lab reviews, token by token, after removing the "Published copy" header:

| Published copy | Raw review | Header SHA-256 = raw file today | Differences |
|---|---|---|---|
| `fable-5-2-dec08-rebases-review.md` | `verify-fable-rebase-dec08/review.md` | yes (`9f4103a0…`) | 1 lab address, 1 instance ID |
| `fable-5-2-p1-xen-419-review.md` | `verify-fable-p1-all/review.md` | yes (`be862b5f…`) | 2 addresses, 2 instance IDs |
| `fable-5-2-p2-linux-618-review.md` | `verify-fable-p2/review.md` | yes (`5ed69da3…`) | none |
| `fable-5-2-p3-qemu-902-review.md` | `verify-fable-p3/review.md` | yes (`d9a7968c…`) | 2 instance IDs |
| `fable-5-2-p4-01-trace-42-placement-review.md` | `verify-fable-p4-placement/review.md` | yes (`c32f4b76…`) | none |
| `fable-5-2-p4-gui-x11-review.md` | `verify-fable-p4-v2/review.md` | yes (`4b9244da…`) | 1 address |
| `fable-5-2-p6-2-preload-placement-review.md` | `verify-fable-p6-2-placement/review.md` | yes (`f158e10f…`) | none |
| `fable-5-2-p7-pass2-and-rebases-review.md` (Rounds 1–8) | `verify-fable-p7/review.md` | yes (`9301d8c5…`) | 2 addresses, 2 instance IDs |
| `gemini-4-carbon-p4-01-trace-42-placement-review.md` | `verify-carbon-p4-placement/review.md` | yes (`660bbb35…`) | none |
| `gemini-4-carbon-p6-2-preload-placement-review.md` | `verify-carbon-p6-2-placement/review.md` | yes (`05da4b5f…`) | 2 links re-pointed into the repository |
| `gemini-4-carbon-post-saturation-cross-signoff-review.md` (Rounds 1–9) | `cross-signoff/review.md` | yes (`31a65403…`) | none |

No other token differs. No public address and no instance ID is left in any copy. `verify-fable-p6.md` gains one visible retraction line and nothing else. The folder holds 24 review files, the number the text gives.

---

## 6. Check 3 — gates and hygiene: **PASS**

| Gate | How | Result |
|---|---|---|
| Frozen files | `git diff --cached --name-status`, blob comparison with HEAD | No deletion, rename or mode change. All 78 trace files of HEAD (01–40) unchanged. Of the 408 patch files at HEAD exactly the 46 named above changed; no withdrawn archive, no file under `candidates/`, `adversarial-review/`, `audit/`. The count of retraction markers in every folder-`01` page is the same as at HEAD. **One thing to know:** `patches/third-pass/README.md`, `patches/fourth-pass/README.md` and `patches/WITHDRAWN.md` are staged; in each, only the number `322` → `324` in the dated "superseded" banner changed (in `WITHDRAWN.md` also `131` → `132` and `89` → `90`). Their tables and the archived patches are untouched. |
| Lab addresses, cloud IDs, secrets | My own patterns (`scratch/hygiene.py`), wider than `secret_scan.py`, over all 12,802 added lines of the 126 staged text files, the printable strings of the 20 PNG files, and all 1,669 tracked files for the two lab addresses and cloud IDs | **0** public IPv4 addresses (only `10.x`, `127.x`, the documentation range `198.51.100.88` and the Tor version `0.4.9.15`), **0** lab addresses, **0** cloud resource IDs, ARNs or cloud host names, **0** key, token or password patterns, 0 SSH keys, 0 machine IDs, 0 local secret paths. The `.cast` headers carry no environment. |
| `qubes-issues` full URLs | added lines; whole tree | Added lines: only `#11316`, `#11322`, `#11328` (all in the allowed set). Whole tree: 178 URLs; the only out-of-set ones are the three known ones inside unchanged patch files (`frontiers/qubes-fwupd-main.patch`, `frontiers/qubes-whonix-main.patch`, `s6/…split-gpg-main.patch`). |
| `check_index.py` | on a private copy of the tree with its `.git` | PASS — 18 linked issues, 3,713 local links, GUI fix coverage truthful |
| `pytest test_index.py` | same copy, no cache written | 10 passed |
| `#anchors` | the stage's `anchor_check.py` and my own checker (`scratch/linkcheck.py`, GitHub slug rules) | 98 anchor links, 0 missing. My checker: 3,753 relative links in 285 Markdown files (3 images), **0 broken** (one false hit in an unchanged file). It cannot see **R2**, because a link with a space is not a link. |
| `secret_scan.py` | same copy | PASS — 146 paths |
| `_tools/p401_check.py` | run again, read-only | PASS, same 7 allowed hits as in `logs/03-gates.log` |
| External links | all 31 distinct URLs in added Markdown lines outside the review copies | all HTTP 200 |
| Text hygiene | | All 126 staged text files are valid UTF-8, no CRLF, no whitespace error (`git diff --cached --check`), no invisible control characters; all 89 tables in staged Markdown have consistent columns. `run_trace_42.sh` passes `bash -n`; `t42_dom0_measure.py` parses. |
| Index = work tree | `git checkout-index` export compared with the work tree | 1,669 of 1,669 tracked files equal; nothing unstaged |

---

## 7. Upstream status, checked again on 8 December 2026, 06:10–06:30 UTC

`git ls-remote` and the GitHub API, from the lab host. Every value the staged text gives is still the head.

| Repository | Staged text | Now | Agrees |
|---|---|---|---|
| `qubes-core-qubesdb` | `main` = `release4.3` = `v4.3.4` = `ec6e82998c` (8 December 00:47 UTC) | the same; commit "version 4.3.4", 2026-12-08T00:47:47Z, parent `ec67cc96a3` | yes |
| `qubes-core-admin` | `main` `73933dd1f5` (pull requests `#929`, `#991`, `#993`, 7 December); `release4.3` unchanged | `73933dd1f5`; the three merges are dated 13:18:40Z, 15:38:09Z and 15:42:02Z on 7 December; `release4.3` `16d5a73334` = `v4.3.53` | yes |
| `qubes-core-admin-linux` | `main` `a2ff2c3b28` (pull request `#237`, 13:06 UTC); `062c87ba0d` merged `#238` / `cfea834` | `a2ff2c3b28`, merge of `#237` at 13:05:59Z, parent `062c87ba0d`; `release4.3` `261db2ec53` | yes |
| `qubes-manager` | `main` `55a87fe7ae` (8 December 01:33 UTC); `release4.3` `15f8d8e193` = `v4.3.25-1` | `55a87fe7ae`, 2026-12-08T01:33:42Z; `release4.3` `15f8d8e193` = `v4.3.25-1` | yes |
| `qubes-linux-kernel` | `stable-6.18` = kernel 6.18.66 (`4d5ced87b9`, 5 December) | `4d5ced87b9` = tag `v6.18.66-1`, "Update to kernel-6.18.66", 2026-12-05T05:10:30Z; `main` `44b9a3c532` | yes |
| `qubes-gui-daemon` | `release4.3` `0542143e1b` = `v4.3.20`; `main` `4d8c2519ec`; no newer 4.3 release | the same; no `v4.3.21` tag; no 4.3.21 package in `current-testing` or `security-testing`; `current` still has 4.3.18 only | yes |
| `qubes-secpack` | `main` `61a418d387ff`, 128 bulletins | the same | yes |

The kernel sentences ("34 of 37 apply on 6.18.66; `11331c`, `s3/0004` and `p2/0006` do not; 6.18.66 has upstream's own `gntdev` fix `7620a997e4`") match `rebase-dec08/logs/75-kernel-6.18.66.log` and section 6 of the published Fable P2 review. They are apply-only results on a reduced tree and the text says so. I did not repeat them.

---

## 8. Notes for the orchestrator (no change requested)

1. **Author lines in older patch files.** In the staged tree 62 commits still have the author `Qubes Security Lab <qubes-security-lab@users.noreply.github.com>` (17 of them in the P3 series that this update replaces, unchanged from HEAD) and 19 have `Qubes Security Audit <audit@qubes-os.local>` (none in a file of this update). The Fable review of the 8 December rebases gave NEEDS-CHANGE for exactly these two lines where it met them, and left the rest "for the project owner to decide". This update adds no such line and removes four. The published review copy says all this openly. Decide before any of these files is sent upstream.
2. **The patch of run 2 is not in the repository.** `plain-v4318-p4.patch` (`91287c0c…40cb`) is named with its hash in `08-MEDIUM` and the P4 README. A reader cannot rebuild the 4.3.18 "after" binary from the repository alone; there is no published file for plain `v4.3.18`. The text is honest about it.
3. **The published `gemini-4-carbon` placement review** contains the two notification mistakes of **R1**, and wording the advisory avoids ("deterministically", "strip all"). Its header already says the advisory follows the stricter Fable wording. Verbatim copies should stay verbatim.
4. **A lab qube name is visible.** Seven screenshots and the Carbon review show `pb-platform-2`, the name of an unrelated lab qube. It is not an address, an ID or a secret. The screenshots cannot be cropped without breaking their hash link to the recording.
5. **The compile command of the reproducer README works.** I ran exactly `gcc -O2 -Wall -Wextra -Werror t42_guest_icccm.c $(pkg-config --cflags --libs vchan-xen xengnttab) -o t42_guest_icccm` on the published file in the lab image `localhost/live-r43-fc41` (Fedora 41, gcc 14.3.1, no network, output in memory only): no warning, exit 0 (`scratch/compile-check.log`). The binary was not run. The README's statements about the three files hold: the shell driver calls `rpm -V qubes-gui-daemon` at the start and the end, never writes `/usr/bin/qubes-guid`, and removes the test qube; the Python argument order matches the README's example; the feature names `gui-override-redirect` and `gui-default-override-redirect` and the value `disabled` match `qvm_start_daemon.py` in the lab mirror.
6. **`SUMMARY.md` of the stage** (not published): the PNG sizes are 18.5–62.2 kB, not "19–61 KB"; "consistently everywhere" is not right for the counts (**R3**).
7. **Before any mail to the Qubes Security Team** the open point of `SUMMARY.md` section 4.2 still stands (install 4.3.20 in the lab `dom0`, repeat runs 3 and 4 with `qvm-start-daemon`). The staged text says "not yet done" and claims no contact. I found no sentence that says the team was contacted about `P4-01`.

---

## 9. Limits of this audit

- **No live test, no contact with `dom0`.** Whether the lab is reachable and what is installed there was not checked. Everything about the live runs comes from the published recording, the screenshots and the lane's build record.
- **One reviewer, one model.** This is the `claude-fable-5-2` half. It does not replace the `gemini-4-carbon` read of this draft that `SUMMARY.md` section 4.1 asks for.
- **Patch bodies were compared, not read again.** Their content rests on the earlier reviews; I checked that the published bytes are the reviewed bytes.
- **Review copies were diffed against their sources, not re-read in full.**
- **Not every unchanged file was read.** For unchanged Markdown I looked only at lines that name `P4-01`, the two traces, Advisory 47 or the patch counts.
- **Upstream facts are a snapshot** of 8 December 2026, 06:10–06:30 UTC. The bulletin signatures were checked with keys from the same repository only.
- **Placement was not judged again.** Both placement reviews exist and agree; I checked that the text follows them.

## 10. What this audit did on the machines

- Written on the lab host: this file and `verify-fable-prepush/scratch/` (about 1 MB at the end). During the work the folder also held an export of the staged index, a private copy of the tree with its `.git` (for the gates), four downloaded RPM and bulletin files and two throw-away `gpg`/`rpm` key folders; all were removed at 06:46 UTC. I wrote nothing to `/tmp` or `/var/tmp` on the lab host on purpose, and nothing of mine is there now (checked); the gates ran with `TMPDIR` inside `scratch/` and the container wrote to memory only. I cannot rule out short-lived temporary files made by the tools themselves (`bash`, `podman`, `gpg`).
- One container run from an existing local image (`--rm`, no network, read-only root, 2 CPUs, 1 GiB); no image was built or pulled.
- Network from the lab host: GitHub (`git ls-remote`, API, raw files of `qubes-secpack`), `yum.qubes-os.org`, `keys.qubes-os.org`, and the 31 URLs of the link check.
- On the local workstation: six screenshots (about 290 kB in all) were copied to a folder of their own under `/tmp/opencode/` to look at them, and removed again; nothing else.
- Every `git` command in `tree/`, the tracker and `tracker-stage` ran with `GIT_OPTIONAL_LOCKS=0`. The listing of `stage-p401-draft/` (3,145 entries with size, time and mode) and the SHA-256 of its index are the same before and after.
- **One slip:** while tidying `scratch/` I deleted my own `px.py` and wrote it again from the same logic; `px.log` is the output of the original run.

## 11. How to repeat

```bash
RUN=/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack; S=$RUN/verify-fable-prepush/scratch
export GIT_OPTIONAL_LOCKS=0
git -C $RUN/stage-p401-draft/tree checkout-index -a --prefix=$S/idx/     # export of the staged index (reads only)
cp -a $RUN/stage-p401-draft/tree $S/treecopy                            # private copy for the gates
bash $S/check_manifests.sh $S/idx        # expected: 20 x OK, manifest_lines=324, 20 PNG OK, FAIL=0
bash $S/check_promoted.sh                # expected: changed_or_added_patches=48 without_source=0
python3 $S/check_reviews.py              # expected: 11 x OK, ALL_OK
python3 $S/hygiene.py                    # expected: no GLOBAL address, every credential pattern 0, whole-tree matches 0
python3 $S/banned_scan.py $S/idx         # expected: 12 x OK; 56 candidates to read
python3 $S/check_excerpts.py $S/idx      # expected: excerpt lines 77, not found verbatim 0
python3 $S/linkcheck.py $S/idx $S/staged-names.txt     # expected: BROKEN: 1 (a false hit in an unchanged file)
python3 $S/tablecheck.py $S/idx $S/staged-names.txt    # expected: rows with a wrong cell count: 0
python3 $S/px.py $S/idx/traces/42-shots  # expected: green 1200 / 1200 / 1632; dark title-text pixels … | state C 0
python3 $S/px3.py $S/idx/traces/42-shots # expected: light pixels in 7 of the 20 files (R1)
python3 $S/px2.py $S/idx/traces/42-shots # expected: 2570 of 30720 title-band pixels differ in run 2, state D
grep -n '\] (' $S/idx/patches/verified/README.md       # R2: two hits on line 21
( cd $S/treecopy && PYTHONDONTWRITEBYTECODE=1 python3 verification/maintainer-triage/check_index.py \
  && python3 -m pytest -q -p no:cacheprovider verification/maintainer-triage/test_index.py \
  && python3 verification/maintainer-triage/secret_scan.py \
  && python3 $RUN/stage-final-docs/_tools/anchor_check.py . | tail -1 )
rm -rf -- "$S/idx" "$S/treecopy"
```

## 12. Files of this audit

| File | Content |
|---|---|
| `review.md` | this file |
| `scratch/check_manifests.sh`, `.log` | the 20 patch manifests and the screenshot manifest |
| `scratch/check_promoted.sh`, `.log`; `dualpass-matrix.log` | the 48 changed patch files against the six `out/` folders; which reviews name each hash |
| `scratch/check_trace42_bytes.log` | traces, screenshots and reproducers against the lane's files |
| `scratch/check_reviews.py`, `.log` | the 11 review copies against their raw reviews |
| `scratch/hygiene.py`, `.log` | addresses, IDs, secrets, issue URLs |
| `scratch/banned_scan.py`, `.log` | the 12 sentences and the phrase candidates |
| `scratch/check_excerpts.py`, `.log` | excerpts and numbers of `08-MEDIUM` against the trace |
| `scratch/linkcheck.py`, `.log`; `tablecheck.py`; `ext-urls.txt`, `.log` | links, anchors, tables, external URLs |
| `scratch/px_lib.py`, `px.py`, `px2.py`, `px3.py` and their `.log` | pixel recount and the notification finding |
| `scratch/gates.log` | the four repository gates on the private copy |
| `scratch/rpm-check.log`, `qsb-sig-check.log`, `compile-check.log` | package hashes and signatures, bulletin signatures, compile test |
| `scratch/secpack/` | the two bulletins, their four signature files and the two public keys as fetched (lab scratch; do not copy into the tracker) |
| `scratch/before-stage-listing.tsv`, `after-stage-listing.tsv` | proof that `stage-p401-draft/` was not changed |
| `scratch/staged-*.txt`, `p401-mention-files.txt` | file lists used by the scripts |

---

## 13. Verdict

**`NEEDS-CHANGE`** — text only. Apply **R1**–**R4** of section 2 (8 one-line edits in 7 Markdown files: `08-MEDIUM…md:82`; `patches/verified/README.md:21` twice; `README.md:47`; `advisories/02-outside-threat-model-worth-fixing/README.md:27`; `…/41-MEDIUM-OPTIN…md:14`; `patches/README.md:14`; `verification/verified-patches/post-saturation/README.md:137`), re-run the gates, and confirm that nothing but those seven files changed. With that done the staged update is **PASS** for the push from this reviewer's side: patches, manifests, traces, screenshots, reproducers, review copies and all hygiene gates are correct now and are not touched by these edits.

Reviewer: `anthropic/claude-fable-5-2`, 8 December 2026

---

## Round-2 Final Pre-Push Confirmation: NEEDS-CHANGE (one item left, in the two new review copies; `R1`–`R4`, `S1`–`S7` and everything else PASS)

| | |
|---|---|
| **Reviewer** | `anthropic/claude-fable-5-2` (the reviewer of Round 1 above) |
| **Date** | 8 December 2026, 07:18–08:13 UTC |
| **Reviewed** | The rebuilt staged index of `stage-p401-draft/tree/`: 149 staged paths (45 added, 104 modified), `+13,358 / −1,277` against `2bc39bd`, nothing unstaged. SHA-256 of `.git/index`: `002d46b0…66a8`; SHA-256 of `git ls-files -s`: `4b6f669f…2081` (the list is saved as `scratch/r2-index.txt`). |
| **Asked** | To confirm that `R1`–`R4`, `S1`–`S7` and the two new review copies are done cleanly with no regression, and to append a "…Confirmation: PASS" section. **I cannot give that heading yet**: the two new review copies are not clean (`R5` below). Everything else is confirmed. |
| **Kind of evidence** | Byte comparison; two listings of the stage directory with the time stamps of its git objects; my own scans; the repository gates on a private copy; `git ls-remote` of all 124 repositories; two fresh-clone `git am` runs; `curl -I` requests; a comparison of rendered Markdown. Every `git` read used `--no-optional-locks`. **No live test; `dom0` was not contacted.** |

### R2.1 Result

| Item | Result |
|---|---|
| `R1`–`R4` | **Resolved, with the text of section 2.** `R1` `08-MEDIUM…md:82`; `R2` `patches/verified/README.md:21` (both links); `R3` `README.md:47`, `advisories/02-…/README.md:27`, `41-MEDIUM-OPTIN…md:14` (here in Carbon's longer wording of the same fix), `patches/README.md:14`; `R4` ledger `:138`. |
| `S1`–`S7` | **All applied.** `S1` `47-MEDIUM…md:29`; `S2` `08-MEDIUM…md:16`, `:255`, `:257` and `WORKAROUNDS.md:15`; `S3` `README.md:79`; `S4` `README.md:27`, `18-MEDIUM…md:9`; `S5` `SECURITY.md:6`, `patches/README.md:9`, `:10`; `S6` `08-MEDIUM…md:5`, `:289`, `p4-gui-x11/README.md:3`, ledger `:32`, `:99`; `S7` ledger `:145`, `pass2-unified/README.md:3`. (Ledger lines are one lower than in Round 1 because of the new row `:20`.) |
| Carbon `P1`–`P4`, `M1` | **All applied**, with Carbon's exact strings (all 15 new strings are in the tree, none of the 15 old ones is left). Two of them are things Round 1 of this audit missed: the `14` → `15` count in `patches/verified/post-saturation/README.md:13` (the table now adds up to 90), and the move of `qubes-desktop-linux-manager` `main` (my Round-1 section 7 re-checked only seven repositories). |
| Regressions | **None.** The 18 edited files differ from Round 1 by the listed edits only (byte proof), and the other 129 staged files are the files of Round 1 (R2.3). |
| Patches, manifests, traces, screenshots, reproducers, the 11 earlier review copies | **Unchanged since Round 1 and re-verified:** 20 manifests / 324 patch files OK; 20 screenshots OK; the 48 promoted patch files have the same sources and hashes as in Round 1; traces, screenshots and reproducers identical to the lane's files by SHA-256 (`scratch/r2-check_trace42_bytes.log`). |
| Gates and hygiene | **All pass** (R2.4). |
| The two new review copies | **Not clean: `R5`.** |

### R2.2 `R5` (required) — the two new review copies misquote the reviews

**Files:** `verification/verified-patches/post-saturation/reviews/fable-5-2-prepush-final-review.md` and `…/gemini-4-carbon-prepush-final-review.md`.

**What is wrong.** Both reviews quote Markdown link syntax inside inline code (the old and new strings of their fixes). The sanitizer took these quotes for real links to lab files and rewrote them. Example, the "New" cell of the first `R2` row above:

```text
this review:     ``[`frontiers/qubes-manager-r43.patch`](frontiers/qubes-manager-r43.patch)``
published copy:  ``frontiers/qubes-manager-r43.patch ('frontiers/qubes-manager-r43.patch', lab run directory, not published)``
```

Measured by rendering each raw review and its copy with `markdown-it-py` and comparing what a reader sees (`scratch/r2_render_compare.py --all`):

| Copy | Places that read differently from the raw review | Added remark "lab run directory, not published" |
|---|---:|---:|
| `fable-5-2-prepush-final-review.md` | 4 | 3 |
| `gemini-4-carbon-prepush-final-review.md` | 11 | 15 |
| each of the other 11 copies this commit adds | 0 | 0 |

**Why it has to be fixed.**

- The added remark is untrue 18 times: 17 times the path it is attached to is a file or folder of this repository, and once it is attached to an ellipsis.
- The copies no longer show the fixes the reviews proposed (my `R2` "New" strings; Carbon's `P2` strings), and five lines of the Carbon copy have broken inline code.
- The header of both copies says "Only these changes were made: … links to files outside this repository were turned into plain text or re-pointed …". But 16 of the 18 places are quoted strings, not links; 17 of the 18 targets are inside the repository; and in four quoted strings backticks were removed or turned into apostrophes.
- The remark occurs in none of the other 24 review files, and the 11 other copies of this commit read exactly like their raw reviews. This is the same kind of defect as `R2` (text that does not say what it should), in the two files this round was asked to check.

**Why the sanitizer did it.** `verification/maintainer-triage/check_index.py` reads link syntax as a link even inside inline code. With the two bodies copied verbatim it fails with 18 "broken local link" errors (measured on a private copy). So a byte-for-byte copy cannot pass the gate; a copy that reads the same can.

**Fix — either one.**

- **A (tested).** In section 3 of `_tools/p401_build.py`, make the two pre-push bodies with `sanitize()` from `verify-fable-prepush/scratch/r2_sanitize_reference.py` instead of the present code path (`python3 r2_sanitize_reference.py <tree> <raw review> <lab directory of the review>` prints the body; it applies the stage's own address and ID redactions first). It leaves fenced blocks alone, writes inline code that quotes a link as an HTML `<code>` element with character references (it reads the same; the gate does not take it for a link), and re-points a real link to the same repository file or reduces it to its text. Add to the two header notes: "Inline code that quotes Markdown link syntax is written as an HTML `<code>` element with character references; it reads the same when rendered." Tested on a private copy with bodies made this way from both raw files as they are now, Round-2 sections included: 0 differences, `check_index.py` PASS (3,728 links), `pytest` 10 passed, 98 anchors with 0 missing, secret scan PASS, `p401_check.py` PASS with the same output as on the staged tree.
- **B.** Leave the two copies out of this commit: remove the ledger row `:20` and the two mentions in ledger `:53` and `:157`, and set "26" back to "24" there and in `patches/verified/README.md:19`.

**Acceptance test (no further review round is needed):**

```bash
RUN=/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack; S=$RUN/verify-fable-prepush/scratch; T=$RUN/stage-p401-draft/tree
PYTHONDONTWRITEBYTECODE=1 python3 $S/r2_render_compare.py $T/verification/verified-patches/post-saturation/reviews --all | tail -1
#   expected:  TOTAL differences + inserted remarks: 0
diff <(git --no-optional-locks -C $T ls-files -s) $S/r2-index.txt | grep '^[<>]' | cut -f2 | sort -u
#   expected with fix A: only the two pre-push review copies (and docs/aws-qubes-lab.md if note 1 of R2.6 is applied)
#   any other path in this list is text this review has not seen
#   expected with fix B: those two copies, the ledger README and patches/verified/README.md
```

**When both commands give the expected output and the gates of `_tools/rebuild.sh` still end with `GATES_FAIL=0`, my verdict for the push is PASS.**

### R2.3 How "no regression" was proven

- **129 of the 149 staged files are the files of Round 1:** all 48 changed patch files, 11 manifests, 20 screenshots, 4 trace files, 3 reproducer files, 12 review files and 31 Markdown files. No copy of the Round-1 index exists, so this rests on my two listings of `stage-p401-draft/` (every entry with size and time, loose git objects included). For this rebuild I tested that its last `git add` stamps exactly the loose blobs its index names: 515 objects carry the time of the index (07:16:28 UTC), and they are exactly the 515 loose blobs of the index. The Round-1 rebuild stamped 513 objects in the same way (05:55:06 UTC); I take them to be the loose blobs of the Round-1 index. The two sets share 495 blobs. The 20 blobs only in the new set belong to the 18 edited files and the 2 new copies. The 18 blobs only in the old set are exactly the ones I get by undoing the edits (next point). Each of the 129 files also has the size it had in Round 1, and 63 of them were not rewritten at all. Script and log: `scratch/r2_object_sets.py`, `r2_object_sets.log`.
- **18 Markdown files changed, by exactly 42 edits.** For each file I undid the listed edits and got, byte for byte, one of those 18 Round-1 blobs (for `SECURITY.md`, newly staged, it is the `HEAD` blob). So nothing else in them changed. The 42 are the edits of `R1`–`R4`, `S1`–`S7`, `P1`–`P4` and `M1`, the "24" → "26" count and the three ledger mentions of the two new copies, and one grammatical follow-up of `S6` in the P4 README ("and to keep"). Script and log: `scratch/r2_reverse_oracle.py`, `r2_reverse_oracle.log`.
- **2 files are new:** the two review copies of `R5`.
- **The gate script.** `_tools/p401_check.py` grew from 18,265 to 18,461 bytes. The 196 bytes are exactly the two allow-list lines for the two new files. I kept no Round-1 copy of the script, so this is a size check, not a byte comparison. It does not matter for the result: my own phrase scan, which does not use the script, finds no new candidate line (R2.4).

### R2.4 Gates and hygiene on the new index

| Check | Result |
|---|---|
| `check_index.py`, `pytest test_index.py`, `anchor_check.py`, `secret_scan.py` (private copy) | PASS (18 issues, 3,727 links); 10 passed; 98 anchors, 0 missing; PASS (149 paths) |
| `_tools/p401_check.py` (read-only run) | PASS; 0 blocking; 7 allowed hits as in Round 1, each on a line whose text is unchanged; the output equals the p401 part of the rebuild's `logs/03-gates.log` |
| My scans | 0 public addresses, 0 lab addresses, 0 cloud IDs and 0 key, token or password patterns in the added lines of the 129 staged text files and in the printable strings of the 20 PNG files; 0 lab addresses and cloud IDs in all 1,671 tracked files; the same 9 e-mail addresses as in Round 1; only `#11316`, `#11322`, `#11328` as full issue URLs in added lines |
| The 12 required sentences; phrase list | 12 of 12, byte for byte; the same 56 candidate lines as in Round 1 (one of them now also names the repository `qubes-desktop-linux-manager`; one moved down a line) |
| Excerpts, links, tables | 77 excerpt lines verbatim (log identical to Round 1); 3,767 relative links in the 287 tracked Markdown files, 0 broken (apart from the same false hit in an unchanged file as in Round 1); 0 link-with-space defects outside code; 31 external URLs, all HTTP 200; the 89 tables in staged Markdown outside `reviews/` are consistent, and so are the tables of the two new copies |
| Frozen files | No deletion, rename or mode change; traces 01–40 and every other patch file equal to `HEAD`; in `patches/WITHDRAWN.md`, `patches/third-pass/README.md` and `patches/fourth-pass/README.md` only "Traces 26–40" → "26–42" changed since Round 1 |
| Work tree = index | 1,671 of 1,671 files equal; nothing unstaged |

### R2.5 Facts re-checked for the new text

- **`P4`:** `git ls-remote` of all 124 repositories at 07:29 UTC: all answered; 16 differ from the 4 December manifest, the same 16 that `README.md:79` names, with the heads the text names. `qubes-desktop-linux-manager` `main` is `969aa382cc`; the published `s4` `main` file applies there with `git am --whitespace=error` on a fresh clone (tree `a9fe5bc48520…`, as Carbon found), and the `r43` file applies on `release4.3` `abed786495`. Apply-only.
- **`S4`:** `qubes-db-4.3.4-1.fc41` answers HTTP 200 in R4.3 `current-testing` and 404 in `current` and `security-testing` (07:41 UTC).
- **`S1`:** the two work-area commits of December 2020 are in none of the 18 `v4.0.*` tags of the lab mirror; the first tag that has them is `v4.1.12`.
- **Ledger row `:20`** describes Round 1 of both pre-push audits correctly and claims no result that did not exist when it was written. Its words "review copies verified" can only mean the copies that existed in Round 1; they do not cover the two new ones (`R5`).

### R2.6 Notes

1. `docs/aws-qubes-lab.md:52` still says "Traces 26–40" (optional; same kind as `S5`).
2. The two pre-push copies hold the Round-1 texts; their headers name `7d1bb891…` and `d35bb7c0…`. Both raw files have grown since (Carbon's at 07:23 UTC, this file with this section). The next rebuild will take the new sections in. That is expected and touches only those two files.
3. **The two reviewers differ on `R5`.** Carbon's Round-2 section (appended to its raw review at 07:23 UTC, verdict PASS) calls the same rewrites "unpublished relative-link plain-text conversions" (its item 6). I read it only after `R5` was written. The measurements of R2.2 say otherwise for 17 of the 18 places. The tree should not say that both pre-push audits passed until the acceptance test prints 0.
4. **Correction to a number of Round 1.** Section 6 says the scan covered "12,802 added lines"; git counted 12,790. My script counted one empty line for each new text file and left out 11 added lines that begin with `+++` (file headers inside four changed patch files). The same holds for this round (13,372 against 13,358). I read the 11 lines now: they are plain source paths.
5. The work tree of the stage also holds cache files of the gate runs (`.pytest_cache/` and one `__pycache__/`, seven files, already there in Round 1). Git ignores them and they are not in the index, so they cannot reach the commit. That is why I count 287 Markdown files and Carbon 288.

### R2.7 What this round did on the machines

- Written: this section and files in `verify-fable-prepush/scratch/` (new ones start with `r2`). `stage-p401-draft/` was not changed: its listing (3,152 entries with size, time and mode) and the SHA-256 of its index are the same before and after. `/srv/qubes-lab/tracker/` (`2bc39bd`, clean) and `tracker-stage` (93 staged) were only read. Nothing was committed or pushed.
- Two shallow clones of `qubes-desktop-linux-manager` in `scratch/up/`, removed. A private export and a private copy of the tree (`scratch/idx`, `scratch/treecopy`), removed at the end; the trial bodies of fix A were written only into that private copy.
- Network from the lab host: GitHub, `yum.qubes-os.org`, and the 31 URLs of the link check. Nothing was written on the local workstation.
- To repeat: make `scratch/idx` and `scratch/treecopy` as in section 11, then run `scratch/r2_reverse_oracle.py`, `scratch/r2_object_sets.py` and the acceptance test of R2.2.

### R2.8 Verdict of Round 2

**`NEEDS-CHANGE` — one item, `R5`, in the two new review copies only.** `R1`–`R4`, `S1`–`S7`, Carbon's `P1`–`P4` and `M1` are done as asked, and nothing else changed. Patches, manifests, traces, screenshots and reproducers are the files of Round 1, and all gates pass. Apply fix A or fix B of `R5`; when the acceptance test prints the expected output, the staged update is **PASS** for the push from this reviewer's side, without another round.

Reviewer: `anthropic/claude-fable-5-2`, 8 December 2026

---

## Round-3 Final Pre-Push Confirmation: PASS

| | |
|---|---|
| **Reviewer** | `anthropic/claude-fable-5-2` (the reviewer of Rounds 1 and 2 above) |
| **Date** | 8 December 2026, 08:35–08:44 UTC |
| **Reviewed** | The staged index of `stage-p401-draft/tree/` after the rebuild of 08:18 UTC: 149 staged paths (45 added, 104 modified), `+13,517 / −1,278` against `2bc39bd`, nothing unstaged. SHA-256 of `.git/index`: `1f5908a2…5423`; SHA-256 of `git ls-files -s`: `6950069f…a934` (the list is saved as `scratch/r3-index.txt`). |
| **Kind of evidence** | Comparison of the whole index with the Round-2 list; byte comparison; the acceptance test of R2.2; a second comparison of rendered Markdown with GitHub's Markdown library; the repository gates on a private copy; my scans; `git ls-remote` of all 124 repositories. Every `git` read used `--no-optional-locks`. **No live test; `dom0` was not contacted.** |

### R3.1 The three conditions of R2.2

| Condition | Result |
|---|---|
| Acceptance test 1 | `TOTAL differences + inserted remarks: 0`, exit code 0, over all 13 review copies of this commit |
| Acceptance test 2 | The index differs from the Round-2 list (`scratch/r2-index.txt`) in exactly 3 of 1,671 paths: `docs/aws-qubes-lab.md` and the two pre-push review copies. The path set and all file modes are the same. |
| Gates of the rebuild | `logs/03-gates.log` (08:18 UTC) ends with `GATES_FAIL=0`. My own run on a private copy agrees: `check_index.py` PASS (18 issues, 3,728 links), `pytest` 10 passed, 98 anchors with 0 missing, `secret_scan.py` PASS (149 paths), `p401_check.py` PASS with the same output as in Round 2. |

### R3.2 The three changed files

- **`R5` is resolved with fix A.** The body of each pre-push copy is byte-identical to the body that my reference sanitizer makes from the raw review. Each header names the SHA-256 of the raw file as it was at the rebuild (`b8fcd893…` for this file: 58,715 bytes, Rounds 1 and 2; `b6ba046b…` for Carbon's: 36,766 bytes) and has the new sentence about the HTML `<code>` element. What the headers say is now true: 2 quoted strings of this review and 12 of Carbon's are written as `<code>` elements; one link of Carbon's review is re-pointed to the same repository file; one link in my Round-1 text, whose target was only "…", is reduced to its text; 2 lab addresses in Carbon's review are replaced by the placeholder. The remark "lab run directory, not published" is left in the tree only in the two places where this review quotes it.
- **A second renderer agrees.** I repeated the comparison with cmark-gfm, GitHub's Markdown library (Python package `cmarkgfm`, installed only in `scratch/pylib/`). For all 13 copies the visible text, every inline code text, every code block and every link equal those of the raw review after the address and ID redaction (a re-pointed link counts as equal): 0 differences (`scratch/r3_gfm_compare.py`, `r3_gfm_compare.log`). As a control I put the old link rewriting into a private copy: both comparators then report differences.
- **`docs/aws-qubes-lab.md`** (note 1 of R2.6): one edit, on line 52, "Traces 26–40" → "Traces 26–42". Undoing it gives the blob of Round 2.

### R3.3 Everything else

- The other 1,668 tracked files have the blobs of Round 2 (146 of them are staged), so the results of Rounds 1 and 2 stand. My manifest, promoted-patch, review-copy, excerpt and phrase logs are identical to those of Round 2. The hygiene log differs only in the number of added lines (+159, as git counts): 0 lab addresses, cloud IDs or secret patterns, and no new e-mail address. Links: 3,768 relative links in 287 Markdown files, 0 broken apart from the known false hit. The three changed files are valid UTF-8, with well-formed tables and no whitespace error.
- Upstream at 08:41 UTC: all 124 repositories answered; the same 16 have moved, with the same heads as in Round 2, so `README.md:79` is still current. `main` of the public repository is still `2bc39bd`: nothing has been pushed.

### R3.4 Notes

1. **This section is not in the staged copy yet.** The staged copy of this review ends with Round 2. A rebuild will take Round 3 in. I tested that on a private copy with this file as it is now: all five gates pass, both comparators print 0, and only `fable-5-2-prepush-final-review.md` differs from the staged tree. After such a rebuild the checks below must give the expected output; no further round is needed.
2. Ledger row `:20` still describes Round 1 of the two audits only. That is true as it stands; Rounds 2 and 3 are in the published copy of this review.
3. Carbon's Round-2 section names the SHA-256 of the two copies it looked at (`d636a5b4…`, `145b8209…`). Those were the copies of Round 2; the rebuild has replaced them.
4. From about 08:28 to 08:34 UTC the lab host did not answer the workstation. It had not rebooted, and every check of this round ran after 08:35 UTC.

```bash
RUN=/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack; S=$RUN/verify-fable-prepush/scratch; T=$RUN/stage-p401-draft/tree
PYTHONDONTWRITEBYTECODE=1 python3 $S/r2_render_compare.py $T/verification/verified-patches/post-saturation/reviews --all | tail -1
PYTHONDONTWRITEBYTECODE=1 python3 $S/r3_gfm_compare.py $T/verification/verified-patches/post-saturation/reviews | tail -1
#   expected:  TOTAL differences + inserted remarks: 0     and     TOTAL differences: 0
diff <(git --no-optional-locks -C $T ls-files -s) $S/r3-index.txt | grep '^[<>]' | cut -f2 | sort -u
#   expected now: nothing.  After a rebuild that takes Round 3 in: only fable-5-2-prepush-final-review.md
#   (and the Carbon copy, if Carbon's raw review has grown as well)
```

### R3.5 What this round did on the machines

- Written: this section and files in `verify-fable-prepush/scratch/` (new ones start with `r3`; `scratch/pylib/` holds the Markdown library, 2.5 MB). `stage-p401-draft/` was not changed: its listing (3,152 entries with size, time and mode) and the SHA-256 of its index are the same before and after. `/srv/qubes-lab/tracker/` (`2bc39bd`, clean) and `tracker-stage` (93 staged) were only read. Nothing was committed or pushed.
- A private export and a private copy of the tree (`scratch/idx`, `scratch/treecopy`), removed at the end.
- Network from the lab host: GitHub (`git ls-remote`) and one package download from PyPI. Nothing was written on the local workstation.

### R3.6 Verdict of Round 3

**PASS.** `R5` is resolved, note 1 of R2.6 is applied, and nothing else has changed since Round 2. Within the limits named in section 9, the staged update can be committed and pushed from this reviewer's side.

Reviewer: `anthropic/claude-fable-5-2`, 8 December 2026
