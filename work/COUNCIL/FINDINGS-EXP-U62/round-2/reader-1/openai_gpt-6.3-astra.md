1. **What is this about?**

   This is an audit of what a compromised qube can make dom0 display or record during updates. It documents two functional bugs, refutes a suspected tray bug and corrects an earlier claim that a qube could crash the updater with invalid UTF-8.

2. **What goes wrong today, and for whom?**

   - Users running `qubes-vm-update --no-progress --show-output` on 4.3.26 can lose the reason an update failed. On `main`, they see both output streams twice.
   - Users running the unreleased `main` version of the Qubes Update window can get stuck with Next disabled when a qube prints a 64 KiB line. The released 4.3.26 window finishes normally.

3. **What does the change do?**

   It adds an audit report and four supporting records, and corrects Finding 06(b) in the historical audit. It documents the affected versions, reproduction steps, results and limitations. Neither confirmed bug is fixed by this change.

4. **Why this approach?**

   Two independent runs compare installed packages with `main` and check whether the behavior predicted from source actually occurs. That distinction matters here: the tray's object and name comparisons work, and the updater's strict UTF-8 decoder receives filtered qube output. Both would be easy to misjudge from the individual call sites.

5. **What would you check or ask before merging?**

   - Can the summary distinguish `qubes-vm-update` from the UpdateVM path? The latter explicitly passes BEL, CR, BS and TAB, so the general claim about non-printable bytes is too broad.
   - Can the findings table qualify the attribution result as applying to the tested cases? The notes acknowledge an untested case involving concurrent output on `main`.
   - Can someone reproduce all four GUI runs from the published files? The instructions depend on two wrappers that weren't kept.
   - Can the historical entry state the corrected conclusion directly? Its original description still presents the updater crash as reachable by default, immediately before the correction.
   - I'd check that the linked captures, scripts and logs are present and support the reported results, particularly the comparison between the two GUI versions and the real-agent failure.

6. **Which sentences did I skim or would I skip?**

   These repeat information already established elsewhere in the report or supporting records:

   > The second run used independently written probes.

   > Finding 3 wasn't reported as a bug, but the output in #9449 already shows it.

   > The audit notes list the other results.

   > The files use same-length substitutes for qube names and lab paths to preserve byte counts.

   > It also runs the wrapper installer from `poc/` in each qube.

   > The wrapper replaces `/usr/bin/python3`.

   > Root in a template or standalone can do the same, so the stand-in plays a compromised qube.

   > dom0's code stays unchanged.

   > `poc/cleanup.sh` removes the qubes and the policy file.

   > On `main`, only the module paths and object addresses differed.

   > Steps 1 and 3 store an object in one set and a name in the other.

   > Steps 2, 4 and 6 still empty both sets.

   I'd also skim the repeated setup tables after reading the first one, returning to them only to check a version or reproduce a result.

7. **Would I open “Testing and verification”?**

   Yes. The correction to an existing finding makes the evidence particularly important. There is no fold with that exact title in the supplied text. I'd open the captured output for the failed update and the G1 and G3 GUI logs, then check the filtering record for the limits of the corrected claim.
