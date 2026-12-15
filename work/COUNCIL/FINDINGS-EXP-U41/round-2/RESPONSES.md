# FINDINGS-EXP-U41, round 2: answers to every point

Round 2 result: blocking, 13 blocking points from three valid critics (GPT 6.3 Astra 6, Gemini 4 Neon 1, Claude Fable 5.2 6). The revisions were written by Claude Fable 5.1 (attempt 2 of this lane, 15 Dec 09:53-10:00 UTC; that attempt ended on provider errors before it wrote these answers) and by Claude Opus 5.5 (this session, from 10:30 UTC on 15 Dec). Opus 5.5 checked every change of Fable 5.1 against the raw logs and wrote these answers.

A correction of the record: the transcript of attempt 1 shows that Claude Opus 5.5 wrote the first drafts (14 Dec 19:50-20:30 UTC), but that Claude Fable 5.2 made the revisions after round 1, the CI and log checks of that span and the three read-only checks on the test dom0 (20:37-22:10 UTC). The round-1 answers and the old SUMMARY.md credited all of it to Opus 5.5. The `Models used:` lines now name Claude Fable 5.2 as a text author and for those checks. So Claude Fable 5.2 is not an independent critic of these pages, and the independent critiques are those of GPT 6.3 Astra and the Gemini models.

## Two changes outside the patch

- Tracker main moved to 078ae753. That commit published `proofs/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/` from the writer lane of the #1013 note. It holds live restores in paranoid mode on a nested Qubes OS 4.3.2 system with an emulated igb card: with the pull request, the restore set `sriov-pool`, and a new disposable of the restored disposable template started with a VF (`lspci` inside it, and Xen's device list). The brief says to reuse a proof folder that exists instead of making a second one. So this patch no longer adds its own #1013 restore folder. The verification pass's files (live policy calls, the chain test on three trees, the dom0-only guard, the two read-only checks) moved unchanged into a new subfolder `verification-pass/` of that folder, with a new README. No file that the other lane published changed.
- The comment on #1013 was posted at 10:11 UTC on 15 Dec: https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7731236730. It asks whether setting `sriov-pool` should need the same permission as assigning a PCI device.

So advisory 67 now leads with the whole chain as shown live, and its Shown, Not shown, Fix and Proof rows changed. The audit page changed to match: finding 2 row, a KSM row for the later runs, a corrections bullet, and the restored "Where it went" column.

Diff size: round 2 had 63 files and 7,608 added lines. Now: 63 files changed, 7,642 insertions (`git diff --shortstat` on base 078ae753). The growth comes from the numbered workaround steps with the two pciback commands in advisory 66, the KSM row, the sub-list of four files in the functional proof, and the pointer to the parent folder in the new subfolder README.

## GPT 6.3 Astra, blocking

1. The igb proof overstates who ran the test and which runs reproduced it. Accepted. The lead says that VF0 stood in for the guest because one kernel drove the PF and both VFs, that the PF lost its traffic on both stock kernels and on the reverted build, and that it kept it with the reference patch. The guest boundary is credited only to the separate HVM qube of the nested run. Opus 5.5 then put the four grounds back into the first paragraph, because the style checker failed Fable 5.1's lead on "what they control, boundary, what was shown".
2. Advisory 66 misreads the self-check and drops the hardware doubt. Accepted. The loop "lists the igb devices that expose a VF count, in all PCI domains". No output means that the loop found no igb device with SR-IOV. A higher count names a PF with VFs, which "On the emulated card ... were affected unless a MAC address had been set", and "A real card probably behaves the same, but that was not tested". The published log is described as the run on a dom0 without an igb card.
3. Advisory 67 turns a failed check into an assurance. Accepted. The check is two commands that keep their diagnostics and print their exit status. The text says which pair means "not affected" and that any other output leaves the result unknown. The script and its log were changed together and rerun on the same test dom0 (boot ad2c0b25, 14 Dec 21:30 UTC): `No such file or directory`, `exit=2`, the directory, `exit=0`, 28 qubes checked.
4. The functional proof presents four inferred consequences as observations. Accepted. Each table row states what the test observed ("passes the creation check without an error", "raise no error", "stays in the qube collection"). The consequences are below the table with "probably" and "No test observed either". Preload is no longer a problem row (see Claude Fable 5.2, blocking 2). The audit page says "nine" and "First-pass container tests and two public CI jobs. Not re-run."
5. The nested proof understates the risk to existing qubes. Accepted. Before the numbered steps it says to use an isolated test system with no qubes named `tenant-a` or `tenant-b`, and that the scripts unassign the card from `sys-net`, rebind it, create and remove VFs, change the preferences of existing qubes with those names, and delete both at the end. Checked against `00-setup.sh` (line 9 `qvm-pci unassign sys-net`, lines 62-67 `qvm-prefs` on both names) and `02b-run-remaining.sh` (line 290 `qvm-remove -f`).
6. The restore proof and the audit page credit an actual backup. Accepted, and new evidence settles it. The verification-pass README says that the policy allowed a test qube with the restore tag to set the feature and that unit tests assigned a simulated VF. Its "What this doesn't show" says that step 1 set the tags by hand. Real restores are in the parent folder now, and advisory 67 and the audit page cite those runs for the backup scenario.

## GPT 6.3 Astra, non-blocking

1. Default VF settings and the I350. Accepted: "The tests used the default VF settings" and "The I350 shares this driver code, but neither card was tested on real hardware." Opus 5.5 removed the sentence "Real cards were not tested", which said the same.
2. "It lists every PF that the igb driver drives". Accepted: "It lists the igb devices that expose a VF count, in all PCI domains".
3. "The attacker and the boundary are inside it". Accepted: "The restore qube is untrusted, and only the proposed extension would turn its feature setting into a device assignment."
4. "Still allowed other features". Accepted: "Other settings stayed allowed, such as the feature `menu-items` and the property `template_for_dispvms`", from the parser log.
5. The manual and the design comment are not linked. Accepted. The manual quote is now only in the parent README, which links it (qubes-core-admin-client 57a4b6c6, lines 95-102). The comments of marmarek and ben-grande are linked (issuecomment-7618930814 and issuecomment-7638180267), followed by "Neither comment is about who may set the feature."
6. Tests run and tests passed are mixed up. Accepted: "89 of 90 tests passed and one was skipped" and "80 of 81 tests passed with one skipped".
7. "Three more tests in the same file". Accepted: "Three other tests in `pr1013_defects.py`".
8. "The scripts are archived as they ran". Accepted: "These are the scripts used for the runs, with the substitutions listed below." in every proof README. The nested proof names the missing capacity script next to the disk image. The failed setup, the steps outside the scripts and the incomplete phase 2B stay described.
9. Quarantine for each VF. Accepted: the audit table says "Xen listed VF0 in quarantine between owners."
10. The diary bullet on the audit page. Accepted: deleted.
11. Placement and evidence split. Kept.

CHOICE (keep three options, recommend none): kept. The Fix section now also records that this audit asked the question on the pull request.

## Gemini 4 Neon, blocking

1. The VF recreation step of advisory 66 fails on Qubes OS. Accepted. Step 2 of the numbered workaround says that the write of 0 fails where a passthrough driver keeps idle VFs bound, as it did on the Qubes OS test system while pciback held them. It gives the two commands of `reset_sriov_pf()` in `02b-run-remaining.sh` (lines 12-17): unbind each VF from its driver, then `remove_slot` in pciback.

## Gemini 4 Neon, non-blocking

1. Empty output means less than claimed. Accepted, as GPT 6.3 Astra blocking 2.
2. No baseline for `test_013`. Accepted: "No container run of those modules before the change is archived. Only the public CI job shows the `test_013` error." The edit of the `test_013` handler in the rebased tree is listed among the four files that are not in the folder.
3. Privilege for `policy-deny-rule-check.py`. Accepted: advisory 67 says "as root in dom0", like the proof README.
4. Scope of two audit sentences. Accepted: "further points that cross no guest-to-host boundary or are denial of service at most", and quarantine only for VF0.
5. Scrub notes. Accepted: the comment line at the top of each script in the igb and #1013 notes, the renamed first diff and its header paths in the functional note, and the capacity script in step 1 of the nested proof. Opus 5.5 also corrected the note on the boot script after diffing it against the original: the lab directory in its paths was replaced as well as the name of the virtual machine.
6. British spelling. Accepted: "color" in the README and in both CI excerpt headers. Opus 5.5 also changed three "behaviour" to "behavior".
7. Light verbs. Accepted: "ran these tests", "ran the reuse test", "How the tests were run".
8. Possessives on documents. Accepted: 'runs the commands of the "Am I affected?" section of the advisory' and 'The "Am I affected?" loop from the advisory'.
9. Heavy subjects. Accepted for each sentence listed: qualifiers moved after the verb, or the sentence split. The checker still prints some S2 cases at the low level as INFO; those stay where the subject is the topic of the paragraph.

CHOICE (neutral Fix section): kept.

## Claude Fable 5.2, blocking

1. A stand-in is presented as a guest. Accepted with all three edits. The igb README lead says that VF0 stood in for the guest. The Shown row of advisory 66 says "In those runs one kernel drove the PF and the VFs, so a VF stood in for the guest. A separate HVM qube took the PF traffic of dom0 (PF 0 of 3, qube 3 of 3) and left filters behind, in one run on a nested Qubes OS 4.3.2 system." Its Not shown row adds "A repeat of the kernel runs with a separate guest." The audit page has the same sentence about the stand-in.
2. "Ten functional problems" counts a documented limitation. Accepted: nine, six in what the pull request adds and three in existing code. Preload handling "is not counted as a problem", with a link to the description of the pull request. The verdict cell is "First-pass container tests and two public CI jobs. Not re-run."
3. The workaround is out of order and doesn't say that it lapses. Accepted. The steps are numbered: stop the guests, recreate the VFs if a guest used one without a host-set MAC address, set a MAC address for each VF, hand out the VFs. Then: "igb keeps this setting only while the VFs exist. Set it again after you recreate them, and after every boot. The reboot case follows from the driver source, which keeps the setting in memory, and was not tested." Step 2 says that freshly created VFs had no old filters: every igb run starts T4 with `RAR fresh-T4 [0]=...->pf` after T1 to T3 had moved entry 0.

## Claude Fable 5.2, non-blocking

1. The commit message of the push. Passed to the publisher in SUMMARY.md: don't name #1013 in the subject of the tracker commit.
2. Define the two passes. Accepted: the first line of "What was audited".
3. Delete the bullet about the note. Accepted.
4. The file name of the audit page. Kept, because the brief fixes `docs/audits/exp-u41-2026-12-14.md`. SUMMARY.md tells the orchestrator.
5. The findings table on a phone. Partly accepted. The "#" column is gone, and the links sit in the Finding cell. The "Where it went" column stays, because the brief asks for a table with the verdict, the kind:priority and where each finding went. Its cells are short, and GitHub scrolls a wide table sideways on a phone. The desktop screenshot shows all four columns.
6. W2 and W7 in the lead of advisory 67. Accepted: "one such feature makes dom0 assign an SR-IOV virtual function (VF) to every disposable based on a qube that carries it."
7. "Not in the pull request" and "the maintainers haven't chosen one". Accepted, then updated for the posted comment: "None in the pull request yet. This audit asked on the pull request who should be allowed to set the feature."
8. How the check script gets to dom0. Accepted: "It is 31 lines and only reads the policy. Read it before you copy it to dom0." The script has 31 lines.
9. The precedent in the repository. Accepted: `qubes/ext/admin.py` lines 73-87 at 16d5a733, the handler that lets only dom0 change `created-by-` tags (checked in the clone).
10. The Cause list is not parallel. Accepted.
11. "default ... by default". Accepted: "dom0 leaves them to pciback instead of their drivers".
12. Light verbs. Accepted.
13. The model lines. Accepted: Claude Fable 5.2 in the review step; the reference patch and the first-pass change by Gemini 4 Neon, the spec and test change by Claude Fable 5.2; Claude Fable 5.1 in the text step. Advisory 67 and the audit page also name the live #1013 tests (Claude Fable 5.2 and Claude Opus 5.5, from that lane's record).
14. "colour". Accepted.
15. The build account and "KVM on AWS host". Kept: neither is a host name, an ID or an address, and the logs stay byte for byte.
16. The pages have no index link yet. Passed to the publisher: the documentation lanes add the links.
17. Checks that passed. Nothing to change.

CHOICE (device assignment first, recommend none): kept. The page recommends nothing, names the precedent, and records the question on the pull request.

## Mechanical checks after these revisions

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`, with `--sec` on the two advisories and the two security proof READMEs: 0 failures on all seven pages, and one WARN on each, S6 on the fixed-form `Models used:` line. `render_md.py --check`: 0 errors and 0 warnings on all seven pages.
