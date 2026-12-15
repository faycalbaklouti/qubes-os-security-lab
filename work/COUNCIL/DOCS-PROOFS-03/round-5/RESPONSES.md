# DOCS-PROOFS-03, round 5 (prose, part 1 of docs.patch): answers to every point

Author of the revision: Claude Opus 5.5. Valid critiques: GPT 6.3 Astra and Gemini 4 Neon. Gemini 4 Carbon timed out after 900 s. Part 1 is the 11 pages that Claude Fable 5.2 wrote first. Every claim below was checked against the published logs before the page changed.

## GPT 6.3 Astra

Blocking

1. qvm-template: the normal package under "4.3.36 and main". Fixed. logs/f01-regression.log runs the normal package on installed 4.3.36 and on main with the fix only. The normal row now says "exit 0 on 4.3.36; not run on main". The header stays "4.3.36 and main": the page defines "main" as unpatched upstream `9bd168a`, and the longer header made the table too wide for a phone.
2. qvm-device and vm-klass-dom0: "893 tests with the same 12 failures". Fixed from logs/unit-summary.txt: "The full suite ran 892 tests on `main` `9bd168a` and 893 on the tested commit, with the same 11 failures and 1 error in both runs." The 12 failures belong to main with only the new test added. The old page had the same error.
3. 251: baseline and stock bindings the logs don't show. Fixed. The stock cell for the devices that are not hidden says "not in the log". The text says that the published logs show their drivers only for the run with the pull request, and that the record states the same drivers for the baseline and the stock run. The USB controller sentence now says that both runs show `pciback` seizing it, and the baseline is "the baseline run had no `rd.qubes.hide_pci=` option".
4. 253: a stock trigger that isn't in the log, and separate override readings. Fixed: the stock cell says "not in the log; no rule installed". The override reads "After the udev trigger and the RPM reinstall it was still 131072, and the line of the administrator came last in the output of `modprobe -c`."
5. 545 title. Fixed: "Restore verification accepts damaged backups and runs scrypt for over 60 s on a crafted header".
6. 9323: IPv4 packets, `None` and the regression intro. Fixed: the fold summaries say "IPv4 TCP packets"; "the destination comes out as `None`" (unit-before.log line 78, `instance.rule` of the destination); the regression section has one list for the installed packages and one for the container tests.
7. 250: "were updated together". Fixed: "The updater ran against two throwaway templates, A and B ... A test hook in each template supplied the progress output and ended the agent before the package manager ran."
8. Publication check. Fixed by applying the exemption the brief gives and recording the result. exempt_check.py runs style-check on a copy of each page with the bodies of the verbatim blocks and the link targets removed. That gives 0 FAIL on all 26 pages. The 4 WARNs are S6 on the "Models used" line, a fixed one-sentence form that names every model. The traces themselves are unchanged.

Non-blocking

9. "Files lists the files". Accepted: "[All files](#files)." on every page.
10. Narrow tables and role names. Agreed; kept.
11. Long excerpts on 545, 547, 251, 253. Kept visible: they are the decisive lines, 6 to 14 lines each, and the brief keeps those visible. Longer secondary excerpts are folded.
12. 545 "honest backup" and "Done.". The log calls it the honest backup ("full restore of the honest backup"), so the table keeps that term. The sentence is now "Every verify run that exits 0 ends with `Done.`, and on stock both damaged backups do too."
13. 9323 lead. Accepted: "A firewall rule that accepts TCP to any IPv6 address also accepts TCP to any IPv4 address on Qubes OS 4.3."
14. pool-ephemeral-volatile. Accepted: "The audit found no code in the Qubes repositories that reads the property". The packages are now separated: only the client packages carry this patch, and the core and USB packages of the same swap carry patches for other findings (scripts/buildrpm.sh). "The test qubes were throwaway app qubes" was wrong for this test, which used only a test pool, and is replaced.
15. qvm-device wording. Accepted: "The same holds for `qvm-usb` and `qvm-block` ..."; "the other ten listings of the test don't change".
16. 8188. Accepted: "Run the five commands in the table below"; the regression sentence names `qvm-pool ls` and `qvm-pool -l`.
17. qvm-template. Accepted: the repeated precondition sentence is gone; the section is "Five template packages checked", read from the package headers without installing them, and it says that no log of this check is published.
18. template-download-overrun. Accepted: "The test qube answered ..."; "Two smaller points are cosmetic: ..."; the whole first log is folded under a summary of its result.
19. 547 and 548 order. Kept: the status sentence names the tested commit and its relation to the commit on the PR, which a reader needs before the logs. The repeated KSM sentence under Not covered on 547 is gone.
20. 250 wording. Accepted: "the progress bar of `qubes-vm-update` stays at `nan`"; "The pull request takes only values from 0 to 100 as progress."
21. 251 and 253 wording. Accepted: "The baseline run had no `rd.qubes.hide_pci=` option"; "The run checked the udev rule on a module `add` event and the merge order that `modprobe -c` prints."
22. Disclosure lines. The "review by" names are the critics that completed a review of the text: GPT 6.3 Astra and Gemini 4 Neon in rounds 2 and 5, Gemini 4 Carbon in round 2. Timeouts are not counted.

## Gemini 4 Neon

Blocking

23. 545: firewall check on both restores. Fixed. raw/run-c545.log lines 51 to 66 and 116 to 125 show the checks failing on an empty qube name. The fold in traces.md checks the marker on both restores and the firewall on the restore with the PR only. The page now says exactly that.
24. 9323: the failing tests on main. Fixed: "On `main` with the three new tests added, 3 of 68 tests fail: the three new ones. With the patch, the run of 69 tests is OK. The patch adds a fourth test, for R2/R3 v1 backups with a zero netmask." (unit-after.log line 60, test_030_core2_v1_zero_netmask).
25. 251 baseline claims. Fixed, as point 3.
26. pool-ephemeral-volatile packages and test qubes. Fixed, as point 14.
27. Hand-written command blocks with lab names. Fixed: the blocks on qvm-device, vm-klass-dom0 and 250 use role names, and each says which published script has the commands as run. The same change is made on 1005, 1006 and 1010 in part 3.

Non-blocking

28. 250 Files table. Accepted: the hook and the three trace files have rows.
29. Unit counts. Fixed, as point 2.
30. "It was installed" for two packages. Accepted: "Both packages were installed".
31. qvm-device and vm-klass-dom0 wording. Accepted: "The function never filtered them afterwards"; "Between stock and the fix, the output of all 13 commands differs in exactly the three wrong lines"; #466 and #478 are linked; the untested restricted client is one plain sentence.
32. qvm-template. Accepted: the lead uses "If `root.img.part.00` in a package is a symlink ..."; the unit result says "ran 144 tests, with one failure and two skipped" and "main, which ran 143 tests"; the missing log of the header check is stated.
33. template-download-overrun. Accepted for the wording ("It was not sent upstream: ..."). The bare-metal question can't be answered: the logs don't say whether this dom0 was nested, so the page doesn't claim either.
34. 250. Accepted: the base is `a2ff2c3b` in both places, and "done error" appears twice for template A while template B gets no "done" line (250-cala2ff-progress.out).
35. 253. Accepted in part: the passive sentences under Not covered are rewritten with the run as actor. "2,048" stays as the page wrote it; the log writes 2048.
