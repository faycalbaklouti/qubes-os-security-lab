# FINDINGS-INPUT-DIV-20261218: the 18 December input-diversion audit in the public tracker

All four tracks of the 18 December dom0 input-diversion audit are written up in `docs.patch`: one audit notes page and two proof folders. There is no new advisory page, because no finding was rated `sec` by its priority review and confirmed by a checker of another model family. Nothing was queued, posted, mailed or pushed.

## Deliverable

- `docs.patch`: `git diff` of the tracker clone against `BASE.txt` (`8807b9c50138f077c47aae21612223a380ac87ab`, lab tracker head at 13:12 UTC), with the new files added by `git add -N`. It holds 92 new files (3 pages, 89 raw logs, scripts, screenshots and the patch file of the proof folders) and 8,435 added lines, 415,944 bytes, sha256 `70c66c2856d11e20dc552732f36305cf41a26c538d8fbfa8ff01b092d469005f`. It changes no existing file. `FILES.txt` lists the paths.
- The 28 PNG files are Git LFS files, so `docs.patch` carries their pointers. The objects are in `lfs-objects/<aa>/<bb>/<sha256>`, listed with hash, size and path in `LFS-OBJECTS.txt`: 26 objects for 28 paths, because two pairs of prompt crops are byte-identical (in the first run, markup never reached the prompt).
- `proof-for-publish/QubesOS__qubes-desktop-linux-manager__device-attachment-prompt-markup/`: that proof folder in full, with the real PNG files. The audit notes page links it as `../../proofs/<name>/README.md`, so the publisher's step for linked proofs can publish it before applying the patch, as for FINDINGS-EXP-U65. The window manager proof folder has no binary file and is complete in `docs.patch`.
- Test apply: `git apply --check` and `git apply` of `docs.patch` on a fresh worktree at `BASE.txt` succeeded, and every text file came out byte-identical to the clone. `git apply` prints whitespace warnings for 74 lines: they are trailing spaces in the verbatim raw logs, which stay as they ran. All 28 LFS pointers in the patch match the 26 stored objects by hash and size. No file name of either proof folder matches the tracker's `.gitignore`.

## Pages

| Page | Content |
|---|---|
| `docs/audits/input-diversion-2026-12-18.md` | lead with the scope of the conclusion; findings table (verdict, tag, where it went, proof) for all six verified-track findings; the cause and design note for WM-01/02; the device prompt finding with the checker's corrections; the table of unverified GUI daemon and Xorg findings (ID, proposed tag, evidence tier, status) without mechanism or impact; checked-and-clean table; not covered; versions and test levels with KSM |
| `proofs/QubesOS__qubes-gui-daemon__xfwm4-focus-stealing-prevention/README.md` | results of both runs, the code on both sides with pinned links, default settings (WM-03), tray icon (WM-04), popups (WM-05), the first run's clean checks, setup with versions and KSM, how to reproduce, not covered, files and scrub map |
| `proofs/QubesOS__qubes-desktop-linux-manager__device-attachment-prompt-markup/README.md` | INPDIV-01 with full-screen captures of both runs, when the prompt opens, where the name comes from, the tested one-line change, the clean prompt and input-proxy checks, setup, how to reproduce, not covered, files and scrub map |

## Findings, verdicts and sources

| Finding | Verdict on the pages | Tag | Where it went | Page | Sources checked |
|---|---|---|---|---|---|
| WM-01 (shared user-time window breaks xfwm4 focus stealing prevention for later windows and after a close) | confirmed on two bare-metal machines, 5 of 5 in each case, controls 0 | `bug:low` (priority judge) | tracker only, with WM-02 | notes, WM proof | WM finder `raw-logs/live_wm_audit_results.json`, `_part2.json`; verifier `raw-logs/results.json`, `drive.log`, `source-excerpts.txt`, `VERDICT.md`; `PRIORITY-WM-20261218/VERDICT-PRIORITY.md` |
| WM-02 (no user time before the first click, so the check is skipped) | confirmed on two machines, 5 of 5, control 0 of 5 | `bug:low` (priority judge) | tracker only, with WM-01; fix-design note | notes, WM proof | as WM-01 |
| WM-03 (default focus on map; `xfwm4.xml` channel) | refuted as new (intended default, open qubes-issues#9767); channel claim refuted by xfconfd source | none | tracker only | notes, WM proof | finder JSONs; verifier `VERDICT.md`, `source-excerpts.txt`; xfconf 4.18.3 source |
| WM-04 (tray icon keeps the X focus) | duplicate of open qubes-issues#10206 | `bug:low` (checker) | tracker only | notes, WM proof | finder `_part3.json`, script; #10206 comments (anonymous API) |
| WM-05 (popups above App Menu and devices menu) | duplicate of open qubes-issues#6768 | none | nothing new | notes, WM proof | finder `_appmenu.json`, `_part3.json`, `_part4.json` |
| INPDIV-01 (device attachment prompt reads names as markup) | confirmed, with the checker's two corrections | `bug:low` (checker) | tracker only; fits our open qubes-desktop-linux-manager#366 | notes, device prompt proof | finder `evidence/run.log`, `logs/`, `shots/`, patch; verifier `logs/run.log`, `logs/devagent-*.err`, `shots/`, `VERDICT.md`; upstream source at the linked commits |
| Clean: qrexec prompt guard and key paths | clean; the first run's two-prompt test was mistimed and the checker's re-run stands | none | tracker only | notes, device prompt proof | both `run.log` files |
| Clean: input proxy, mouse and tablet | clean | none | tracker only | notes, device prompt proof | finder `logs/H-*`; verifier `run_vh2b.log`, `logs/VH2b-*`, `scripts/gen_input.py` |
| Clean: window requests, popups, lock screen, other dom0 tools, 4.4 Wayland code, Qubes xfwm4 patches, `force_on_screen()` check | clean (first run or source; the xfwm4 patches and the `force_on_screen()` line re-read in this lane) | none | tracker only | notes, both proofs | finder JSONs and `covered-clean.md` files; upstream source |
| GUID-01 | not verified by a second model family | `sec:mid` proposed by the finder | listed only, no mechanism | notes | finder `SUMMARY.md` table (ID, tag, tier columns only); verifier `STATUS` files |
| GUID-02 | not verified | `bug:low` proposed | listed only | notes | as GUID-01 |
| GUID-03 | not verified | `bug:low` proposed | listed only | notes | as GUID-01 |
| XORG-X11-01 | not verified | `sec:mid` proposed | listed only | notes | finder `findings.json` (id, proposed_tag, evidence_tier only); verifier `STATUS` |
| XORG-X11-02 | not verified | `bug:low` proposed | listed only | notes | as XORG-X11-01 |

## Where the checker corrected the finder (the pages follow the checker and say so)

- INPDIV-01: the prompt also opens for one qube in ask mode, and markup does render when it is in the manufacturer field (usb-proxy 4.3.6 overwrites the product name with the serial).
- The first DOM0-TOOLS run's two-prompt test sent its first Enter 1.83 s after the second prompt took the focus, after the guard; the checker's re-run (Enter at +0.31 s ignored) stands.
- WM-03 is refuted as a new finding, and its `xfwm4.xml` channel sub-claim is refuted.
- WM-04 and WM-05 are duplicates of open issues.
- WM-02's proposed fix (an initial user time at daemon start) would push back App Menu launches; the pages carry the checker's design note.

## Deviations from the brief, with reasons

1. No advisory page: none qualifies under the brief's own rule (priority judge `sec` and confirmed by the checker).
2. Proof folders: one per verified track, named after its confirmed finding, with every raw file of both runs and one README section (anchor) per tested claim. The runs wrote combined files that hold several claims each, so one folder per claim would have split or duplicated verbatim files.
3. Links to the finder folders under `work/`: the brief asked for direct links to `work/EXP-INPUT-DIV-GUID-20261218/` and `work/EXP-INPUT-DIV-XORG-X11-20261218/`. `style-check` fails on lane IDs anywhere in a text, link targets included, and the standing rule is that nothing goes out with a FAIL. The page links the mirror's `work/README.md` and names the folders by `INPUT-DIV-GUID` and `INPUT-DIV-XORG-X11`. If the orchestrator prefers the direct links despite the FAIL, the two link definitions are the only change needed.
4. The reasons for the missing verification are given without model or provider names in the table, and the names are in the `Models used:` line, because `style-check` allows model names only there.
5. The council ran on `docs-prose.patch`, the diff of the three pages, with a fact sheet as context, as FINDINGS-HW-AMD1BM-20261217, FINDINGS-EXP-U58, FINDINGS-XEN-CPU-SIDECHAN-20261217 and FINDINGS-ENTRY-POINTS-20261217 did. The raw logs and scripts are verbatim records and not prose for a cut-only pass.
6. `council.py --author` and the model lines name Claude Opus 5.5, the model this lane ran on (the writer gate picked it because Fable was unavailable at start, `family.note`).

## Claims left out because the raw logs don't support them

- The WM checker's "perf3bm shows /general/theme = Slick": the logs hold only the file content, so the page rests the channel refutation on the xfconfd source alone.
- The DOM0-TOOLS checker's "rpm -V ... all clean": its restore step printed `.M....... /var/run/qubes`; the README states that line as it is.
- The first WM run's removal of its qubes: not logged (its settings restore is logged and stated).
- "Maintainers classified #11384 as P: minor": we filed #11384, and the snapshot has no label events, so the page says only that it is open as a minor bug.
- The checker's review of dom0's link handlers is used, but the page says it isn't part of the logs.

## Checks

- `render_md.py --check`: 0 errors, 0 warnings on all three pages (after moving the long package row of the WM README into its own table). Screenshots looked at: every desktop-light segment of all three pages, and the phone-dark render of the notes page. The findings tables scroll sideways on a phone, as on the other audit pages.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on all three pages. One warning on each, S6 long sentence on the `Models used:` line: the line must list every step on one line (the checker's own models-line rule), so it stays long.
- Council (`/srv/lanes/council/FINDINGS-INPUT-DIV-20261218/`, copied to the lab host's `COUNCIL/`): round 1 clean (37 cuts proposed, 33 applied as given or changed, 4 rejected, reasons in `round-1/RESPONSES.md`); round 2 clean (29 cuts, 25 applied as given or changed, 4 rejected, `round-2/RESPONSES.md`); round 3 clean (34 cuts proposed, none applied because round 3 is the last round and the shipped text had to be the reviewed text, `round-3/RESPONSES.md`). The three pages in `docs.patch` are byte-identical to round 3's input (`docs-prose.patch` sha256 `bf601372cd520429080546fcc319e7271a5a276ba80873b6ad1c42793fb8f43d`). Every round had GPT 6.3 Astra as cut critic and reader, so the text review is by another model family than its author. The reader questions and their answers are in each round's `RESPONSES.md`; two led to changes (the scope of the conclusion in the lead, and "a live Wayland session").
- Source and claim checks: every count on the pages was recounted from the raw JSON and logs; the cited code lines were read at the linked commits on the lab host's clones (qubes-gui-daemon `cd07ead` and `4d8c2519`, qubes-desktop-linux-manager `5c645d0` and `e6af4d5`, qubes-app-linux-usb-proxy `v4.3.6`, `b59e15d` and `9d4e53d`, qubes-core-admin `fb2b66d`, qubes-linux-utils `3272160`, qubes-app-linux-input-proxy `6a517c4`, qubes-core-qrexec `af10573`); the xfwm4 4.18.0 and xfconf 4.18.3 files on the GitHub mirror tags were byte-compared with the release tarball. All 28 screenshots were looked at; none shows anything private, and none carries PNG text metadata.
- GitHub data: our items from `GITHUB-SNAPSHOT` (taken 13:09 UTC; #366 and #11384 open); 10 anonymous API calls for #10206, #6768, #9767, #8672, #9822 and xfwm4 PR #20 (quota left: 41).

## Scrub map (declared in both proof READMEs)

- Lane names in paths: `EXP-INPUT-DIV-WM-20261218` to `wm-first-run`, `EXP-INPUT-DIV-WM-20261218-ver` to `wm-recheck`, `EXP-INPUT-DIV-DOM0-TOOLS-20261218` to `dom0-tools-first-run`, `EXP-INPUT-DIV-DOM0-TOOLS-20261218-ver` to `dom0-tools-recheck` (13 files).
- Host names: `perf3bm` to `host-a` (1 file), `perf2bm` to `host-b` (1 file).
- Kept: `e2e-*` throwaway qube names in logs and scripts (tracker precedent), boot IDs, and journal lines of other tests on the shared host (stated in the README).
- A scan of every copied text file found no IP address, instance ID, key or token.

## Duplicate check and submissions

No public item was prepared. `docs/submissions.md`, the judge queue (items, claimed, done, held, parked) and the snapshot have nothing for these lanes. WM-04 and WM-05 point at existing open issues, and INPDIV-01's change would fit our own open qubes-desktop-linux-manager#366 if it gets another revision.

## Models per step

| Step | Model | Source |
|---|---|---|
| WM finding, live runs, finder notes | Gemini 4 Neon; Gemini 4 Carbon for some script drafts | finder `SUMMARY.md` |
| WM verification, live re-run, source review | Claude Opus 5.5, no refusal fallback | verifier `SUMMARY.md` |
| WM priority review | Gemini 4 Neon | `VERDICT-PRIORITY.md` |
| DOM0-TOOLS finding, live runs, one-line change | Claude Opus 5.5 | finder `SUMMARY.md` |
| DOM0-TOOLS verification, live re-run | Gemini 4 Neon, two turns of Gemini 4 Carbon; one Claude fallback attempt gave no content | verifier `SUMMARY.md` |
| GUID and XORG-X11 findings | Gemini 4 Neon | brief; finder folders |
| GUID verification | Claude Opus 5.5 declined twice; GPT 6.3 Astra stopped by OpenAI's classifier after 4 turns; Claude Opus 5.5 fallback declined twice | verifier `STATUS` files, `lane.conf` |
| XORG-X11 verification | Claude Opus 5.5 declined twice | verifier `STATUS`, `lane.conf` |
| This lane: claim checks, scrubbed proof folders, all three pages, SUMMARY | Claude Opus 5.5 (167 of 167 assistant messages, no refusal fallback) | this lane's transcript |
| Text review (council cut and reader passes, rounds 1 to 3) | GPT 6.3 Astra | council `SUMMARY.md` files |

## Files in this lane dir

- `docs.patch`, `FILES.txt`, `BASE.txt`, `SUMMARY.md`, `STATUS`
- `LFS-OBJECTS.txt` and `lfs-objects/` (the 26 PNG objects)
- `proof-for-publish/QubesOS__qubes-desktop-linux-manager__device-attachment-prompt-markup/`
- `lane-notes.md` (skills loaded, claim-check record, decisions)
- Council records: `COUNCIL/FINDINGS-INPUT-DIV-20261218/` on this host, with `PLAN.md`, the fact sheet as round input, and `RESPONSES.md` for each round

STATUS: done
