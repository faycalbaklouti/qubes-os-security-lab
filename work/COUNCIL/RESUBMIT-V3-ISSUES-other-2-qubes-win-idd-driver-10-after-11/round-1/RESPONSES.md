# RESPONSES, RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10-after-11 round 1 (--kind issue)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-2), 16 Dec 2026. Text by prose_writer.py (claude-opus-5-5, clean context) from FACTS.md; cuts and reader by GPT 6.3 Astra. Result: clean, 0 open reader points.

Cuts taken, except two restorations of required facts:

1. Lead: the cut dropped "(main `8f8725a5`)". Restored: the tested code is a required fact (what was shown, on which commit), and it ties the lead to the fold's first block.
2. Item 1: the cut changed "The same policy allows `qubes.VMShell`" to "It also allows", which makes the `admin.vm.tag.Set` rule the subject. That is wrong: the tag rule only sets tags, and a separate line of the same policy grants `qubes.VMShell` on the tag. Restored the original subject (the same restoration as round 4 of the earlier item).

Other cuts kept: "by sending" -> "using", "Only users ... are affected" -> "This affects only users", "Both code paths are unchanged" -> "Both bugs remain", and the fix paragraph shortened to "PR #11 lets the management qube set and remove any tag only on qubes it created. It removes the title fallback." (still true of live head `1bd07fbc`: Set and Remove on `@tag:created-by-$DEV`, no tag-name limit, pass 2 deleted).

Restorations 3 and 4, after style-check flagged the security grounds (FAIL: "missing: what they control, what was shown"):

3. Lead: "using qrexec calls the testbed policy allows" restored to the writer's "by sending qrexec calls that the testbed policy allows": the attacker controls the calls it sends, which is one of the four grounds.
4. Lead: "On bare-metal Qubes OS 4.3.2 (main `8f8725a5`), the management qube ..." restored to the writer's "Tests on bare-metal Qubes OS 4.3.2 (main `8f8725a5`) showed both: the management qube ...": what was shown, another of the four grounds.

All four restorations put back the writer's own words (body.after-11-writer.md); no new wording was added by hand. Round 4 of the earlier item needed the same restorations.
