# FINDINGS-EXP-U41, round 3: answers to every point

Round 3 result: blocking, 8 blocking points from GPT 6.3 Astra (4) and Gemini 4 Neon (4). The Claude Fable 5.2 slot was answered by Claude Opus 5.5 (council record: "actual: claude-opus-5-5"), the model that wrote this round's revisions, so that critique counts as a co-author review, not an independent one. Its points were checked against the files like the others. Answers and revisions by Claude Opus 5.5 (first through the anthropic route, after 11:30 UTC through the ai-gateway-anthropic route of the same model).

Diff size: round 3 had 63 files and 7,642 insertions; now 63 files and 7,651 insertions (`git diff --shortstat` on base 078ae753). The growth is the five-line recreation sequence in advisory 66 with its two explaining sentences, the source sentence on refused calls in advisory 67, and the note that the nine failures are not the nine problems.

## GPT 6.3 Astra, blocking

1. Advisory 67 says "every disposable". Accepted: "assign a free SR-IOV virtual function (VF) to each new disposable based on a qube that carries it", and the first bullet of "Who is affected" is "dom0 has a free VF of a device type whose PCI vendor and device ID the backup names".
2. The igb proof gives a stock-kernel result to the patched build. Accepted. The lead says that on both stock kernels and on the reverted build VF0 took the PF entry and got copies of the other VF's frames, and that with the reference patch the PF kept its traffic and VF0 got no copies. T2 now says "on the two stock kernels and the reverted build". Checked: `PROBE T2-vf1-after-hijack` has `eth2=3/3` in the two stock and the reverted logs and `eth2=0/3` in the patched log.
3. The nested proof credits `Attach` to the live restores. Accepted. The four `live/run-*-policy-all.log` files have only the denied `admin.vm.device.pci.Assign` (grep: 0 `Attach` lines). The sentence is now "also showed that the policy allows the feature change and denies the device assignment".
4. "Tried to refute each finding with its own tests" is too broad. Accepted: "A verification pass, run mostly on other models, then tried to refute each finding, with its own tests where the lab allowed them."

## GPT 6.3 Astra, non-blocking

1. "A Qubes OS user is affected only after". Accepted: "could be affected only after".
2. Placeholders explained after first use. Accepted: a list of all five placeholders, with a PCI address example (`0000:01:10.0`), comes before step 1.
3. "Its disposable then got no PCI device". Accepted: "A new disposable of the restored disposable template then got no PCI device".
4. "with the pull request installed". Accepted: "with the files of the pull request installed" (the parent README's Limits: no package was built).
5. PF and VF not expanded. Accepted: "physical function (PF)" on the audit page, and one sentence defining VF and PF at the top of the functional proof.
6. "no security impact" in the functional title. Accepted: "no security impact shown".
7. The verification README opens with the parent folder. Accepted: it opens with the live policy check and the unit test, then links the parent.
8. "although one had been deleted". Accepted: "although the first qube had deleted the interface of one of them".
9. Delete "The first pass had rated it high/medium". Rejected: the brief asks that downgraded claims be published with the reason, and these two sentences are the downgrade. They stay after the reason, in the corrections list.
10. Placement, links, disclosure. Kept as the critic says.

CHOICE (three options, recommend none): kept.

## Gemini 4 Neon, blocking

1. Advisory 66 says the reference patch changes the three places. Accepted, checked against the patch: it adds `igb_vf_mac_filter_in_use()` to the add case of `igb_set_vf_mac_filter()` and to `igb_set_vf_mac_addr()`, moves the address check into the add case, and clears the filters in `igb_vf_reset()`. It doesn't touch `igb_mac_entry_can_be_used()`. The Cause section now says so, and the igb README says what the patch does instead of "these code paths".
2. Problem 6 is in existing code. Accepted: `test_07a` and `test_07b` assign the PF and the VF statically and fire `domain-pre-start`, without `sriov-pool`, and the first-pass change adds the conflict check to `qubes/ext/pci.py`. Row 6 is "Existing code", the note says "Problems 4 to 6 are in `qubes/ext/pci.py`", and the split is five and four on both pages.
3. The lease run predates the archived diff. Accepted: `pr1013-lease-after.log` ran at 11:56:40 UTC on the rebased tree (10 changed files), and the diff's files date from 13:48 UTC. The README says that the lease test ran on that tree before the changes of the diff, and that what made it pass is not isolated.
4. The scrub note of the verification README. Partly accepted. The image name was replaced in the first line of each chain log too, the work paths only in the two scripts, and the comment line and the output lines have different prefixes; the note now says all three. Rejected for the host name: the chain logs in the verification pass's own lane dir already read `host=build-host` (checked on the lab host), so nothing was replaced there.

## Gemini 4 Neon, non-blocking

1. `<VF_PCI_ADDRESS>` without a format. Accepted, as GPT non-blocking 2.
2. The Shown row joins two runs. Accepted: "On a nested Qubes OS 4.3.2 system, a separate HVM qube took the PF traffic of dom0 (PF 0 of 3, qube 3 of 3). Another run there showed two filters of one qube reaching the next qube after the pciback reset."
3. Finding 4 says "A qube triggers a VF reset". Accepted: "After a VF reset, for example the one xen-pciback runs when a qube stops, the xe PF cleans the VF up asynchronously. xen-pciback has no hook to wait for that", as in finding-04/report.md item 1.
4. Rows 1 and 6 don't both mock the binding; "nine problems in the pull request". Accepted: the README says that the test of row 1 only creates a disposable with its storage mocked and that the tests of row 6 fire the start check with the binding mocked. Both leads now say "Testing that pull request also turned up nine functional problems".
5. D0 points. Accepted: "Follow these steps", "The rebased tree also changes four files", "That handler is a test prototype", "The script writes its log", trees no longer "run" tests, and the listed heavy subjects moved after the verb ("Live runs showed the whole chain on ...", "Later live restores showed ...", "The first pass found nine functional problems with ...", "A disposable would keep its VF until it is removed, if ...", "An internal prefix was removed from the names of ...").

CHOICE (neutral Fix section): kept.

## Claude Opus 5.5 in the Fable 5.2 slot (co-author review), non-blocking

1. The Shown row joins two runs. Accepted, as Gemini non-blocking 2.
2. "It is not the fix proposed upstream" and "in preparation". Accepted: "It is not meant for upstream." The Fix row says "None upstream. No patch has been sent to the igb maintainers.", and the audit table says "This tracker. No patch sent upstream."
3. "which crosses the boundary". Accepted: "The guest then got traffic meant for the host: the PF received 0 of 3 frames sent to its own MAC address, and the VF received all 3."
4. Step 2 without commands. Accepted: the five-line sequence of `reset_sriov_pf()` (unbind, `remove_slot`, write 0, `sriov_drivers_autoprobe` 0, write the count), linked to lines 11-27 of `02b-run-remaining.sh`, with one sentence each for the per-VF lines and the autoprobe line.
5. The macvlan test can leave a filter behind. Accepted: "If igb accepted the filter instead, the filter stays on the VF until you recreate the VFs, because clear requests fail on unpatched kernels." `ip link show` is described with `trust off`, and the refusal is named as the real check.
6. "restore qube" and "restore disposable". Accepted: "restore disposable" throughout advisory 67 and the verification README.
7. "it also needs that bug fixed". Accepted: the lead names QubesOS/qubes-issues#9963 and says "the attack also needs a free VF in dom0, and QubesOS/qubes-issues#9963 fixed or worked around".
8. History in the Shown row. Accepted: deleted; the Proof row links the verification pass.
9. What the deny rule does to an honest backup. Accepted, from the source: `qvm-backup-restore` logs a refused feature call as an error and goes on (restore.py lines 2143-2148 at 57a4b6c6, read on the lab host), linked; no restore ran with the rule installed.
10. `test_08` "records the current behavior". Accepted: "`test_08` expects the creation handler to refuse a preload request, and it fails on the head because the handler accepts it." Added: "The nine failures are not the nine problems of the table. They include the preload test and two of the three security tests. The error comes from the test of row 4." Checked against `pr1013-defects-before.log`: FAIL for tests 01, 02, 03, 04, 06, 07a, 07b, 08 and 10, ERROR for 05, ok for 09.
11. "released system with default settings". Accepted: "neither affects a default Qubes OS installation".
12. KSM wording. Accepted: "Not measured in dom0: the "off" in the log header is a fixed line." and "On at the outer host, read after the runs."
13. Config-space row 1 is an inference. Accepted: "Both probably follow from".
14. Council record. Recorded here and in SUMMARY.md.

CHOICE (neutral Fix section): kept.

## Mechanical checks after these revisions

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` (`--sec` on the two advisories, the igb proof and the verification README): 0 failures on all seven pages, one WARN each, S6 on the fixed-form `Models used:` line. Three new warnings from this round's edits were fixed before the run (a 470-character table row in advisory 66, one S6 in the verification README, one W11 in the functional README). `render_md.py --check`: 0 errors and 0 warnings on all seven pages.
