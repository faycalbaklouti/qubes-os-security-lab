# Council DOCS-PROOFS-04-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 61 cuts applied, 0 not found | - | - | 99 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 73 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-04-A2/round-3/cut-docs.patch` (61 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The original qube had the manually set IP 10.137.0.250 and one firewall rule, `drop`." WITH "The original qube had the manual IP 10.137.0.250 and one firewall rule, `drop`."
- REPLACE "The disposable template had `guivm` and `audiovm` set to a test qube instead of dom0, the system default." WITH "The disposable template had `guivm` and `audiovm` set to a test qube instead of dom0."
- REPLACE "It created an unnamed disposable through `admin.vm.CreateDisposable`, which is what `qvm-run --dispvm` uses, and listed its tags." WITH "It created an unnamed disposable through `admin.vm.CreateDisposable`, the method behind `qvm-run --dispvm`, and listed its tags."
- REPLACE "A preloaded disposable keeps the firewall rules and tags that it copied from its disposable template when it was created." WITH "A preloaded disposable keeps the firewall rules and tags it copied from its template at creation."
- REPLACE "The test ran on 12 Dec 2026 on Qubes OS 4.3.2 running as a KVM guest." WITH "The test ran on 12 Dec 2026 on Qubes OS 4.3.2 under KVM."
- REPLACE "In the logs the names of the test qubes begin with `e2e-l4-`, and the rest names the role: d15 is the disposable template and fws the net qube." WITH "In the logs, the suffix after `e2e-l4-` identifies each qube: d15 is the disposable template and fws the net qube."
- REPLACE "In the columns, main is the stock code, oldhead an earlier PR head and new the PR head of 12 Dec." WITH "The columns show main as stock, oldhead as an earlier PR head and new as the PR head of 12 Dec."
- REPLACE "In (b) the callers get no time with any variant, because the clock qube never answers. The difference is what is left in dom0." WITH "In (b) the clock qube never answers, so no caller gets the time. The variants differ in what stays in dom0."
- REPLACE "The Admin API method that reads a feature of a qube, with its template as a fallback, ignored unknown options after the feature name." WITH "The Admin API method that reads a qube's feature or falls back to its template ignored unknown options after the feature name."
- REPLACE "Both qubes were throwaway qubes based on `fedora-44-xfce`." WITH "Both were throwaway qubes based on `fedora-44-xfce`."
- REPLACE "The screenshots are full-screen captures of a Qubes OS 4.3.2 dom0 display. Each shows one build of `qubes-vm/qubesvm.html` at `get_power_state` in Firefox kiosk mode in a qube." WITH "Each full-screen capture of the Qubes OS 4.3.2 dom0 display shows one build of `qubes-vm/qubesvm.html` at `get_power_state` in Firefox kiosk mode in a qube."
- REPLACE "The service side is the real `qubes.ConnectUDP` and `qvm-connect-udp` from QubesOS/qubes-core-agent-linux#703." WITH "The test used `qubes.ConnectUDP` and `qvm-connect-udp` from QubesOS/qubes-core-agent-linux#703."
- REPLACE "In the logs the names of the test qubes begin with `e2e-l4-`, and the rest names the role: uc is the client, us the server and t703 their template." WITH "In the logs, the suffix after `e2e-l4-` identifies each qube: uc is the client, us the server and t703 their template."
- DELETE "The results below document what ran and what it showed."
- REPLACE "The logs show the test qubes under names that begin with `e2e-`, and this page names them by their role." WITH "The logs use qube names starting with `e2e-`. This page uses their roles."
- REPLACE "The posted commit is the tested commit `2aed63d5` plus two things." WITH "The posted commit differs from `2aed63d5` in two places."
- REPLACE "The build ran `rpmbuild -bb` of `rpm_spec/core-dom0.spec.in` in a Fedora 41 container with the build dependencies of the package." WITH "The build ran `rpmbuild -bb` on `rpm_spec/core-dom0.spec.in` in a Fedora 41 container with the package build dependencies."
- REPLACE "A backup to a qube hangs forever when the backup fails while writing to that qube." WITH "A backup to a qube hangs indefinitely if it fails while writing to the target."
- REPLACE "On an error, `Backup.backup_do()` waited for the `qubes.Backup` service of the target to exit before it closed the stdin of that service." WITH "On an error, `Backup.backup_do()` waited for the target's `qubes.Backup` service to exit before closing its stdin."
- REPLACE "That happens when the target qube failed, or when writing to a local file failed." WITH "That happens when the target qube or a local file write fails."
- REPLACE "The commands use the full names of the test qubes. The target ends in -dest, the running qube in a file pool in -hang, and an ordinary qube in -ok." WITH "The commands use full qube names ending in -dest for the target, -hang for the running qube in a file pool and -ok for an ordinary qube."
- REPLACE "The machine was real hardware with Qubes OS 4.3.2." WITH "The machine ran Qubes OS 4.3.2 on bare metal."
- REPLACE "The test ran on 12 Dec 2026 on Qubes OS 4.3.2 running as a KVM guest, with dom0 packages built from `main`." WITH "The test ran on 12 Dec 2026 on Qubes OS 4.3.2 under KVM, with dom0 packages built from `main`."
- REPLACE "two earlier attempts, kept for completeness." WITH "two earlier attempts."
- REPLACE "The two Qubes OS 4.3.2 systems ran nested under KVM: A and B (`labA` and `labB` in folder names)." WITH "Systems A and B (`labA` and `labB` in folder names) ran Qubes OS 4.3.2 nested under KVM."
- REPLACE "Time rule A had left when the system went to sleep, s" WITH "Time left on rule A at suspend, s"
- REPLACE "Packets that only rule A allowed, reaching the upstream qube after the end of A" WITH "Packets allowed only by rule A that reached the upstream qube after A expired"
- REPLACE "The first form of the commit selected the qubes with a `getattr` test instead of the two `isinstance` lines, and the two calls it makes are the same." WITH "The first form used `getattr` instead of the two `isinstance` lines to select qubes. Both forms make the same two calls."
- REPLACE "These runs came first, and they give the same result for QubesDB." WITH "These earlier runs give the same QubesDB result."
- REPLACE "The second and third columns are the first form too: its first run, and a run with a client that has 82 rules." WITH "The second and third columns also use the first form: its first run and a client with 82 rules."
- REPLACE "The test ran the workaround 101.6 s after the wake-up, and that is what removed the rule there." WITH "The test ran the workaround 101.6 s after wake-up. It removed the rule."
- REPLACE "A temporary rule whose end is still ahead at the wake-up keeps working and ends on time" WITH "A rule still valid at wake-up keeps working and expires on time"
- REPLACE "A temporary rule without any suspend ends at its end time (first form of the commit)" WITH "Without suspend, a temporary rule expires on time (first form of the commit)"
- REPLACE "The test ran on 12 Dec 2026 on Qubes OS 4.3.2 running as a KVM guest, and the log is" WITH "The test ran on 12 Dec 2026 on Qubes OS 4.3.2 under KVM. The log is"
- REPLACE "With the filter, the features-request handlers of qubesd itself still run." WITH "With the filter, qubesd still runs its features-request handlers."
- REPLACE "The boundary and normal use, on the build with the change:" WITH "Boundary and normal-use checks with the change:"
- REPLACE "The table measures latency of `qubes.GetRandomizedTime` calls from an unrelated qube." WITH "The table shows `qubes.GetRandomizedTime` latency from an unrelated qube."
- REPLACE "During the refused request, that probe completed 75 samples with a median of 26 ms and a maximum of 61 ms" WITH "During the refused request, the probe took 75 samples, with a median of 26 ms and a maximum of 61 ms"
- REPLACE "The stock package and the reverted build let the HVM keep sending through the old net qube, and the change refused the switch." WITH "Stock and reverted builds kept sending through the old net qube. The patched build refused the switch."
- REPLACE "`NetVMMixin.check_netvm_change()` holds the checks that decide whether a netvm change can happen now, and it changes nothing." WITH "`NetVMMixin.check_netvm_change()` checks whether netvm can change now without modifying any state."
- REPLACE "The loop processes qubes in name order, so it handles them first." WITH "The loop handles them first, in name order."
- REPLACE "It stands in for Windows without the network driver of the Qubes Windows Tools, and no Windows guest was run." WITH "It stands in for Windows without the Qubes Windows Tools network driver. No Windows guest ran."
- REPLACE "That is a separate problem of the `default_netvm` loop on runtime failures, which was there before, not a refusal, and this change doesn't address it." WITH "That is a separate, pre-existing runtime failure in the `default_netvm` loop, not a refusal. This change doesn't fix it."
- REPLACE "The test ran on Qubes OS 4.3.2 running nested under KVM, and the logs are" WITH "The test ran on Qubes OS 4.3.2 nested under KVM. The logs are"
- REPLACE "The first fix made qubesd refuse the switch while the emulated card was in use." WITH "The first fix blocked the switch in qubesd while the emulated card was in use."
- REPLACE "The HVM is test-hvm. The net qubes are test-fwa and test-fwb." WITH "The HVM is test-hvm, and its net qubes are test-fwa and test-fwb."
- REPLACE "The parts that aren't tests also apply cleanly to `release4.3`." WITH "The fixes also apply cleanly to `release4.3`."
- REPLACE "The file live/11a is the first run after an earlier version of the patch, which compared the `bytes` returned by xenstore with a `str`. It is kept because it shows why the final patch encodes and decodes." WITH "live/11a shows the first run with an earlier patch that compared xenstore `bytes` with a `str`. This explains why the final patch encodes and decodes."
- REPLACE "Runs 1 and 3 (stock and reverted) share a column because every result matched. The table uses three tag suffixes:" WITH "Runs 1 and 3 (stock and reverted) had identical results and share a column. Tag suffixes:"
- REPLACE "These kept working with the change, in run 2:" WITH "These still worked in run 2:"
- REPLACE "The evidence is a harness test with pytest in a Fedora 41 container. It ran against the upstream `systemstate.py` and `algo.py` of qmemman." WITH "A pytest harness ran in a Fedora 41 container against the upstream `systemstate.py` and `algo.py` of qmemman."
- REPLACE "Nothing was tested live on bare metal." WITH "No live bare-metal test ran."
- DELETE "The backend determines the effect."
- REPLACE "There was one package swap, on 12 Dec 2026 from 16:54:48 to 16:56:15 UTC." WITH "The single package swap ran on 12 Dec 2026 from 16:54:48 to 16:56:15 UTC."
- REPLACE "the 4 tests that look for the leftover datasets" WITH "the 4 tests for leftover datasets"
- REPLACE "This is the second version of this proof. The first version (`248e3967` in the tracker) tested `c6023498`." WITH "The first version of this proof (`248e3967` in the tracker) tested `c6023498`."
- REPLACE "The one thing it checked that `TC_10` does not is the guard that skips the pool container itself, which no current caller passes." WITH "Only the guard that skips the pool container lacks `TC_10` coverage. No current caller passes the container itself."
- REPLACE "Each part of the fix has a test that fails without it. These are scratch mutants, not committed" WITH "Each test below fails when its part of the fix is removed. The mutants were not committed"
- REPLACE "The first proof's live runs used the same `zfs.py` as this commit." WITH "The earlier live runs used the same `zfs.py`."
- REPLACE "In the logs the names of the test qubes begin with `e2e-l4-`, and the rest names the role: cl is the client and up the upstream qube." WITH "In the logs, the suffix after `e2e-l4-` identifies each qube: cl is the client and up the upstream qube."
- REPLACE "Only unit tests covered the other two parts of the PR. They are IPv6 link-local `%zone` addresses and the Qubes virtual DNS addresses in `is_blocked()`." WITH "Only unit tests covered the other two changes: IPv6 link-local `%zone` addresses and Qubes virtual DNS addresses in `is_blocked()`."

### Reader

1. This updates 26 test records for Qubes OS changes, mostly in qubes-core-admin. It explains what each test demonstrated, which revision it covered, and whether the proposed fix has since changed or been withdrawn.

2. Maintainers and users following older proof links can mistake a test of an earlier revision for evidence about the current PR. In one case, the audit had also classified intended backup restore behaviour as a security issue.

3. The revised pages put the observed behaviour and test results first, link newer records, distinguish live tests from unit tests and harnesses, and identify what was not tested. The `default_dispvm` report now opens with its withdrawal and the maintainers' reasons.

4. Keeping the original records preserves the evidence behind existing links. Pointing readers to newer tests makes it possible to check the current change without losing the history of what was actually tested.

5. I'd check that the revision links resolve, that the dated PR statuses are accurate, and that the rewritten results agree with the original logs. Three claims deserve particular attention:

   - #1022 says the daemon started the GUI, but the test observed only the decision to start it. `qubes-guid` failed under Xvnc.
   - #1036 reports removal from QubesDB after 0.9 seconds. The firewall took 29.6 seconds to apply the change, and 21 packets still passed. I'd want that distinction in the opening paragraph.
   - The PCI page says live detach fails for every kind of qube. The recorded tests cover HVM and PV qubes. What supports the broader claim?

6. I would have skipped these sentences on a first pass, particularly where the adjacent table or paragraph already gives the information:

   - “This test used an earlier PR head.”
   - “This page tested an earlier head of the PR.”
   - “The script used that template:”
   - “Both answers are accepted.”
   - “The error path in `qubes/backup.py` gains 10 lines and loses 4, half of them comments.”
   - “Earlier core-dom0 proofs here used the same method.”
   - “The fix is in qubesd.”
   - “Every check passed.”
   - “These earlier runs give the same QubesDB result.”
   - “The second and third columns also use the first form: its first run and a client with 82 rules.”
   - “It is unsigned here.”
   - “A PR commit would be this tree, signed: compare the tree hash, which signing does not change.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.”

7. There is no “Testing and verification” fold in the supplied text. The test results are already visible. I'd follow the linked logs for the three claims above and leave the withdrawn security rationale collapsed.
