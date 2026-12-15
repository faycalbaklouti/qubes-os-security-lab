# Round 8, part C: answers (07-MEDIUM, 08-MEDIUM, README of folder 01)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 22:00 to 22:30 UTC. Gemini 4 Carbon returned only its opening line; GPT 6.3 Astra and Gemini 4 Neon answered.

## Blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| 1 | GPT 6.3 Astra (Neon as non-blocking) | 08-MEDIUM "Who can trigger it" row equates the setting with protection. | Fixed: "The workaround protects a qube once its GUI daemon has started with popup mode disabled, through its own `gui-override-redirect` or, if it has no setting, through the `gui-default-override-redirect` of its interface qube. Neither is set by default." |
| 2 | GPT 6.3 Astra | README, retracted table: "Trace 28 is their live test." | Fixed: "[Trace 28] shows their IPv4 rule loaded live, with no traffic test of it." No other page now calls Trace 28 a test of that rule. |
| 3 | Gemini 4 Neon | 07-MEDIUM puts ICMPv6 in the row with unit tests, but no test covers ICMPv6 before the fix. | Fixed: ICMPv6 has its own row: "Source analysis only for the bug. After the fix, unit tests of the `11321` patches cover its matching and deletion. Not shown live." The C2B fixture in `test_c2_and_c4.py` has only `icmp`, `gre` and protocol 41 lines; the `11321` patch tests ICMPv6 in `conntrack_drop()` and `is_blocked()`. The round-7 answer that pointed to the C2B heading was wrong on this. |

## Non-blocking points

- GPT, 07-MEDIUM, "Compared as strings, these port numbers sort in the wrong order" repeats the previous sentence: now "These examples show where the ordering goes wrong:".
- GPT, 08-MEDIUM, "The test qube. Inside it, root stopped": now "In the test qube, root stopped ..." and, in the next paragraph, "On the dom0 side, the test is ...".
- GPT, 08-MEDIUM, "independently" twice: the second paragraph now says "On 8 December 2026 both reviewed its placement from the recording, the 20 screenshots and the binaries of Trace 42."
- Neon, 08-MEDIUM lead, only the qube-side help named: now "... a test program took the place of the GUI agent in the qube, and in four of the five runs of Trace 42 the test started `qubes-guid` by hand in dom0." (The fold: runs 1 to 4 by hand, run 5 by `qvm-start-daemon`.)
- Neon, 08-MEDIUM, a sentence over 35 words on the notifications: split into two.
- GPT, README, "the same three versions": now "Fixed by QSB-129 in the kernel versions listed for it below, such as `6.18.66-2`. By default, net qubes boot kernels that dom0 provides."
- GPT, README, "It supersedes the snapshot": now "The patch supersedes the snapshot".
- Neon, README, "cover the reports in this table": now "The table below lists the three bulletins of the Qubes Security Team that cover active reports of this audit." (QSB-127 covers an active report in folder 02; QSB-126 relates to retracted `00c` and stays under "Retracted pages".)
- Neon, README, "the advisories for the other defects": now "for the other Xen defects".
- Neon, README, heavy subjects: "Neither do the updates of 15 December 2026, Xen 4.19.6-8 for QSB-130 and 4.19.6-9." and "The same day, Qubes added that fix to the Xen package 4.19.6-9 in current-testing and security-testing."
- Neon, README row 15, "They are only in ...": now "The fixed versions are only in security-testing and current-testing", as in the netback row.
- Neon, the remaining W11 warnings (07-MEDIUM line 32, 08-MEDIUM file lists, README branch and reference lines): kept, because they are identifiers a reader looks up. The model-name failures are file names of linked reviews.
