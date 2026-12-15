# DOCS-PROOFS-07, round 2 (prose): responses

Three critiques came back. The one run as `anthropic/claude-fable-5-2` actually ran on Claude Opus 5.5, the model that wrote part of the text (SUMMARY.md of this round: "actual: claude-opus-5-5"). So it is not an independent review. Its points are still answered below, and the trailers name only GPT 6.3 Astra and Gemini 4 Neon as reviewers. Every point gets one outcome: accepted, with the change, or rejected, with the reason. All changes were checked again with the preservation script, `render_md.py --check`, `style-check --kind issue` and the 390 px table measurement.

## GPT 6.3 Astra

Blocking:

1. 11352, "nothing passes". Accepted. The lead now says "none of the test packets passed while the service was stopped or restarting". The first record says the forward chain stays, "so new connections are dropped". The trade-off paragraph on established connections and the visible retraction stay.
2. 11350, "compromise the template and every qube". Accepted. The lead now says "Such a package could compromise the template and affect the qubes based on it", and the run is described as installing the package "from a local test repository that stood in for the mirror".
3. 11369, "closed". Accepted. The lead says "With the settings tested here, the runs no longer detected either channel". The overview column is "Setting tested", and its cells say "none detected". The Item 4 text says "these runs show no channel". Where the base said "closes it", the page now states the observation.
4. 11369, "conservative lower bound". Accepted. The overview cell is "no hybrid CPU here, so the shared L3 was measured instead". Item 1 says the L3 channel "is probably a conservative lower bound for E-core clusters, an inference from the cache sizes and not a measurement on a hybrid CPU".
5. 11369, "<1%" and "+24 to +31 ns". Accepted. The eager-FPU paragraph limits "about 0%" to the measurements it covers and states that the AVX2 vCPU switch was faster with eager FPU (173.6 ms against 184.3 ms). Item 3 gives the 1T figure (+24 to +31 ns) and the 4T minimum (615.3 to 623.7 ns) separately. No measurement changed.
6. 198, lead log. Accepted. The lead links `t198e.log` for the comparison and `t198d.log` for the run in which audio captured after the detach reached the qube (the base table attributes the 881,852 bytes to `t198d.log`).

Non-blocking:

- 193, "This was shown" and "Trials that count". Accepted. The lead says "The framed window got `override_redirect=1` in 5 of 5 trials with a build of `main`, and in 0 of 5 with the PR build", which is what the log counts. The row is "Framed windows with `override_redirect=1`". The suggested "covered its title bar in 5 of 5" was not used, because the cover fraction was measured only in the 600x450 case (70.8%).
- 197. Accepted: "about one event-channel interrupt", and the first sentence now starts with the main clause.
- 198. Accepted: the title says "within 30 ms", and the lead says "during that delay".
- VM terms. Accepted for prose: "full qube restart", "the windows of other qubes", "per qube". The quoted commit subject "Keep VM popups below the screensaver ..." and the window text "VM POPUP: private message" stay, because they are recorded text. File names stay.
- 11354. Accepted: "in this test it did not return within 20 s" and "QEMU 8.2.2 runs the guest". The reboot clause is gone (Gemini 3).
- 11369 lead. Accepted: the lead starts with the physical observations, and the issue link moved to the second paragraph. The "non-weaponized" sentence is gone (also Opus).
- 11369, five runs. Accepted, after checking the log names: three covert runs (`cleanstock-eager1-covert-slot10/20/50`) and two passive runs make up the 674,916,958 samples. The page says so.
- Short pages repeat their titles. Accepted. Each lead now says what the tests check, and 11374 separates the failing test from the run of 22 selected tests.
- 11352 trailer. Accepted. It is one sentence again: "first-record tests by Claude Opus 5.5, second-record tests by an unrecorded model".

## Gemini 4 Neon

Blocking:

1. Models used. Accepted. Every page that Claude Opus 5.5 edited names it in "text by". Page 11356 names Claude Fable 5.1 and Claude Opus 5.5. The review part names only GPT 6.3 Astra and Gemini 4 Neon, which wrote none of the pages. 11352 has one trailer sentence. Gemini 4 Neon is named as reviewer on page 11369, where it ran the tests but did not write the text.
2. 198 and 11348 lead logs. Accepted for 198 (GPT 6) and 11348: its lead now also links `disk11348.log`. Rejected for the "7.2-7.3 s" figure: the brief says to keep a fact that can't be verified and list it in SUMMARY.md. The page already says that the second run has no published log, and SUMMARY.md lists the figure.
3. 11354 reboot clause. Accepted. The clause is gone. The bullet now says only that this run built no RPM and booted no Qubes OS system with the patched hypervisor, and the next bullet links the #226 record.
4. First sentences (S1, T1, T6). Accepted. The first sentences of 196, 197, mapnotify, both tray-icon pages, screensaver-popups, 10936, 11050, 11352, 11354, 11356, 11369 and the four short pages now start with the main clause. The cleft on screensaver-popups is now "Only windows that the qube draws show through". The doubled connective on 11350 is now one "So".
5. "the X of the Y". Accepted. The stilted cases are gone: "the qube's xterm", "the qube's GUI agent", "the dom0 journal", "the dom0 prompt", "the dom0 dialog", "the dom0 Xorg wrapper", "the user's choice", "for the maintainers to decide", "the reporter's exact setup", "the KDE `kscreenlocker_greet`", "the Fedora RPM build", "the repository's `rpm_spec/...`", "the 20 s wait in the probe". Natural uses stay ("the root of the qube", "the hashes of the repository files"). No sentence has more than one `'s`, and none is on a program or file.
6. Terms and loose ends. Accepted: "behavior"; "### Qube-level measurements"; "Test qubes:"; "Qubes OS" for the bare product name on 10621, 11352 and 11354; the VM terms; "clock qube (`clockvm`)" on 11373. On 11352: the heading is "### Result" with the date written out under it, the second record has the timing and memory sentence, `e2e-fw.sh` and the patch file are links (the short form `0001-...patch` is in the exception list), and the three-identifier sentence is split.

Non-blocking:

- Unlinked files and references. Accepted: the two 10621 screenshots (as short "screenshot" links, because a long link text in a table cell scrolls on phones), `regression-gui.log` on 10936, the 11369 log paths and `src/`, QubesOS/qubes-gui-daemon#194, QubesOS/qubes-issues#10859, and a link from 11356 to the #196 record.
- Minor D0 points. Accepted: "intact", "But the raw policy", "Scheduling on the outer KVM host (L0)", "held 0", "12 December 2026", "the table in the PR body", the 11356 lead, the 200 flood log, "There are two runs", "used ... added the fix", "holds", "Two pull requests belong to it", "covers", the parallel HVM/PVH sentence, the split 11350 bullet, the duplicated label sentence on 195, the 193 row label. Rejected for 191: the sentence after the tables says why each case aborts (heap corruption, an `assert()`), which the tables don't say.
- KSM notes and issue summaries. Accepted: 197 says KSM was off, so it had no effect on the counts. 11373 has an Environment section. The leads of 11374 and 11375-11376 say what the issue is.
- Structure and polish. Accepted: 10936 "Runs" is now "Files"; the titles of 11352, 200 and 11050 are shorter; the 11369 screenshots are new. Rejected: moving Result above the explanation on screensaver-popups, mapnotify, tray-icon XFCE and 11050, because those sections explain what the result tables measure, and each lead already states the result. Rejected: shortening alt text. The alt text says what the image shows, for screen readers, and the caption says which case it is. The tray-icon alt texts are kept as the base page has them.

## Claude Opus 5.5 (run as the Fable 5.2 critic)

Blocking:

1. Models used. Accepted, see Gemini 1.
2. Grant-cap lead. Accepted: "Using up that table is only calculated below."

Non-blocking:

- `'s` avoided too hard. Accepted, see Gemini 5.
- Screensaver cleft and agency. Accepted: "Only windows that the qube draws show through", and "When a popup was mapped earlier, qubes-guid moved it below the locker".
- 11369 framing sentence. Accepted, deleted.
- 11369 power. Accepted in a corrected form. The suggested numbers compare machine A with machine B. The page compares runs on machine B with `hdc=no`: "This probably costs power: ... the idle clock rose from 4261.15 to 4691.51 MHz." "Not covered" says that power draw was not measured.
- 11369 lower bound. Accepted, see GPT 4.
- 11369 five runs. Accepted, see GPT.
- 11369 log list. Accepted: each item starts with its row label.
- 11369 Not covered. Accepted: no hybrid CPU, the AMD Family 25 run shows only the boot setting, power not measured, the disturbed nested Arm 3 capture.
- 11369 lead and the FPU item. Accepted: the lead says that Xen 4.19.6 turns eager FPU off by default on AMD and on Intel CPUs that are not Family 6, and that the nested runs confirm the boot setting.
- 11374. Accepted. The log of the run with the fix shows only counts, so the title and the lead no longer say that the new test passes.
- 11050 narration and frame. Accepted.
- Titles with trailing parentheses. Accepted for screensaver-popups and 11050. For 11352 the title is "qubes-issues#11352: a stopped or restarting qubes-firewall doesn't fail closed as documented", which is shorter (Gemini).
- Abbreviated dates. Accepted.
- Tray-icon XFCE tables. Accepted in part: the timing tables have separate columns "Time on this machine" and "Pixmap on `Xvfb`", and the state table has no semicolons. Rejected: splitting the `bg` row, because the base doesn't say which state `px_mid=102030` belongs to, and moving values out of the cells, because the tables fit at 390 px.
- Grant-cap 67,561. Accepted: "The count stops at 67,561 because the daemon refused the next dump of 65,536 pages, which would have passed the limit of 131,072", with the log linked (`asan-xvfb.log`, "refusing MSG_WINDOW_DUMP of 65536 grant pages ... (currently mapped 67561, limit 131072)").
- 200, kind of bug. Accepted with the source's own words: "The pull request calls this a resource and stability fix only." (PR body: "Resource/stability fix only.")
- 11350 bullet. Accepted.
- 191 dangling participle. Accepted.
- 193 "the one of". Accepted.
- 10621 bare "Qubes". Accepted as "Qubes OS". The tool name was not put into the first sentence, because the checker wants no code in the first sentence.
- 11354 reboot clause. Accepted, see Gemini 3.
- Boot id twice. Accepted: "Its boot is logged as `boot_id ...`."
- 11356 back-link. Accepted.
