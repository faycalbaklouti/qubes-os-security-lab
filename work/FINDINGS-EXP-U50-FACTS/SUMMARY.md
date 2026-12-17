# FINDINGS-EXP-U50-FACTS: the EXP-U50 audit in the public tracker

The EXP-U50 audit (the qrexec ask prompt, i3 and AwesomeWM in dom0, and a VNC interface qube, 14 December) is written up for the tracker in `docs.patch`: an advisory for the security finding and an audit notes page. Both pages were written from facts only: the verifier's verdicts, the finder's and verifier's summaries and fact lists, the #6768 proof README, the published tracker pages, and upstream source. No raw log, test script, capture, crash input or finder report was opened, and no turn was declined. Nothing was pushed, posted or queued. The prose council's last round (3 of 3) is clean.

## Deliverable

- `docs.patch`: two new files, no existing file changed, built with `git add -N` and `git diff` like FINDINGS-EXP-U58. `FILES.txt` lists them, and `BASE.txt` holds the tracker head the final `git apply --check` passed on (`73055c0256e9fb3bf72dcff433bea960d6bf0691`, 17 December about 02:13 UTC; it also passed on `59175e0a` earlier).
- `proof-for-publish/QubesOS__qubes-issues__6768-prompt-under-qube-popup/`: a byte-identical copy of the folder that the #6768 comment item publishes (`EXP-U50-01-FABLE-R6/proof-for-publish/`, queued by lane SG-EXP-U50-01 at 01:36 UTC after its council round 6 came back clean). All 202 files match that lane's `proof-manifest.sha256`, `diff -r` against the source is empty, the README sha256 is `c12fa025fc1c8a038c103b16237450056d886316bfc00d4b9ba009fd53822c7f`, and `git check-ignore` finds no path the tracker's `.gitignore` excludes. The advisory and the notes page link it, so `docs_publish.py` publishes it before the pages if the comment's judge hasn't yet. If it is already in the tracker when the patch is applied, the publisher should check that its README hash is still `c12fa025`.
- Not in this lane: the finder's three proof folders and the second check's logs. They need lab names scrubbed and one folder renamed, which means opening raw records; this brief forbids that. The notes page says once, in plain words, that those records aren't published, and gives their results without numbers.

## Pages

| Page | Content |
|---|---|
| `advisories/02-outside-threat-model-worth-fixing/91-MEDIUM-qube-popup-hides-focused-qrexec-prompt.md` | Xfce in dom0: a qube's popup hides the focused qrexec prompt and Enter approves the preselected target. Security grounds first; classification, affected versions, proof, fix and upstream state; the rules that preselect a target (sys-usb input rules, Whonix, Qubes Global Config, the device attachment prompt) with permalinks; the trial table of the published proof; "Am I affected?", workaround, verify, fix state (qubes-issues#6768), technical details and what wasn't tested. Only published evidence and source reading count as shown; the audit's other runs are named as unpublished. |
| `docs/audits/exp-u50-2026-12-14.md` | Audit notes in the layout of exp-u58 and exp-u65: findings table with verdicts and tags, the lock-screen bug (`bug:low`, upstream FreeBSD bug 277351 and xfwm4 issue 715), what the second check changed (tag, affected rules, why open qubes-gui-daemon#193 and #201 don't fix it), the clean checks, what wasn't covered, versions and test levels. |

## Findings, verdicts and sources

| Finding | On the pages | Tag | Where | Sources |
|---|---|---|---|---|
| EXP-U50-01: a qube's override-redirect popup hides the focused qrexec prompt; Enter approves an `ask` rule with `default_target=` | confirmed; shown with the published proof (run 2: 10 of 10; run 1: 10 copies approved, 8 measured) and source reading; the audit's i3, AwesomeWM, interface qube and Whonix `qubes.OpenURL` runs stated as unpublished, without counts | `sec:mid` (finder `sec:low`, verifier `sec:mid`, advisory 90 `sec:mid`) | advisory 91, folder 02 MEDIUM; design question qubes-issues#6768 | EXP-U50 SUMMARY.md, findings.json, covered-clean.md; EXP-U50-ver SUMMARY.md, verdicts.json, writer brief; #6768 proof README; upstream source |
| EXP-U50-02: the Xfce lock screen isn't drawn after xfwm4 restarts while locked | confirmed, effect stated (desktop visible, input stays with the locker); `bug:low` because no qube or person at the locked screen is known to be able to restart xfwm4 | `bug:low` | notes page only (non-security) | findings.json, EXP-U50-ver SUMMARY.md; FreeBSD bug 277351 and xfwm4 issue 715 read live |
| Clean checks and known items | prompt guard, other window types, clicks and typing, rules without a default target, titles, the #193 sequence, colours, interface qube crash, clipboard, lock screen, window manager crash | - | notes page | covered-clean.md, EXP-U50 SUMMARY.md; the stale-frame-extents abort links its published proof |

## Corrections and checks against the sources

1. The #6768 comment isn't posted, though the brief calls it posted. The live thread (17 December, anonymous API) has 10 comments and none of ours; the last is by ben-grande on 6 February 2026. Lane SG-EXP-U50-01 queued the comment at 01:36 UTC. The pages don't mention it.
2. The #6768 proof folder wasn't published either (GitHub contents API: 404). The lab copy in `EXP-U50-01-FABLE/proof-for-publish/` had lost its 99 log and PNG files; the complete copy is the one rebuilt in `EXP-U50-01-FABLE-R6`, which this lane copied.
3. The verifier's keyboard rule: the sys-usb Salt state writes `qubes.InputKeyboard ... ask default_target=dom0` when the keyboard action is `ask`; the `@adminvm` form comes from Qubes Global Config (`RuleTargetedAdminVM`, used for `qubes.InputKeyboard`, `InputMouse` and `InputTablet`). Both are on the advisory with permalinks.
4. Code claims checked in the upstream clones at main on 17 December: `FocusStealingHelper` restarts its one-second wait only on focus changes; `set_keep_above(True)`; `handle_map()` raises each new popup unless `should_keep_on_top()` finds a screen locker by name; `validate_override_redirect()` returns 0 when popups are disabled; the sys-usb Salt state lines 99 to 121; the three Whonix rules; Global Config's `RuleTargetedAdminVM`; the device attachment prompt's single-target preselection in qubes-core-admin `utils.py` lines 234 to 241.
5. Left out because the sources disagree or have no public record: per-desktop run counts (20 in the finder's and verifier's notes, 23 in the stranded lane's unreviewed re-read), the guard's measured timings, popup sizes and stack indexes, frame counts and brightness values.
6. Terminology: "interface qube" instead of "GUI domain", as the Qubes glossary has it (read 17 December).

## Council

| Round | Kind | Critic | Result | Responses |
|---|---|---|---|---|
| 1 | plan (`PLAN.md`, context `FACTS.md`) | GPT 6.3 Astra | blocking: 3 points, all accepted (advisory claims only published evidence; the proof copy is the reviewed, queued one; the lock-screen bug states its effect) | `round-1/RESPONSES.md` |
| 2 | prose (`docs.patch`) | GPT 6.3 Astra, cut pass and reader | clean: 19 cuts taken, 2 restored (the "Live" evidence tier; the sentence explaining the popups-disabled approvals), 5 skimmable sentences deleted, 2 kept (boundary ground, KSM reason); the grounds now say the 10 of 10 comes from the virtual machine run, and the classification row says which shipped rules have no published run | `round-2/RESPONSES.md` |
| 3 | prose (`docs.patch`) | GPT 6.3 Astra, cut pass and reader | clean: 24 cuts taken, 1 repaired (a sentence left without its subject), 2 skimmable sentences deleted, 2 kept (boundary ground, KSM reason); "below this tracker's QSB bar" added to the classification row for the reader's question about folder 02, and one leftover "#193 sequence" reworded | `round-3/RESPONSES.md` |

The records are in `/srv/lanes/council/FINDINGS-EXP-U50-FACTS/` on aws2 and `COUNCIL/FINDINGS-EXP-U50-FACTS/` on the lab host.

## Mechanical checks (final text)

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on both pages. One warning on each, S6 on the `Models used:` line, kept: the line is the required model disclosure, and the round-2 reader also left it in place. Earlier warnings, all fixed: KSM outside a timing claim (FAIL, removed from the advisory), S6 long sentences, a semicolon, a W12 possessive chain, a first sentence naming code, and table rows over 400 characters.
- `render_md.py --check` against a tree with every linked tracker file and the proof README: 0 errors and 0 warnings on both pages (links, anchors, tables). Screenshots at 1280 and 390 px, light and dark, looked at (see below).
- `git apply --check` of `docs.patch` on the tracker checkout at `BASE.txt`: passes; neither path exists there, and advisory number 91 is free.
- `docs_publish.py` authorship check (the tracker's `ops/tools/gemini_text_check.py`, run on this host): `OK` for `docs.patch` and for the proof README. No Gemini or GPT model answered any turn in this lane.
- Visual check of the `render_md.py` screenshots: both pages at 1280 px in light and dark, and the advisory at 390 px. Headings, tables, code blocks and links render as intended; at phone width the three-column tables scroll sideways, as GitHub shows wide tables there.

## Model record

| Step | Model |
|---|---|
| First reads (lane rules, layout, fact files) | Claude Fable 5.1: 25 assistant messages on `anthropic/claude-fable-5-1`, 5 on `ai-gateway-anthropic/claude-fable-5-1`; both routes then failed with an HTTP 404 access error (a hard error, not a refusal) |
| Everything after: fact checks, source reading, plan, both pages, all responses, patch, checks, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 341 assistant messages) |
| Council critics | GPT 6.3 Astra (rounds 1 to 3) |
| Facts the pages report | finding and audit tests: Claude Opus 5.5 (EXP-U50); second check: Gemini 4 Neon and Gemini 4 Carbon (EXP-U50-ver); the proof's runs: Claude Opus 5.5 and GPT 6.3 Astra (per its README) |

No Gemini or GPT model wrote any text of the pages. The `Models used:` line on each page names these steps.

## Follow-ups for the orchestrator

1. The finder's proof folders (`QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup`, `xfce__xfce4-screensaver__lock-not-drawn-after-xfwm4-restart`, `QubesOS__gui-domain__vnc-gui-domain-checks`) and the verifier's arm logs need a lane that may open raw records: scrub lab qube names, rename the folder that names a non-existent repository, and check whether the 16 December bulk copy stripped their logs and PNGs, as it did for the #6768 folder. Once they are published, the notes page can link them and give their numbers.
2. The front page, `advisories/02-outside-threat-model-worth-fixing/README.md` and `WORKAROUNDS.md` don't list advisory 91 yet; the DOCS lanes own those pages.
3. When the #6768 comment is posted, the notes page and the advisory can say so in their upstream rows; today they only point to the issue.
