# DOCS-PROOFS-07: rewrite of 26 proof pages

STATUS: see `STATUS` (written last).

The 26 proof READMEs listed in `FILES.txt` were rewritten for clearer prose and a clearer rendered page. Each page leads with what was shown, where it ran and where the raw logs are. It then gives Result, How it was run, Environment, Files and Not covered where the page has that material. Every fenced block of a base page is byte-identical in the new page. No file was renamed, moved or deleted, and no table scrolls sideways at 390 px. The change is one patch, `docs.patch`, made with `git diff` against the base commit in `BASE.txt`.

## For the publisher

- Base commit: `dc221b980162c92b1720940f0d8a458684624e33`, the tracker head on the lab host at 15 December 2026 13:14 UTC. The 26 pages are byte-identical in the earlier bases `57913c40`, `d0a473e9` and `111b0fc5`. `git apply --cached --check docs.patch` succeeds on the base tree.
- `docs.patch` touches only the 26 README files: 26 files changed, 1769 insertions(+), 662 deletions(-). It is byte-identical to the artifact that the final council round reviewed.
- `renders/<page>/` holds the desktop light screenshot before and after, and the phone light screenshot after. Page 11369 is taller than 16,000 px on a phone, so its phone tiles are there as well. The before screenshots of the two base pages that embed images (trayicon-bounded-pixmap-xfce and xfce4-screensaver-popups) were rendered with the real PNGs, because this clone holds only LFS pointers.
- `checks/` holds the preservation script (`guard.py`), the per-page exception lists it reads (`exceptions/*.tsv`), the page check (`checkpage.sh`) and the table measurement (`measure_tables.py`).
- No page has a `<details>` fold, so the closed and open renders show the same content.

## Changes per page

| Page | What changed |
|---|---|
| gui-daemon 191 | Title states the result. Lead on what breaks, where it ran and why it isn't a security issue. One short table per case. Sections for the steps, environment, files and limits. |
| gui-daemon 193 | Lead with the security grounds. Result table, a captioned before/after screenshot pair, the harness, environment, files and limits. The trial description now matches the log: the first trial ran three resizes, the other four repeated the 600x450 case. |
| gui-daemon 195 | Per-case tables for the dom0 install and the enforcing qube, the quoted `sesearch` lines, and the observation outside the PR diff. |
| gui-daemon 196 | Lead states the condition that the test set up (no work-area entry for the current desktop). Result per build, a captioned screenshot pair, the normal-use check, the steps. Links the 11356 record. |
| gui-daemon 197 | Lead on the interrupt counts, the count table, the steps. Says that the PR build, based on `main`, took 113 key-press interrupts against 1060 with unmodified `main`. |
| gui-daemon 198 | Lead with the security grounds. Title: "with the PR, a microphone detach took milliseconds instead of about 8 seconds in every run". The lead gives 2 to 30 ms for the four backport runs; the earlier run with 33 ms keeps its own section. |
| gui-daemon 199 | Per-component result tables, a captioned screenshot pair, the normal-use check. |
| gui-daemon 200 | Title states both results. Two per-case tables, the normal-use check, and the quote "a resource and stability fix only". The log patterns became direct links to the eight files. |
| mapnotify-map-info | Lead on the 4 unset bytes, with the daemon as the subject. "No pull request had been opened when checked on 15 December 2026", with the advisory that gives the reason. |
| trayicon-bounded-pixmap-xfce | Lead, what the patch changes, per-state tables, timing tables split into "Time on this machine" and "Pixmap on Xvfb", the captioned screenshots, the reasoning on `is_docked`. The 312x speedup now sits with the pass-1 figure. |
| trayicon-bounded-pixmap | Lead on the two runs, per-case tables, the pixel check, environment per run. |
| window-dump-grant-cap | Lead separates what was measured from what is only calculated. The container check now describes the logged order (the 1920x1080 window first, then three dumps) and explains 67,561 as 2,025 + 65,536. The live excerpt carries the BEFORE and AFTER lines of its log. |
| xfce4-screensaver-popups | Title in the common form, now `qubes-gui-daemon#201`. Lead with the GUI daemon as the subject, why the guard fails, the fix, the frame-count table and the captioned screenshot pair. |
| qubes-issues 10621 | Lead names who refuses the file (the file-tree check in the qube). Result table, captioned screenshot pair, other entry points, normal use, patch, environment, files. |
| qubes-issues 10936 | Result table, captioned screenshot pair, the command, the patch, every log linked, including both GUI logs. |
| qubes-issues 11050-xss-lock-sleep | Title in the common form. The lead says this run tested locking on sleep, not unlocking, which is what a maintainer said the issue is about. |
| qubes-issues 11348 | Lead links the main log and the disk check. Step table, the qrexec path that wasn't tested. |
| qubes-issues 11350 | Lead with the security grounds, the local test repository named as the stand-in for a mirror. Both pull requests linked. Each step of the test sequence says whether it runs in the template or in dom0. |
| qubes-issues 11352 | Current-state prose with one sentence that keeps the retraction visible. Two records in separate sections. Both records now say that the packet counts during the restarts depend on the timing of the probes. |
| qubes-issues 11354 | Per-case tables, the key-line block kept as it was, the steps, the hypervisors under test, and the link to the QubesOS/qubes-vmm-xen#226 record. |
| qubes-issues 11356 | One result table, a captioned screenshot pair whose alt texts describe the screen only, the steps, a link to the #196 record. |
| qubes-issues 11369-xen-mitigations | Lead with the two observed channels and the Xen defaults, an overview table, one section per item of the issue, phone-width tables and a Not covered section. Rounds 3 to 5: the lead names the settings that removed each channel, the cross-qube tests are named as such, the Arm 3 log names, the unpublished Arm 1 logs, where the percentages come from, the boot A mean behind +0.94%, which nested boots used the stock command line, and which runs gave +359 to +389 MHz. |
| qubes-issues 11371-11372 | Lead on what the new tests check, with "interface qube" as in the glossary. Result table, environment, files with byte counts. |
| qubes-issues 11373 | Lead on what the tests check. The second log pair is described as an earlier and a later version of the fix, with the file name of the pull request at its head `6b501059`. The timeout note gives the logged 9.17 s. |
| qubes-issues 11374 | Lead on what the test checks. It doesn't say that the new test passes with the fix, because the log of that run shows only counts. The test name is taken from the log without the fix. |
| qubes-issues 11375-11376 | Title and lead describe both behaviours (IPv6 filtering and where DNS queries go), with both issues linked on first mention. Per-issue result tables, the CI result once, files with byte counts, and a KSM note. |

All 26 trailers name the models that tested, wrote and reviewed the page, ending with `Written with AI assistance.`

## Facts corrected, with sources

1. 11348: QubesOS/qubes-core-admin#1005 was merged on 12 December 2026. Source: `docs/submissions.md` ("Merged" section; list as of 15 December 2026 12:52 UTC).
2. xfce4-screensaver-popups: the page names QubesOS/qubes-gui-daemon#201, opened on 13 December 2026, whose diff has the same changed lines as the two patch files. Source: `docs/submissions.md` and the PR diff in the GitHub snapshot.
3. 10621 and 10936: QubesOS/qubes-core-agent-linux#716 and QubesOS/qubes-linux-utils#157 were opened on 13 December 2026, and each diff equals the patch file in its folder. Source: `docs/submissions.md` and the snapshot diffs.
4. 11050: a maintainer answered on 13 December 2026 that the issue is about unlocking; the lead says this run tested locking. Source: the issue thread, comment 7675396420.
5. 11350: the second pull request, QubesOS/qubes-core-agent-linux#712, is linked. Source: `docs/submissions.md`.
6. mapnotify, both tray-icon pages, grant cap, 11050 and 11352: "No pull request had been opened when checked on 15 December 2026". Sources: `docs/submissions.md` (12:52 UTC); the timelines of #11050 and #11352 (anonymous GitHub API, 15 December, the second at about 13:40 UTC: two new comments, no linked pull request); the held notes in the judge queue.
7. Grant cap: the base put the calculated exhaustion of the dom0 grant maptrack table under "Verified Mechanism"; the page separates it from what was measured. Sources: `docs/uncovered-territories-coverage-2026-12-12.md` and `held/EXP-U10-ver-window-dump-grant-cap-pr.md`.
8. 11352: the unit-test lines. `unit-main.txt` shows a third failure, `test_003_prepare_rules6`, which belongs to the IPv6 commit, not to this patch. Sources: `unit-main.txt` and the two patch files.
9. 11352: QubesOS/qubes-core-agent-linux#680 is linked without a state (open on 15 December 2026, anonymous GitHub API).
10. 11352: "nothing passes" became "none of the test packets passed", because established connections keep working.
11. 11354: the page links the record of QubesOS/qubes-vmm-xen#226, which booted the patched RPMs in a nested Qubes OS 4.3.2 dom0.
12. 11369: the eager-FPU overhead sentence. The AVX2 vCPU switch was faster with eager FPU (173.6 against 184.3 ms), and the 1T and 4T `sched_yield` figures are given separately.
13. 11369: "closes it" became "the runs showed no channel"; "conservative lower bound" is marked as an inference; power is listed as not measured.
14. 11369: the 674,916,958-sample total is explained as three covert runs and two passive runs.
15. 11374: the post-fix log shows only `22 passed, 282 deselected`, so the page doesn't claim that the new test passed.
16. 11373: the GetDate logs come from a standalone test file, and the page says so.
17. 198: the title said "within 30 ms", but the earlier build of `main` with the PR took 33 ms. The four backport runs took 2, 14, 30 and 17 ms. Sources: `t198e.log` lines 80, 150, 220 and 290; `../QubesOS__qubes-gui-daemon__200/t198b.log`.
18. trayicon-bounded-pixmap-xfce: 312x is the pass-1 ratio (59.31 against 0.19 ms); pass 2 is 65.14 against 0.40 ms. The base had the same ambiguity. Source: `bare-metal-xfce-e2e.log` lines 119, 124, 232 and 237.
19. Grant cap: the rewrite had the sequence the wrong way round. The 1920x1080 window (2,025 pages) is mapped first, then three 65,536-page dumps. The patched total 67,561 is 2,025 + 65,536, and the stock total 198,633 is 2,025 + 3 x 65,536. Source: `asan-xvfb.log` lines 5-23.
20. 11352: the rewrite had added "Nothing in this test depends on timing or memory accounting" to both records, although both count packets during restarts. The base said only "KSM off". Sources: base lines 34 and 74; both records' steps.
21. 193: the rewrite said every trial ran all three resizes; only trial 0 did. Source: `t193.log` lines 35-47 and 70-82.
22. 11369: the base pattern `logs/bare-metal-b/boote2-arm3-*` matches no file; the seven Arm 3 logs are `arm3-eager0-*` with `BOOT=5c6939a0-aa29-4ce0-9aa9-59f0fda68262`. Source: the folder listing and the first line of each log.
23. 11369: Arm 1 has no published covert or SHA-256 logs; `boote-*` holds the passive AVX2 run, the overhead run and `xl dmesg`. Source: the folder listing.
24. 11369: the rewrite said the percentage changes came from the logs; no overhead log prints a percentage. They are computed from the logged medians (guest microbenchmarks) and means (qube-level). Source: `grep '%'` over the four overhead logs; spot checks such as 77.2/77.0 = +0.26%.
25. 11369: "+0.94% against the mean of boot A" is now traceable. Boot A is `stock-overhead.log`, whose five `sched_yield` 1T runs average 2518.0 ns; the lock-hardening runs average 2541.6 ns. Source: the HCALL_RUN lines of `stock-overhead.log` and `bootd-lock-harden-overhead.log`.
26. 11369: the heading "Nested runs with the stock command line" covered an arm with `spec-ctrl=eager-fpu=1`; the page now says which boots used which command line. Source: the page's own arm list and `logs/nested-nonfam6/`.
27. 11369: "+359 to +389 MHz" applies to the 200 ms runs with turbo on and the default energy setting (rows 1 and 3 of its table); the table keeps +311.01 and +264.26 MHz.
28. 11373: the rewrite called `qubes-xen-gntalloc.conf` "the shipped" file. The first log pair shows that the files don't exist on `main`, and the pull request as it stands (head `6b501059` in the snapshot) names the file `00-qubes-xen-gntalloc.conf`. The page now describes an earlier and a later version of the fix. Sources: `03v2-prefix.log`, `03-core-admin-linux-prefix-fail.log`, the snapshot diff of QubesOS/qubes-core-admin-linux#253.
29. 11371-11372: "GUI qube" became "interface qube", the glossary term ("Previously known as: GuiVM, GUI domain"); the glossary has no entry for the audio qube, which stays. Source: https://doc.qubes-os.org/en/latest/user/reference/glossary.html
30. 196: the base said the nested X server kept "the stock exit from killing other qubes' GUI daemons". The trigger is the shared root-window properties, which every GUI daemon on `:0` reads; the page now says so. Source: the 11356 record, which paused the other daemons for that reason.
31. 200: "6,444, no growth" became "6,444 -> 6,444" (at start and highest sample), with the note that RSS was sampled every 0.2 s and the PR build consumed the flood in 0.17 s. Source: `t198b.log` line 153.
32. trayicon-bounded-pixmap: the base gave the stock mask as "2.1 MiB". The code allocates `(w / 8 + 1) * h` bytes, 2,101,248 B for 4096x4096, which is 2.0 MiB (2.1 MB); the same formula gives the page's 96 B for 24x24. Source: `patch.diff` lines 10-12 and 37.
33. 11350: the re-key restart (`qvm-shutdown --wait archlinux; qvm-start archlinux`) runs in dom0, not in the template; each step is now labelled. Source: `run11350.sh` line 22.
34. 11354: the lead said "a small test program as dom0"; dom0 is a minimal PV Linux that runs the program. Source: steps 2 and 3 of the same page.
35. 11369: the lead said the tested settings removed both channels, but turning off HDC alone kept the clock channel at 64/64. The lead now names the settings that removed each channel. Source: the Item 4 table.
36. 11375-11376: the lead said unsolicited IPv6 packets in general; the log has two ping6 checks, from the uplink and from a tunnel peer. Source: `netns-packet-test.log`.
37. 11369: the lock-hardening row of the 50M integer / AVX2 benchmark said "(0.0%)" for both values; computed from the medians it is "+0.1% / 0.0%". Source: the page's own medians (42.98/42.95 and 85.76/85.78).
38. 195: the command is given as logged, `rpm -Uvh --oldpackage --replacepkgs` with the RPM of each build. Source: `t195.log` lines 8, 19 and 30.
39. 11352: "dom0 shows the `drop` rule the whole time" became "In step B, dom0 still lists the `drop` rule", because step E1 switches the rule to `accept`. Source: the page's own step table.
40. 11348: the lead said the run "repeated the steps from the issue"; it used a Fedora 44 template instead of Fedora 41, and the qrexec caller path didn't run. The lead now says that both attempts to start a disposable from dom0 failed and each left one behind. Source: the page's How it was run and Not covered sections.
41. 11369: "The tests ran between two throwaway PVH qubes" became "The cross-qube tests ...", as the base had it ("All cross-qube demonstrations"); the topology run, the AMD boot check and the dom0 overhead runs had other setups. Source: base line 5.
42. 11375-11376: the rewrite had dropped the script names that the base gave ("qubes-iptables / qubes-setup-dnat-to-ns"); they are back. "They went to the new resolver at once" became "both queries after the change got their answers from the new resolver". Sources: base line 3, `netns-packet-test.log`.
43. Grant cap: the rewrite called the quota check "the first check", but in the log the injected ioctl failure runs first. The checks are now named by topic. Source: `asan-xvfb.log` lines 2-4 and 12-15.
44. 198: the title is now "with the PR, a microphone detach took milliseconds instead of about 8 seconds in every run", a claim about the runs rather than a general one. Sources: `t198e.log` and `t198b.log`.

The linked items were checked again on 15 December 2026: every item of ours is open except #1005 (merged), per `docs/submissions.md` at 12:52 UTC, and the ten items of other people are open, per the anonymous GitHub API at about 13:40 UTC.

## What I couldn't verify

- 198: "7.2-7.3 s" with the earlier build of `main` comes from two runs, and only `t198b.log` (7312 ms) is published. The page keeps the figure and says that `t198c` has no published log.
- The test model for mapnotify, both tray-icon pages, grant cap and the second record of 11352: no session record names it. The trailers say so.
- 11373: which revision of the fix `03v2-postfix.log` ran. The log shows only `4 passed`, so the page states that and, separately, what the pull request contains at its head `6b501059`.
- 11374: whether `test_313_feature_checkwithtemplate_options` was among the 22 tests of the post-fix run.
- 11369: power draw, and the boot of the AMD Family 25 run beyond the boot setting. Both are listed under Not covered.
- 11369: whether +0.94% compares the lock-hardening mean or its median with the boot A mean. Both round to +0.94%, and the page states the two means.
- The KSM state of the container hosts of 11371-11376; the pages say it wasn't recorded.

## Checks

| Check | Result |
|---|---|
| Preservation script (`checks/guard.py`): every fenced block, code span, number and link of the base page is in the new page or in its exception list, and every added excerpt matches its log in order | 0 problems on all 26 pages |
| `render_md.py --check` | 0 errors, 0 warnings on all 26 pages |
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` | 0 WARN; FAIL only in the exempt cases below |
| Tables at 390 and 1280 px (`checks/measure_tables.py`) | no table or page overflow |
| Visual review | every changed region of every page at desktop and phone width in light mode, the top of every page, and dark mode for grant cap (desktop), 200 and 11369 (phone); all 26 pages were rendered again after the last edit (exit 0, no overflow) |

The checker reports a FAIL only where the brief forbids the change:

- xfce4-screensaver-popups, 2 FAIL: the existing file names `scripts/e2e-10465-unlocked-stacking.sh` and `e2e-unlocked-stacking.log` contain a test qube name. Files aren't renamed.
- 10936, 1 FAIL: `e2e-if2-dst` is inside a fenced block of the base page, which stays byte for byte.
- 11352, 2 FAIL: the link to the existing file `e2e-fw-partA.log`.

## Council

| Round | Kind | Critics (model that actually answered) | Result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 14 points; answered in `round-1/RESPONSES.md`, option B chosen |
| 2 | prose | GPT 6.3 Astra, Gemini 4 Neon, and the Fable 5.2 slot, which ran on Claude Opus 5.5 | blocking, 14 points; answered in `round-2/RESPONSES.md` |
| 3 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; the Fable 5.2 slot failed without an answer | blocking, 10 points; answered in `round-3/RESPONSES.md` |
| 4 | prose | GPT 6.3 Astra; Gemini 4 Neon and Gemini 4 Carbon timed out at 900 s without an answer | incomplete, 7 blocking points from one critique; answered in `round-4/RESPONSES.md` |
| 5 | prose, re-run of round 4 | GPT 6.3 Astra, Gemini 4 Carbon; Gemini 4 Neon timed out | blocking, 2 points (Carbon: none, "ready"); answered in `round-5/RESPONSES.md` |
| 6 | prose, final arbiter round with `--question` | GPT 6.3 Astra, Gemini 4 Carbon; Gemini 4 Neon timed out | clean: 0 blocking points, both "ready"; optional points answered in `round-6/RESPONSES.md` |

The critiques are in `/srv/qubes-lab/runs/completion-20261212/COUNCIL/DOCS-PROOFS-07/`. The trailers name as reviewers only the models that gave a valid critique of the text and didn't write it: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

## Who wrote what

| Step | Model | Record |
|---|---|---|
| Plan, plan council answers, first versions of 19 pages (191 to 11352) | Claude Fable 5.2 (`anthropic/claude-fable-5-2`, later through `ai-gateway-anthropic/claude-fable-5-2`) | attempt-1 transcript |
| Draft of page 11356 | Claude Fable 5.1 (`anthropic/claude-fable-5-1`) | attempt-2 transcript |
| Pages 11354, 11369, 11371-11372, 11373, 11374, 11375-11376; the revision of 11356; the round-2 revisions; checks, renders, state checks, council rounds 2 and 3 | Claude Opus 5.5 (`anthropic/claude-opus-5-5` and `ai-gateway-anthropic/claude-opus-5-5`) | attempt-3 transcript; writer gate in `family.note` |
| Answers and revisions of rounds 3, 4 and 5 on all 26 pages, state checks, renders and visual review, council rounds 4 to 6, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; every assistant message of this session, no refusal fallback) | this session's transcript |
| Tests behind the pages | Claude Opus 5.5 for most pages, Gemini 4 Neon for 11369, not recorded for mapnotify, both tray-icon pages, grant cap and the second record of 11352 | `RESUBMIT-ATTRIB/attribution.json`, see `notes/MODELS.md` |

No Gemini model wrote any text of the pages. Gemini 4 Neon ran the 11369 measurements, and Gemini 4 Neon and Gemini 4 Carbon were critics.

## Follow-ups outside this lane

- Some base screenshots that the pages embed or link show test qube names in window titles and notifications (for example the 193 and 11356 captures). This lane changes no file other than the READMEs, so they stay as published.
- Two optional wording points of the final round were not applied, because the published text must stay the reviewed one: on 11354, "later ones work" could say "later ones complete" (after domain-ID exhaustion the next create still returns `-12`); on window-dump-grant-cap, "refused further windows" could say "refused the next two window dumps". Both are for the next documentation refresh.
- Gemini 4 Neon timed out at the fixed 900 s critic limit of `council.py` in rounds 4, 5 and 6 on this 26-page patch, and Gemini 4 Carbon once. Large documentation patches may need a longer limit or a split artifact.
