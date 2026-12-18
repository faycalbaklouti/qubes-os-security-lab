# Council DOCS-PROOFS-04-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 73 cuts applied, 1 not found | - | - | 128 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 73 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-04-A2/round-2/cut-docs.patch` (73 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "The test ran on 12 Dec 2026 on Qubes OS 4.3.2 running as a KVM guest." WITH "The test ran on 12 Dec 2026 on Qubes OS 4.3.2 under KVM."
- REPLACE "This page tested an earlier head of the PR." WITH "This test used an earlier PR head."
- REPLACE "On the stock run, the 3 echo requests of the original left the net qube, but no reply came back to it. The replies for 10.137.0.250 went to the clone." WITH "On stock, the 3 echo requests left the net qube, but the replies for 10.137.0.250 went to the clone instead of the original."
- REPLACE "KSM was on at the KVM host, and nothing in this test depends on timing or memory." WITH "KSM was on at the KVM host. The test depends on neither timing nor memory."
- REPLACE "In the logs the names of the test qubes begin with `e2e-l4-`, and the rest names the role:" WITH "In the logs, the suffix after `e2e-l4-` identifies each qube:"
- REPLACE "Online `ip` or `netvm` changes of a running qube, and the IPv6 path. Unit tests cover them, this run doesn't." WITH "Changes to `ip` or `netvm` while a qube runs, and IPv6. Unit tests cover these."
- REPLACE "With the template set up as above, the script did this:" WITH "The script used that template:"
- REPLACE "The table lists the protected `guivm-*` and `audiovm-*` tags of each new disposable." WITH "The table shows each disposable's protected `guivm-*` and `audiovm-*` tags."
- REPLACE "The change put a `drop` rule at the top of the firewall of the template and added the tag `l4tag` to it." WITH "The test put `drop` first in the template's firewall rules and added the tag `l4tag`."
- REPLACE "It is at 15:03:11 in [the journal of the run](logs/qubesd-journal-pr1015-run.txt)." WITH "See 15:03:11 in [the journal](logs/qubesd-journal-pr1015-run.txt)."
- REPLACE "In dom0, the time service for qubes and the clock sync tool wait for the clock qube without a time limit." WITH "The time service and clock sync tool in dom0 wait indefinitely for the clock qube."
- REPLACE "In the columns, main is the stock code, oldhead an earlier PR head and new the PR head of 12 Dec." WITH "The columns show main (stock), oldhead (earlier PR head) and new (PR head of 12 Dec)."
- REPLACE "The difference is what is left in dom0." WITH "What remains in dom0 differs."
- REPLACE "The files were installed with `install -m 0755` to the paths that the package uses." WITH "The files went to their package paths with `install -m 0755`."
- REPLACE "The original files were put back afterwards, and `rpm -V qubes-core-dom0` reports no change to either file" WITH "After restoration, `rpm -V qubes-core-dom0` reports no change to either file"
- REPLACE "The real caller of `+deferred` was not run: the client code of `main` that asks for deferred template features." WITH "The `main` client that requests deferred template features with `+deferred` was not run."
- REPLACE "The test calls the Admin API method directly from a qube, which is the path that the PR changes." WITH "The test calls the changed Admin API method directly from a qube."
- REPLACE "the traces per run and the test summary, written for the PR description." WITH "the traces per run and test summary for the PR."
- REPLACE "The documentation entry for the power states of a qube had lost its table on the 4.3 branch." WITH "The table of qube power states was missing on the 4.3 branch."
- REPLACE "In each one, Firefox runs in kiosk mode in a qube and shows the built `qubes-vm/qubesvm.html` of one tree at the `get_power_state` anchor." WITH "Each shows one build of `qubes-vm/qubesvm.html` at `get_power_state` in Firefox kiosk mode in a qube."
- REPLACE "The package swap held `/root/e2e/LOCK` and is logged in the swap log of the host." WITH "The package swap held `/root/e2e/LOCK` and appears in the host's swap log."
- REPLACE "The fix itself didn't change, so the results on this page still apply." WITH "The fix didn't change, so these results still apply."
- REPLACE "He also asked HW42 for an opinion, and HW42 had not answered when both items were closed." WITH "He also asked HW42, who had not replied when both items closed."
- REPLACE "The test results below stay as a record of what ran and what it showed." WITH "The results below document what ran and what it showed."
- REPLACE "The logs show the test qubes under names that begin with `e2e-`, and this page names them by their role." WITH "The logs use `e2e-` names; this page uses qube roles."
- REPLACE "These kept working with the change, in run 2:" WITH "These still worked in run 2:"
- REPLACE "That is the method of the earlier core-dom0 proofs in this tracker." WITH "Earlier core-dom0 proofs here used the same method."
- REPLACE "The PR was revised since and now has five commits." WITH "The revised PR has five commits."
- REPLACE "S2 and S4 did not hang on the stock package in this small live run, because the error came before the send queue was full. They are regression checks." WITH "S2 and S4 are regression checks. Neither hung on stock in this small live run because the error came before the send queue filled."
- REPLACE "Two of them are `test_020` and `test_021` of the tests with a target qube. The third is `TC_20_BackupTarget.test_030`, with a dom0 target." WITH "`test_020` and `test_021` use a target qube. `TC_20_BackupTarget.test_030` uses dom0."
- REPLACE "The whole run used one boot, `boot_id 2b9452b8-...`, recorded in every log." WITH "Every log records the same boot, `boot_id 2b9452b8-...`."
- REPLACE "The GUI backup tool, Qube Manager, was not run." WITH "Qube Manager's backup tool was not run."
- REPLACE "The patch doesn't try to handle it, so the backup can still wait for such a target." WITH "The backup can still wait for such a target."
- REPLACE "An empty payload is a valid request for `admin.vm.firewall.Set` and `admin.vm.notes.Set`: an empty rule list, and empty notes." WITH "`admin.vm.firewall.Set` and `admin.vm.notes.Set` accept empty payloads for empty rules and notes, respectively."
- REPLACE "The test qube had no net qube, so the accept rule after the clone and the restore shows in the rule list only." WITH "The test qube had no net qube, so only the rule list showed the accept rule after cloning and restoring."
- REPLACE "This was confirmed on stock Qubes OS 4.3.2, and the fix is a small change in qubesd." WITH "The bug was confirmed on stock Qubes OS 4.3.2. The fix is in qubesd."
- REPLACE "The live runs used two instances of Qubes OS 4.3.2 running nested under KVM, called system A and system B here (`labA` and `labB` in the folder names)." WITH "The two Qubes OS 4.3.2 systems ran nested under KVM: A and B (`labA` and `labB` in folder names)."
- REPLACE "KSM was on at the KVM host, but the results that carry the claim differ by minutes, and nothing here rests on sub-second timing." WITH "KSM was on at the KVM host. The result depends on differences of minutes, not sub-second timing."
- REPLACE "Rule A is the temporary rule that ends during the sleep. Rule B ends 60 s after the wake-up." WITH "Rule A expires during sleep. Rule B expires 60 s after wake-up."
- REPLACE "The QubesDB row decides the three runs." WITH "The QubesDB row determines the result."
- REPLACE "dom0 logs every change of three things:" WITH "dom0 logs changes to:"
- REPLACE "The cause on system B was not investigated. System A did not show it." WITH "The cause was not investigated. Only system B showed this."
- REPLACE "The test ran the workaround 101.6 s after the wake-up, and that is what removed the rule there." WITH "The workaround removed the rule 101.6 s after wake-up."
- REPLACE "For that client, the update of the firewall qube that was still suspended has 83 QubesDB entries and 5455 bytes of text." WITH "That client's update to the suspended firewall qube has 83 QubesDB entries and 5455 bytes of text."
- REPLACE "The companion change of the client, described below, was not sent as a pull request." WITH "The companion client change was not submitted as a PR."
- REPLACE "In the logs the name of that qube begins with `e2e-u5v-`." WITH "Its log name starts with `e2e-u5v-`."
- REPLACE "While qubesd is busy, the calls of all qubes to it stall." WITH "Meanwhile, calls to qubesd from every qube stall."
- REPLACE "The latency in the table is that of `qubes.GetRandomizedTime` calls from an unrelated qube." WITH "The table measures latency of `qubes.GetRandomizedTime` calls from an unrelated qube."
- REPLACE "Version 2 of a change to qubesd refused such a change while the emulated network card was in use." WITH "Version 2 made qubesd refuse the switch while the emulated network card was in use."
- REPLACE "The test ran on Qubes OS 4.3.2 running nested under KVM." WITH "The test ran on Qubes OS 4.3.2 nested under KVM."
- REPLACE "The guest uses its emulated network card, which is backed by a vif of the device-model stubdomain." WITH "A vif of the device-model stubdomain backs the guest's emulated network card."
- REPLACE "So the loop over the qubes, which goes in name order, handles them first." WITH "The loop processes qubes in name order, so it handles them first."
- REPLACE "The reset of `default_netvm` on a live system. Only the unit test covers it, see above." WITH "Resetting `default_netvm` live. Only the unit test covers it."
- REPLACE "The qube names in the scripts and logs were renamed from the prefix of the test system to `test-`, with one search-and-replace applied to scripts and logs alike." WITH "One search-and-replace changed the test system's qube prefix to `test-` in both scripts and logs."
- REPLACE "The test HVM is test-hvm, and the two net qubes are test-fwa and test-fwb." WITH "The HVM is test-hvm. The net qubes are test-fwa and test-fwb."
- REPLACE "The guest then has only the emulated rtl8139 card, `8139cp`, and its PV vif frontend never connects, staying in state 1." WITH "The guest then has only the emulated rtl8139 card, `8139cp`. Its PV vif frontend stays disconnected in state 1."
- REPLACE "The runs are in [live/](live/) in execution order." WITH "[live/](live/) lists the runs in order."
- REPLACE "Three small commits to qubes-core-admin fix it, and they are in [patch/](patch/)." WITH "Three qubes-core-admin commits in [patch/](patch/) fix it."
- REPLACE "That is the wrong source in both cases that Qubes uses:" WITH "That source is wrong in both cases:"
- REPLACE "Live attach. qubes-core-dom0 4.3.53 refuses a manual PCI attach (`PCI devices cannot be attached manually`), so it was not exercised." WITH "Live attach. qubes-core-dom0 4.3.53 refuses manual PCI attachment (`PCI devices cannot be attached manually`)."
- REPLACE "The table calls the three tags by the last part of their names:" WITH "The table uses three tag suffixes:"
- REPLACE "The GUI domain lists its own qubes: 3, and the out-of-scope ones stay hidden." WITH "The GUI domain lists only its 3 qubes."
- REPLACE "Code analysis found three reliability bugs in qmemman, the memory balancer of dom0." WITH "qmemman, the memory balancer of dom0, has three reliability bugs."
- REPLACE "The evidence is a harness test with pytest in a Fedora 41 container. It ran against the upstream `systemstate.py` and `algo.py` of qmemman." WITH "A pytest harness ran against qmemman's upstream `systemstate.py` and `algo.py` in a Fedora 41 container."
- REPLACE "So the effect depends on the backend device." WITH "The backend determines the effect."
- REPLACE "Everything in it behaved as with the stock package:" WITH "These matched stock:"
- REPLACE "The datasets that stay behind:" WITH "Leftover datasets:"
- REPLACE "The first version, tracker commit `248e3967`, covered commit `c6023498`." WITH "The first version (`248e3967` in the tracker) tested `c6023498`."
- REPLACE "These live runs come from the first version of this proof, and they ran the same `zfs.py` as this commit." WITH "The first proof's live runs used the same `zfs.py` as this commit."
- DELETE "The two qubes are client and server."
- REPLACE "The stock agent kept the conntrack entries, for two reasons:" WITH "The stock agent kept both conntrack entries because:"
- REPLACE "The observables are the log of the server and the ping replies of the client." WITH "The test uses the server log and the client's ping replies."
- REPLACE "The other two parts of the PR were not exercised live, only in unit tests." WITH "Only unit tests covered the other two parts of the PR."

### Reader

1. **What is this about?**

   This updates 26 test records for Qubes OS administration and Linux agent changes. It explains which revision each test covered, points readers to newer results where available, and distinguishes proposed fixes from changes that were withdrawn or never submitted.

2. **What goes wrong today, and for whom?**

   A maintainer or user reading an older test record could mistake it for evidence about the current pull request. In particular, the original HVM networking fix is no longer in #1029, and the audit withdrew its claim that restoring a non-default disposable template was a security issue in #1033.

3. **What does the change do?**

   It puts the observed behaviour, before-and-after results and relevant logs near the top of the proof pages. It adds dated PR status notes, links to subsequent tests, explains limitations and corrects earlier claims about security impact.

4. **Why this approach?**

   Keeping the original records preserves the evidence for each revision. Linking the newer records lets reviewers find the applicable results without losing the history of what was actually tested.

5. **What would you check or ask before merging?**

   - Do all the links to newer records resolve, and do those records cover the revisions the status notes identify?
   - In #1022, the opening says the daemon started the GUI, but the limitations say `qubes-guid` failed on Xvnc. Can the opening say the daemon attempted to start the GUI?
   - In #1036, can the opening mention that 17 UDP packets and 4 TCP SYNs still passed after expiry? The 0.9 s result measures removal from QubesDB, not when traffic stopped.
   - In the ZFS record, is the statement that the audit stopped sending non-security changes on 14 December still accurate?

6. **Which sentences would I have skipped?**

   - “The results below document what ran and what it showed.”
   - “Both answers are accepted.”
   - “Earlier core-dom0 proofs here used the same method.”
   - “The error path in `qubes/backup.py` gains 10 lines and loses 4, half of them comments.”
   - “The commands use the full names of the test qubes.”
   - “The fix is in qubesd.”
   - “Every S3 run on this page counts.”
   - “Every check passed.”
   - “These runs came first, and they give the same result for QubesDB.”
   - “The second and third columns are the first form too: its first run, and a run with a client that has 82 rules.”
   - “The base is upstream `main` at `d6f47cb4`.” (The preceding paragraph already identifies the base.)
   - “This is the second version of this proof.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.”

7. **Would I open “Testing and verification”?**

   There is no section with that title in the supplied rendering. The proof pages already show the results and limitations directly. I'd follow the links to the revised tests before merging a corresponding fix. I wouldn't open the collapsed security grounds for the withdrawn report unless I needed to understand the original assessment.
