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
