tag: [perf:low]
covers: QubesOS/qubes-desktop-linux-common#83
Kind perf, not sec: there is no attacker and no boundary. The PR only skips redundant qubes.UpdateAppMenusFor calls that qubesd makes for disposables with auto_cleanup, for which qvm-appmenus builds no menus anyway.
Precondition: very common. Every disposable with auto_cleanup (qvm-run --dispvm, @dispvm qrexec calls, preloaded disposables) gets these calls, in the default setup.
What was shown: on bare metal (Qubes OS 4.3.2, KSM off, dom0 as GUI qube), menu updates per disposable went from 2 to 0 and removals stayed the same. Named disposables and app qubes were unchanged.
Time: no measurable gain. The 15 Dec run had 8 interleaved runs per side, with medians of 7.85 s on main and 7.89 s with the PR and overlapping ranges. The 16 Dec run had 4 runs per arm, in blocks, which is too few. The rework body itself says "I claim no speed-up".
Not measured: a separate GUI qube (sys-gui), where each skipped update is a qrexec call into another qube and could cost more. That setup is uncommon and a gain there is unproven, so it can't lift the priority.
Not reported: the PR links no issue and no user has reported slow disposable start-up from this. It is a code-analysis finding, which marmarek asked to rank below user-reported problems.
Why not perf:mid: mid needs a demonstrated, user-noticeable gain in a common setup, and the only measured setup shows none. Removing work on the disposable start path is a real but small cleanup.
Why not lower: low is the floor. The PR is correct and harmless and removes a wait on the GUI qube from every disposable start, so it stays a valid low-priority perf item, not noise.
No maintainer label, review or comment exists on #83 (snapshot 2026-12-16T07:20Z), so no maintainer tag is being overridden. #84 ([bug:low]) and qubes-issues#11324 are a different problem and don't share this tag.
Judge: claude-opus-5-5 (lane PRIORITY-qubes-desktop-linux-common-83, 16 Dec). This lane wrote none of the #83 texts or code.
