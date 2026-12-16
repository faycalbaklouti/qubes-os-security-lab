# Council FINDINGS-EXP-U45-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-2

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 42 cuts applied, 0 not found | - | - | 66 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U45-A2/round-3/cut-docs-prose.patch` (42 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The Salt test showed a paranoid restore creating a hidden qube with that name on Qubes OS 4.3.2 with the same restore code. This test used `qvm-create`."
- DELETE "Root access was confirmed, but theft of variables or secrets wasn't."
- REPLACE "The source indicates this path is unaffected. It wasn't tested." WITH "This path appears unaffected from the source alone."
- REPLACE "Any other class under such a name, or a disposable you didn't start, is the case this page is about." WITH "Check any other class or disposable you didn't start."
- DELETE "In the test the planted qube was an `AppVM` based on the test template."
- REPLACE "The live result above is for the tested patch only." WITH "Only the original patch ran live."
- DELETE "Split GPG exists to protect the vault from such a client."
- REPLACE "The effect shown here, another client accepting the key, needs two or more clients on one vault." WITH "Another client can accept the key only if the vault is shared."
- REPLACE "Three proof screenshots show the source qube, operation and sole target." WITH "Three screenshots show the source, operation and sole target."
- DELETE "Those are the two security issues."
- DELETE "A second run checked every claim against the source and logs, repeated the split GPG policy evaluation independently and corrected two claims."
- REPLACE "confirmed for root in the target: live in the first run, and by the second run from the source and the first run's logs (its own live attempt failed on memory); the claim that the planted qube also obtained the target's variables and vault secrets was dropped, as the logs show no such file" WITH "root confirmed live, then checked against source and logs; the second live attempt ran out of memory. No files showed theft of variables or vault secrets"
- REPLACE "confirmed: live in the first run, and by the second run's own policy evaluation; the framing corrected: Qubes OS 4.3 ships no rule for the import service, so the default is denial, not a prompt" WITH "confirmed live and by independent policy evaluation; Qubes OS 4.3 ships no import rule, so the default is denial, not a prompt"
- REPLACE "The four files the run tried to collect were all missing." WITH "All four expected files were missing."
- REPLACE "None needed new work from this audit." WITH "None needed new work."
- REPLACE "the removed agent went to denied" WITH "the removed agent was denied"
- REPLACE "The one timing measurement, the output filter, ran on the bare-metal host with KSM off." WITH "Only the filter was timed, on bare metal with KSM off."
- REPLACE "The Qubes OS Ansible collection has five functional playbook bugs, none of them a security issue." WITH "The collection has five non-security playbook bugs."
- REPLACE "The same with the patched collection" WITH "The patched collection also failed"
- REPLACE "The template discovery adds a qube that isn't an app qube (a standalone qube, or a named disposable) to the templates group under its own name." WITH "Template discovery adds non-app qubes, including standalone qubes and named disposables, to the templates group under their own names."
- DELETE "`qsvc.yml` turns a string `rc_local_lines` into a list with `split(',')`."
- REPLACE "The logs omit the file contents, so the exact `rc.local.d` text rests on the source." WITH "The file contents weren't logged, so the exact text rests on the source."
- REPLACE "An earlier audit already recorded this in the tracker." WITH "An earlier audit recorded this in the tracker."
- DELETE "This was the first run."
- REPLACE "In arm 2, `work` signed and verified a file with the vault's own key through `qubes.Gpg`, with rc 0, as the normal-use check." WITH "In arm 2, `work` signed and verified a file through `qubes.Gpg` with the vault's own key (rc 0)."
- REPLACE "A second run on another Qubes OS 4.3.2 system (in a KVM virtual machine, qrexec 4.3.15, split GPG 2.0.87) asked the qrexec policy parser what it decides for an import from `personal`, with three policy sets" WITH "A second Qubes OS 4.3.2 system (KVM, qrexec 4.3.15, split GPG 2.0.87) evaluated three import policies for `personal`"
- REPLACE "KSM, which can change timing and memory measurements, was off, and this run makes none." WITH "KSM was off. This run measured neither timing nor memory."
- REPLACE "The proxy strategy of qubes-ansible has four hardening gaps, none of them a security issue under the Qubes OS threat model:" WITH "The four hardening gaps fall outside the Qubes OS threat model:"
- REPLACE "The management qube evaluates administrator-supplied values from dom0's inventory or a task run in dom0, inside the qube that already manages the target." WITH "These values come from the administrator's inventory or a task in dom0 and run in the qube that already manages the target."
- REPLACE "Direct calls on buffers of these sizes, on bare metal with KSM off" WITH "Direct calls on bare metal with KSM off"
- REPLACE "which is not the filter's doing" WITH "before filtering"
- REPLACE "and the `--- 30-qubes-ansible.policy after mid-play shutdown ---` block, which is empty" WITH "and the empty `--- 30-qubes-ansible.policy after mid-play shutdown ---` block"
- REPLACE "The bare-metal attempt of both cases failed before the play started, on a vault file left over from the previous test" WITH "Both bare-metal attempts failed before the play started because the previous test left a vault file"
- REPLACE "The bare-metal attempt failed on the leftover vault file and shows nothing" WITH "The bare-metal attempt failed on the leftover vault file"
- REPLACE "The outputs captured as raw bytes in the control-character test are not included; the readout in `logs/lab-control-characters.log` quotes them." WITH "`logs/lab-control-characters.log` quotes the control-character output; the raw bytes aren't included."
- REPLACE "In arm 2, the same play passed on `clean-target` without a planted qube (`disp-mgmt-clean-target-82a886c9`, rc 0), the normal-use check." WITH "In arm 2, the same play passed on `clean-target` without a planted qube (`disp-mgmt-clean-target-82a886c9`, rc 0)."
- REPLACE "The decisive lines of `logs/baremetal-session.log`:" WITH "From `logs/baremetal-session.log`:"
- REPLACE "Source of qubes-ansible `main` at `81a852b5`, the same code as the shipped 1.4.3 (the file hash in dom0 before the patch, `a6bb867a...`, is the hash of the file at that commit):" WITH "qubes-ansible `main` at `81a852b5` matches the shipped 1.4.3 file in dom0 (both `a6bb867a...` before patching):"
- REPLACE "`patch/qubes-ansible-unique-mgmt-dispvm-tested.patch` is the change that ran in arm 2." WITH "Arm 2 used `patch/qubes-ansible-unique-mgmt-dispvm-tested.patch`."
- REPLACE "It removes the disposable again when a setup step fails." WITH "It removes the disposable if setup fails."
- REPLACE "The four tests in `tests/test_proxy_dispvm_units.py` ran as recorded in `tests/pytest-before-after-reverted.log`." WITH "`tests/pytest-before-after-reverted.log` records the four tests in `tests/test_proxy_dispvm_units.py`."
- REPLACE "A planted qube that is already running when the play starts." WITH "A planted qube running when the play starts."

### Reader

1. **What is this about?**

   The audit found two security problems in optional Qubes Ansible components. One lets a restored qube gain root access to an existing target, and the other lets a split GPG client silently add public keys to a shared vault. The audit also records five playbook bugs and four hardening gaps.

2. **What goes wrong today, and for whom?**

   - Users who restore an untrusted backup in paranoid mode and later run Ansible from dom0 can give a restored qube root access to a target outside the backup. The live test demonstrated root access, but not theft of variables or vault secrets.
   - Users who configure split GPG through the collection let clients import keys without approval. Other clients sharing the vault can then successfully verify signatures made with those keys. GPG still warns that the key is uncertified.
   - Other users of the collection can encounter broken qrexec policies, stale vault assignments, failed playbooks and incorrectly written configuration files.

3. **What does the change do?**

   It adds two advisories, an audit report and supporting proof pages. It documents workarounds and two proposed fixes: creating a fresh management disposable for every play and requiring approval for GPG key imports. The first fix has an untested revision awaiting submission. The second has an open pull request.

4. **Why this approach?**

   Creating a fresh disposable prevents an existing qube from inheriting management privileges merely because its name matches. Asking before importing a key preserves legitimate imports without granting every client permission to change the shared keyring silently. The audit keeps the other findings in the tracker because no user has reported them.

5. **What would you check or ask before merging?**

   - Does the first advisory distinguish clearly enough between the manually created test qube and the actual paranoid restore demonstrated separately in the Salt proof? That distinction belongs near the first claim of live verification.
   - Does the linked evidence support the `git verify-commit` result? The visible trace shows GPG verification but no Git invocation.
   - Can users rely on the hidden-qube check and the restore-tag query in the workaround? Neither was exercised in the described run.
   - Does the revised management-disposable fix have its own test results? The audit table mentions unit tests of both patches, but the proof page describes only the original patch.
   - Can the claim that a missing policy file means the playbook never ran be narrowed? Someone could have removed the file afterwards.
   - Why does the hardening proof list the strategy guard under “found as designed” when the audit records the same behavior as a previously reported finding?

6. **Which sentences did you skim or would you have skipped?**

   I skimmed these repeated explanations and setup details:

   > Both security issues have advisories, [87-MEDIUM-OPTIN][adv87] and [88-LOW-OPTIN][adv88].

   > The same flaw in the Salt stack is [qubes-issues#11412][i11412].

   > The non-security findings stay in this tracker because no user has reported them.

   > These non-security findings stay in this tracker because no user has reported them (verdicts in the [audit notes](../../docs/audits/exp-u45-2026-12-14.md)).

   > The log headers record the boot ID of dom0, `7d2bc330-4258-4091-b649-89b69d795e9c`.

   > The log header records the boot ID of dom0, `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`.

   > This run measured neither timing nor memory.

   > The test qubes carried unique names on the shared host.

   > The host name is `baremetal-dom0`, and nothing else in the logs was changed.

   > Written with AI assistance.

7. **Would you open “Testing and verification”? Why or why not?**

   Yes. I would want to see exactly which version of the management-disposable fix ran live and what the restore test established. I would also check the distinction between successful signature verification and key trust. There is no section titled “Testing and verification” in the supplied text, so I would follow the proof links instead.
