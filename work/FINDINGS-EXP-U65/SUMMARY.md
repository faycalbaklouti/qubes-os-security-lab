# FINDINGS-EXP-U65: the EXP-U65 audit (KDE Plasma in dom0) in the public tracker

The EXP-U65 audit tested KDE Plasma 6.4.4 in dom0 with qube windows: the qrexec prompt, title bars and titles, stacking, the lock screen, notifications and the clipboard. It is written up in `docs.patch`: one advisory (90, MEDIUM, opt-in), one audit notes page, and one proof folder. The proof folder holds the finder's raw logs, scripts and screenshots, the verifier's diagnostics under `recheck/`, and a README written in this lane. Nothing was queued, because the security finding is a case of the open feature request QubesOS/qubes-issues#6768.

## Deliverable

- `docs.patch`: `git diff` of the tracker clone against `BASE.txt` (`185912bd0b34f5d893ecdffd9009e64bbeef5794`, the lab tracker head at 18:21 UTC on 16 December), with the new files added by `git add -N`. It holds 412 new files and 24643 added lines, and it changes no existing file. `FILES.txt` lists the files.
- The 31 PNG and WebM files are Git LFS files, so `docs.patch` carries their pointers. The objects are in `lfs-objects/<aa>/<bb>/<sha256>`, listed with hash, size and path in `LFS-OBJECTS.txt`: 30 objects for 31 paths, because the two keep-above screenshots are byte-identical (the qube's keep-above request changed nothing on screen).
- `proof-for-publish/QubesOS__qubes-desktop-linux-kde__kde-plasma-dom0-checks/`: the proof folder in full, with the real PNG and WebM files. The advisory and the audit notes link it as `../../proofs/<name>/README.md`, so the publisher's step for linked proofs publishes it before it applies the patch, as for FINDINGS-EXP-U58.
- Test apply: `git apply --check` and then `git apply` of `docs.patch` on a fresh worktree at `BASE.txt` succeeded (re-run after the last change).
- Advisory number: 90 was free on the lab tracker at 18:21 UTC, and no other lane's `FILES.txt` claims 90 or higher. If another lane takes 90 first, rename the file and the two links to it (audit notes, proof README).

## Pages

| Page | Content |
|---|---|
| `advisories/02-outside-threat-model-worth-fixing/90-MEDIUM-OPTIN-kde-plasma-dom0-qube-popup-hides-focused-qrexec-prompt.md` | security grounds, classification, impact with the shipped rules that have `default_target=`, the run table, "Am I affected?", three workarounds, verify commands, fix state, a code table with pinned links, what was not tested |
| `docs/audits/exp-u65-2026-12-15.md` | findings table with verdicts and tags, the second run's corrections, the clean checks, what was not covered, versions and test levels with KSM |
| `proofs/QubesOS__qubes-desktop-linux-kde__kde-plasma-dom0-checks/README.md` | the prompt results with run IDs, setup with versions and KSM, how to reproduce at a high level, one section per check, the second run's files, the folder map and the scrub map |

## Findings, verdicts and sources

Where the verifier corrected the finder, the pages follow the verifier and say so (audit notes, "Corrections from the second run").

| Finding | Verdict on the pages | Tag | Where it went | Sources |
|---|---|---|---|---|
| EXP-U65-01: a qube's override-redirect popup covers a qrexec prompt that KWin has focused, and Enter approves the call through `default_target=` | confirmed: 10 of 10 hidden approvals when KWin focused the prompt (f01-f03, f07-f08, c01-c05), 0 of 5 otherwise (n01-n05), controls as listed; verifier confirmed it, widened the trigger and raised it to `sec:mid` | `sec:mid` | advisory 90; design question in open QubesOS/qubes-issues#6768 | `EXP-U65/proof-for-publish/.../logs/prompt-trials/*/` (`result.json`, `vault.txt`, `journal.txt`), `logs/prompt-cover-gap.txt`, `logs/prompt-draw-times.txt`, `media/prompt-*`; `EXP-U65-ver/verdicts.json`, `logs/benign_diagnostics.json`, `logs/diagnostics/gtk_wire_fsp.json` |
| The task manager groups the windows of all qubes under one `qubes-guid` entry | observed, no security impact | none | tracker only; related to QubesOS/qubes-issues#375 (closed) and #6662 (open) | `media/kde-task-manager-groups-qube-windows.png` |
| A paste refused by the clipboard policy shows no notice | observed, no security impact | none | tracker only | `logs/clipboard.log`, `media/clipboard-3-paste-denied-by-policy.png` |
| KWin draws an unfocused prompt 0.12 to 1.16 s after it maps (8 runs) | observed, no security impact | none | tracker only | `logs/prompt-draw-times.txt` |
| Clean: title bar on KWin (0 qube pixels in the title bar in 5 of 5 runs, though the daemon entered the #193 state in 5 of 5), fake and bidi titles, keep-above and fullscreen requests, lock screen (160 frames, keys to the password field), qube notifications, clipboard | confirmed by the first run's checks and the second run's audit and diagnostics | none | audit notes and proof README | `logs/193-kwin.log`, `logs/titles-*.log`, `logs/keep-above-and-fullscreen.log`, `logs/lock-run-1.txt`, `logs/lock-run-2.txt`, `logs/clipboard.log`, `media/*`; `EXP-U65-ver/logs/benign_diagnostics.json` |

## Where the verifier corrected the finder

1. Tag `sec:low` raised to `sec:mid`.
2. Trigger widened: a prompt that follows a denied prompt should get the focus too (GTK3 test windows: Escape, Cancel and the close button update the X11 user time like OK). Not run with real prompts, and the pages say so.
3. A popup mapped before the prompt stays above it (test windows), so the one frame of the prompt seen in 3 of 10 approved runs need not appear.
4. Shipped rules with `default_target=`: the `sys-usb` mouse rule and three Whonix rules, which the finder didn't name.
5. Workaround: KWin focus stealing prevention High blocked focus in 4 of 4 test-window cases and Medium didn't. Untested with the real prompt, and the pages say so.
6. Title bar: the finder's "probably a wrapper window" replaced by the X11 window tree that shows it.

## Corrections from the raw logs and sources

1. The shipped-rule claims (line 1 of `50-config-input.policy`, lines 35, 40 and 45 of `80-whonix.policy`) were in the verifier's summary only, with no raw log. This lane checked them in upstream source and links there: `qvm/sys-usb.sls` at qubes-mgmt-salt-dom0-virtual-machines v4.3.19 (`823040c3`, lines 99-121; the mouse action defaults to `ask`, which writes `ask default_target=dom0`) and `qubes-rpc-policy/80-whonix.policy` at qubes-core-admin-addon-whonix v4.3.7 (`a844012a`, lines 35, 40, 45).
2. The finder's README said that menus and tooltips "break" with `gui-override-redirect disabled`. No log shows it, so the pages say they may misbehave and that the runs didn't check them.
3. The finder's notes listed KDE's five-minute idle lock as a note. No raw log in either lane shows it, so it is not published.
4. The finder's README linked an Xfce proof folder that doesn't exist in the tracker (the EXP-U50 write-up was never published). The pages name the Xfce work only as "a separate audit", without a link.
5. The verifier has two `benign_diagnostics.json` files that differ: the copy under `diagnostics/` is an earlier, cut-off version. Both are kept as raw files, and the README points to the complete one.

## Decisions

1. One proof folder, under the finder's name, with the verifier's files in `recheck/`.
2. Folder `02`, MEDIUM, `OPTIN` in the name: KDE in dom0 is opt-in, not the default Xfce, so the item doesn't meet the folder `01` bar for common installations; the tag follows the verifier.
3. The scripts are published as they ran, including the test client source, as the brief asks. The pages describe reproduction at a high level and leave out the client command line that the finder's README gave.
4. Not published: the finder's and verifier's summaries, `findings.json`, `covered-clean.md`, the finding report, `verdicts.json` and `writer-addendum-EXP-U65-01.md` (Gemini-written). They are internal records, checked against the raw logs and rewritten. Also left out: `prep_u65ver.sh`, a host-side script that only set up SSH access to the verifier's lab.
5. Scrub map, declared in the proof README: `/root/completion-20261212/` became `/root/audit/` and `EXP-U65-ver` became `EXP-U65-recheck` in 50 files; `/srv/lanes/EXP-U65/`, `/srv/e2e/u65/` and `/srv/e2e/` became `<lane-dir>/`, `<lab-dir>/` and `<lab-root>/`. Scans found no IP address (only package versions), instance ID, host alias or machine ID, and the PNG and WebM metadata carry no paths. `EXP-U65` and `u65` stay: they are the public audit name used in the tracker.
6. No existing page was edited. Advisory 08 in folder `01` (#193 under Xfce) could link the KWin result; that is left to the documentation lanes, like the index pages.

## Submissions and duplicates

- EXP-U65-01: a new issue would be a duplicate of https://github.com/QubesOS/qubes-issues/issues/6768 (open feature request "Forbid qube windows from overlaying trusted menus"). Nothing of ours is on that thread in `docs/submissions.md` or the judge queue. The EXP-U50 lane's drafted comment for #6768 is held, and the KDE facts could join it when that lane resumes.
- The three observations are non-security and stay in the tracker.
- Judge queue items created: none.

## Checks

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 FAIL on all three pages. The advisory and the audit notes have no WARN. The README has one WARN (W11, identifier density) on the scrub-map sentence, which has to name the three path placeholders so that readers can map them.
- `render_md.py --check`: 0 errors and 0 warnings on all three pages (links, anchors, alt text, tables).
- Council: three prose rounds on `docs.patch`, with GPT 6.3 Astra as critic and reader, each clean with 0 open reader points. After round 1, the critic's cuts were taken except two that removed required wording: that the second run stands where the runs differ, and the heading "What was audited, and how" that sibling pages use. The round 1 reader's questions led to four clarifications: what the second run confirmed, which workarounds were tested with the real prompt, allowed versus denied first prompts, and hidden versus visible approvals. The round 2 reader's two questions led to "of the window types tested" in the advisory and to the approvals in the README table. Round 3 ran on the final patch (sha256 `99e1792a28acf0de...`) and was clean. The council files are in `COUNCIL/FINDINGS-EXP-U65/round-1` to `round-3` in the runs folder on the lab host.
- Publish safety: the publisher's scrub map (`ops/tools/publish_proof.py`, 12 patterns) matches nothing in the proof folder, so the published copies stay identical to the patch. `proof-for-publish/` on the lab host is byte-identical to the patch's files (410 files compared by sha256).

## Models per step

Taken from the transcripts (model of each assistant message), not from lane configuration.

| Step | Model |
|---|---|
| Finding and live tests (EXP-U65) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 240 assistant messages per the verifier's transcript count) |
| Verification (EXP-U65-ver) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) primary and Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`, high) as fallback; Claude Opus 5.5 declined one turn with no tool calls, and Carbon stopped on the occlusion script, which was replaced by property diagnostics |
| This lane, attempts 1 and 2 (reading and planning, no page text) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 93 and 153 messages) |
| This lane, session 3: state checks | Claude Fable 5.1 (`anthropic/claude-fable-5-1`, 27 messages, no page text) and Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 96 messages), both stopped by provider refusals |
| This lane, session 3: fact checks, scrub, all page text, README, this summary | Claude Opus 5.5 through `ai-gateway-anthropic/claude-opus-5-5` (the refusal-fallback route) |
| Council critic and reader, rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |

The pages end with "Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5" plus the text reviewer. No published text was written by a Gemini model; the verifier's JSON logs and diagnostic scripts are published as evidence.

## Cleanup

The tracker clone `/srv/lanes/FINDINGS-EXP-U65/tracker` and the source checkouts under `tmp/src-check` were deleted at the end. No VM, lab or job was started by this lane.
