# DOCS-PROOFS-07, round 3 (prose): responses

Three critiques came back: GPT 6.3 Astra (6 blocking), Gemini 4 Neon (4 blocking) and Gemini 4 Carbon (0 blocking, "ready after the non-blocking changes"). The Fable 5.2 slot failed without an answer (`SUMMARY.md` of this round: "failed or refused (no agent_end)"), so it counts as not done, and the trailers don't name it. The revisions of this round were written by Claude Opus 5.5, the model that the writer gate chose for this lane while Fable 5.2 access is constrained.

Every point gets one outcome: accepted, with the change, or rejected, with the reason and its evidence. After the changes, every page was checked again with the preservation script (`notes/guard.py`: every fenced block, code span, number and link of the base page is still there or has a recorded reason), `render_md.py --check` and `style-check --kind issue`. All pages were rendered again.

Diff against the base, before this round: `26 files changed, 1756 insertions(+), 662 deletions(-)`. After: `26 files changed, 1772 insertions(+), 662 deletions(-)`. The diff grew by a few lines because some fixes add a missing fact (which Arm 1 logs are unpublished, the boot A mean, the earlier version of the #253 fix, the KSM note on 11375-11376) or split a sentence.

## GPT 6.3 Astra

Blocking:

1. 198, "within 30 ms". Accepted. The four backport runs took 2, 14, 30 and 17 ms (`t198e.log` lines 80, 150, 220 and 290), and the earlier build of `main` took 33 ms. The title is now "a stalling qube can no longer delay a microphone detach by about 8 seconds", which both runs support. The lead says "With the pull request backported to 4.3.20, dom0 handled the detach in 2 to 30 ms in all four runs." The section on the earlier run keeps 7.2-7.3 s, 33 ms and the note that `t198c` has no published log.
2. XFCE tray icons, "312x". Accepted. `bare-metal-xfce-e2e.log` lines 119, 124, 232 and 237 give pass 1 as 59.31 against 0.19 ms (312x) and pass 2 as 65.14 against 0.40 ms. The patched cell now reads "0.19 ms, 312x faster (0.40 ms in pass 2)", and the stock cell "59.31 ms (65.14 ms in pass 2)".
3. Grant cap, "capped at 67,561" and the order. Accepted, the same point as Gemini 4 Neon 1. In `asan-xvfb.log` lines 16-23 the 1920x1080 window is created first, then three 1x1 windows with one 65,536-page dump each. Both refusals say "currently mapped 67561, limit 131072", and the stock total 198,633 is 2,025 + 3 x 65,536. The page now says "The first check maps a normal `1920x1080` window, which takes 2,025 pages. Then it sends `3 x 65,536` pages, one dump for each of three 1x1 windows." The patched cell is "`67,561` pages mapped, and the `1920x1080` window mapped cleanly". The paragraph under the table keeps the configured limit (131,072) apart from the observed count and explains 67,561 as 2,025 + 65,536.
4. 11352, "Nothing in this test depends on timing or memory accounting". Accepted. The base said only "KSM off" in both records (base lines 34 and 74), and both records count packets during restarts. Both now say "The packet counts during the restarts depend on the timing of the probes."
5. 11369, "true stock". Accepted. The heading is "Nested runs: stock boots and one eager-FPU boot". The text says that none of these runs adds `eager-fpu=0`, that the AMD run and Arms 1 and 3 of the Intel run use the stock command line, and that Arm 2 of the Intel run adds `spec-ctrl=eager-fpu=1`.
6. 11369, "+359 to +389 MHz". Accepted. The sentence now says "in the 200 ms runs with turbo on and the default energy setting, the clock jump across cores was +359 to +389 MHz". Those are rows 1 and 3 of the table (+359.13 and +388.72 MHz). The table keeps +311.01 (300 ms slots) and +264.26 MHz (turbo off).

Non-blocking:

- 197. Accepted: "In this run the PR build, which is based on `main`, took 113, against 1060 with unmodified `main`." The 4.3.20 rebuilds of the PR body stay a separate sentence.
- 200 title. Accepted: "the dom0 audio daemon no longer aborts on late cork commands and batches command floods".
- 196 lead. Accepted: "A qube's GUI daemon exits when the work-area property of the screen has no entry for the current desktop". The next paragraph keeps "The bug state was produced on a nested X server, not by a window manager", and the link to the 11356 record on the real display stays.
- xfce4-screensaver-popups lead. Accepted together with Gemini 4 Neon's point on agency: "While the screen is locked, the GUI daemon in dom0 sometimes stacks a qube's popup windows above the lock screen, so they show through it." The frame counts, the proxy control, the per-commit results and the compile-only note are unchanged.
- 10621 lead. Accepted: "A copy or move started from a file manager fails with no message on screen when the file-tree check in the qube refuses the file." The Thunar, direct-script and Debian distinctions are unchanged.
- 11369, "20/20 bursts". Accepted: "In the passive AVX2 and OpenSSL SHA-512 tests, all 10 busy intervals of each test were detected and none of its 10 idle intervals was flagged: 20/20 (100% TP, 0% FP)." The five-run sample total stays.
- 11369, "+0.94% against the mean of boot A". Accepted. Boot A is `stock-overhead.log`: its `xen_version` and `sched_yield` minimum and median match the "stock, boot A" rows. Its five `sched_yield` 1T runs average 2518.0 ns, and those of `bootd-lock-harden-overhead.log` average 2541.6 ns, which gives the +0.94%. The page now gives both means and links both logs.
- 11375-11376 title, lead and CI sentence. Accepted. The title is "IPv6 filtering and DNS changes in network namespaces, with and without the fixes". The lead says where the queries of an open socket go after a DNS change. The repeated CI sentence left the lead; the CI section keeps "38 tests on the IPv6 fix and 40 on the DNS fix".
- Reading order, tables, excerpts, screenshots, evidence boundaries, corrections, upstream status, short records, terminology and attribution. Kept as the critique asks. The upstream state was checked again this round: `docs/submissions.md` (list as of 15 December 2026 12:52 UTC) shows every linked item of ours open except QubesOS/qubes-core-admin#1005, which was merged; the anonymous GitHub API (15 December around 13:40 UTC) shows the ten linked items of other people open. QubesOS/qubes-issues#11352 has two new comments and still no linked pull request.
- Verification scope. Agreed. The checks were run again this round, with the results in the lane summary.

## Gemini 4 Neon

Blocking:

1. Grant cap order. Accepted; see GPT 6.3 Astra 3.
2. 11373, "the shipped `qubes-xen-gntalloc.conf`". Accepted. The first pair of logs shows that the files don't exist on `main`. `03v2-prefix.log` reads `/src/system-config/qubes-xen-gntalloc.conf` and a `%post` snippet, so it ran an earlier version of the fix. The diff of QubesOS/qubes-core-admin-linux#253 in the snapshot (head `6b501059`) names the file `00-qubes-xen-gntalloc.conf`, and its `%post` checks `control_d` in `/proc/xen/capabilities`. The page now says that the second pair "runs four tests against an earlier and a later version of the fix", that the earlier version fails two of them and why, and that "The pull request as it stands names the file `00-qubes-xen-gntalloc.conf`, and its `%post` snippet checks that it runs in dom0." It doesn't say which revision `03v2-postfix.log` ran, because that log shows only `4 passed`.
3. 193 trials. Accepted. `t193.log` lines 35-47 and 70-82: trial 0 ran normal, 400x300, 600x450 and full screen; trials 1-4 ran normal and 600x450. The page says "In the first trial the framed window was resized to 400x300, to 600x450 and to full screen. The other four trials repeated only the 600x450 case."
4. 11369 logs and percentages. Accepted, all three parts.
   - Arm 3: the logs are `logs/bare-metal-b/arm3-eager0-*`, seven files whose first line has `BOOT=5c6939a0-aa29-4ce0-9aa9-59f0fda68262`. The base pattern `boote2-arm3-*` matches no file; it is recorded in the exception list as a base typo.
   - Arm 1: "The published logs of this boot are `logs/bare-metal-b/boote-*` ...: the passive AVX2 run, the overhead run and `xl dmesg`. The covert runs and the SHA-256 run of this boot have no published log."
   - Percentages: "The values are the medians of the five runs in each log. The changes against stock in parentheses are computed from these medians, and the logs don't print them." The qube-level table now says that its changes are computed from the means. Spot checks: `getpid` 77.2/77.0 = +0.26% (+0.3%), hackbench 5.12/5.17 = -0.97% (-1.0%), `qrexec` 137.09/136.41 = +0.50%, boot 7.008/6.925 = +1.20%.

Non-blocking:

- Stale 11369 phone render. Accepted: all pages were rendered again this round.
- Terminology. Accepted with one refinement. The glossary defines "interface qube" ("Previously known as: `GuiVM`, `GUI domain`") and has no entry for the audio qube, so 11371-11372 says "interface qube and audio qube tags" and "a non-default interface qube or audio qube". The failure cases are named by the properties in the log, `guivm` and `audiovm`. On 11354: "the Qubes OS `xen-4.19.6.gz`" and "the Qubes OS `config`".
- 11375-11376 opening and 11374. Accepted. The 11375-11376 lead names the two behaviours and links both issues on first mention, and the pull-request line says which issue each fixes. 11374 now says "as the log without the fix shows"; the test name is the first line of `f2-v2-prefix-test313.txt`.
- 11369 `It` chain and 198 "That folder". Accepted. Item 3 now reads "On machine B, `lock-harden` cost ...", then "The option cost ...". 198 says "No log of `t198c` is published."
- Heavy subjects. Accepted: 198 "[`t198d.log`](t198d.log) has the run in which ..."; 11352 "A firewall qube forwards the packets of the qubes behind it without applying their rules while its firewall service is stopped or restarting." and "To lift all filtering on purpose, a user would now have to delete the tables by hand."; 11369 "These tests had no physical Intel 12th-15th Gen hybrid CPU with E-cores, so they include no E-core measurement."
- Agentless passive and light verbs. Accepted: mapnotify "sends the qube a message without setting 4 of its bytes"; xfce4-screensaver-popups as above; 193 "The PR body reports a test under Xvfb"; 11369 Not covered "E-cores. The tests had no physical Intel hybrid CPU with E-cores."
- First person, possessives, vague quantifier. Accepted: 11050 "This audit reported the result in a [comment of 13 December 2026]"; 11352 "The audit's [reply on the issue]" and "Advisory 05 cites this record, and so does the audit's comment on `QubesOS/qubes-issues#11352`"; the possessive before the spec path is gone on 191, xfce4-screensaver-popups and 11352; 11373 "These tests wait seconds for a hung call (9.17 s in the log without the fix)".
- 11352 `cleanup()` sentence. Accepted: "Then they call `cleanup()` with the same nft."
- "on an Amazon EC2 host" on three pages. Rejected. The three base pages state the outer host type, and the brief keeps every fact. The base pages of the other nested records don't name their outer host, so making them match would mean dropping a fact here or adding unverified ones there. The phrase names no lab host, instance or address.

## Gemini 4 Carbon

- Grant cap, "Qubes guests set ...". Accepted: "On the qube side, Qubes OS sets `xen_gntalloc.limit=1073741824`."
- `of` phrases. Accepted: 10936 "`qfile-dom0-agent` in dom0, and `qfile-agent` in a qube"; xfce4-screensaver-popups "xfwm4 compositing was on"; 195 "the module from the PR build ... the one from `main`".
- Pronouns across shifting referents. Accepted: grant cap item 1 ("Xen rejects ...", "So a single grant ref can have at most 64 aliases") and item 2 ("The daemon keeps no page budget ..."); 11369 Item 3 as above; 11350 "It is signed with the key copied out of the RPM."
- Grant cap excerpt. Accepted: the excerpt now carries the `--- BEFORE (...) ---` and `--- AFTER (...) ---` lines of `live-dom0-xen-gntdev.log`, with `[...]` for the skipped lines. The preservation script confirms that the excerpt matches the log in order.
- Unlinked file patterns. Accepted: 193 and 196 keep their exact patterns and add "in [this folder](./)"; on 200 the four patterns became direct links to the eight files, one line per case and log kind, with a sentence on what `gdmain` and `gd200` mean; 10936 links both GUI logs.
- 11375-11376 KSM note. Accepted in part. The page now says "The checks count packets and conntrack entries, and none of them measures time or memory. The kernel samepage merging (KSM) state of the host that ran the namespaces was not recorded." It makes no claim that nothing depends on timing, because the namespace script waits between steps (`verify_adv49_netns.py` line 390).
- 11356 alt text. Accepted: the alt texts describe the screen only ("Full dom0 screen with only the KeePassXC window", "Full dom0 screen with the test xterm in front of KeePassXC"), and the captions carry the case.
- Trailer. Accepted: all 26 trailers now say "review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon". Gemini 4 Carbon reviewed the full text in this round. The failed Fable slot is not named.
