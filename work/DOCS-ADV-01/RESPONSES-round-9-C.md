# Round 9, part C: answers (07-MEDIUM, 08-MEDIUM, README of folder 01)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 22:50 to 23:00 UTC. All three critics answered. GPT 6.3 Astra: ready after the non-blocking changes.

## Blocking point (Gemini 4 Neon and Gemini 4 Carbon; GPT 6.3 Astra as non-blocking)

| # | Point | Outcome |
|---|---|---|
| 1 | README: "Neither do the updates of 15 December 2026, ..." has no matching verb after "It is not part of ...". | Fixed: "It is also missing from the two updates of 15 December 2026, Xen 4.19.6-8 for QSB-130 and 4.19.6-9." |

## Non-blocking points

- GPT and Neon, 08-MEDIUM lead, two interventions in one sentence and Trace 42 unlinked: now "The test was assisted. A test program replaced the GUI agent in the qube. In four of the five runs of [Trace 42], the test also started `qubes-guid` by hand in dom0."
- GPT, Neon and Carbon, the run scope missing elsewhere: 08-MEDIUM "In dom0, in runs 1 to 4, the test started `qubes-guid` for that qube by hand."; README "a test program replaced the GUI agent in the qube, and in four of the five runs `qubes-guid` was started by hand."
- GPT, 08-MEDIUM, "They cover its client area": now "They lie on part of its client area and on the lower 8 rows of the right part of its title bar, at x 942-1263 and y 47-276." (The old page: "on its client area and on the lower 8 rows ...".)
- GPT and Neon, README, "the `netback` of its network qube": now "the `netback` driver of its net qube".
- Neon and Carbon, 08-MEDIUM fold, two verbless labels: now "To show which binary really ran, the trace prints ... in every run." and "Two things were measured. The first is the X window state: ...".
- Neon, README, XSA-546 named only for `6.18.66-2`: now "XSA-546 was applied in the three QSB-129 kernel packages, such as `6.18.66-2`, built from `qubes-linux-kernel`."
- Neon, README, "Qubes added": now "The same day, Qubes OS added that fix to its Xen package 4.19.6-9, in current-testing and security-testing."
- Neon, "XFCE" outside quotes: now "Xfce" on 08-MEDIUM (two places) and in the README precedent table. QSB-073 itself writes "XFCE"; the quoted words are unchanged.
- Carbon, README fold, "logic bugs in the X11 border": now "logic bugs in how the GUI daemon handles window borders and frames".
- From part A, applied here too: 07-MEDIUM "The firewall is enforced outside the qube, in its net qube (`sys-firewall` by default), with rules that you set in dom0."; "No official update contains the fix yet."; the ICMPv6 row says "cover their matching and deletion".
- Carbon, 08-MEDIUM W11 sentences on the patch variants and harness files: kept; the reader needs the exact file names, and the folders they link to list the same files.
- Carbon, 08-MEDIUM, "The workaround in detail" repeats run results: kept. That section explains the mechanism of the workaround (which `guid-conf` file, which flag, why a restart is needed) for a reader who skips the short instructions; each count appears there with its condition.
- GPT, stale context screenshot: round 10 gets new renders of the reviewed tree.
