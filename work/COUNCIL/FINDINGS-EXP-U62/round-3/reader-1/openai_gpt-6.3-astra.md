1. **What is this about?**

This audit checks what a qube being updated can display in dom0 and whether it can impersonate another qube. It documents two functional bugs, refutes a suspected tray bug and corrects an earlier claim about invalid UTF-8 crashing the updater.

2. **What goes wrong today, and for whom?**

Users running `qubes-vm-update --no-progress --show-output` on 4.3.26 can lose the error explaining why an update failed. On `main`, they see both output streams twice. Users of the unreleased `main` updater can also get stuck on the progress page with Next disabled when a qube prints a line of about 64 KiB.

3. **What does the change do?**

It adds audit notes and four proof pages, and corrects Finding 06(b) in the historical audit. It documents the affected versions, reproduction steps, evidence and limitations. It doesn't change the updater or fix either bug.

4. **Why this approach?**

The two runs distinguish released behavior from regressions on `main`. The historical correction preserves the original finding while explaining why its assumed input path doesn't work. The two confirmed bugs stay in the tracker because the audit found no security impact.

5. **What would you check or ask before merging?**

- Does the filtering claim distinguish `qubes-vm-update` from `qubes-dom0-update` clearly enough? The latter's filter explicitly passes four control characters, and the full UpdateVM flow wasn't tested.
- Can the findings table qualify the attribution result as applying to the tested cases? The simultaneous-output case remains untested.
- Why does the stall record say “No fix was tested” when it also describes two passing runs with a discarded patch? Those are different from having no reproducible fix.
- Are the linked logs, scripts and replacement wrappers sufficient to reproduce the results? I'd particularly check the GUI runs because the screenshots aren't published and the original wrappers weren't retained.
- Does the historical finding still read as an active updater vulnerability to someone who reads only its heading and original source citations?

6. **Which sentences did I skim or would I have skipped?**

I would have skipped these on a first pass, including their repeated occurrences across the proof pages:

- “The [audit notes](../../docs/audits/exp-u62-2026-12-15.md) list the other results.”
- “The files use same-length substitutes for qube names and lab paths to preserve byte counts.”
- “The files use a same-length substitute for the lab's qube name.”
- “The second run used independently written probes.”
- “The first run, with other probes, found the same on a terminal and over pipes.”
- “Finding 3 appears in the output in #9449, though nobody reported it as a bug.”
- “The first run gave the rule for qube names as `[a-zA-Z0-9_-]`.”
- “That changes nothing for the markup in finding 1.”
- “Cleanup removed all 32 left by the second run.”
- “It also runs the wrapper installer from `poc/` in each qube.”
- “The wrappers sit in the test directory, in `bin-main` and `bin-stock`.”
- “The first runs the copy of the main branch as `python3 -m vmupdate.vmupdate`.”
- “The second runs the installed `/usr/bin/qubes-vm-update`.”
- “`poc/cli_matrix.py` starts the two commands the same way.”
- “On `main`, only the module paths and object addresses differed.”
- “Models used: finding and first run by Gemini 4 Neon, verification run and text by Claude Opus 5.5.”
- “Written with AI assistance.”

7. **Would I open “Testing and verification”?**

There is no collapsed section with that title in the supplied text. I would open the failed-update captures and the G1 and G3 logs to check the two confirmed bugs against their controls. I'd also open the filtering evidence because it supports a correction to an existing finding.
