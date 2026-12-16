1. This is an audit of five community tools and guides for Qubes OS 4.3.2. It found one authorization flaw shared by two Qubes Air policy files, plus several functional bugs and hardening opportunities in the other four projects. The report also corrects earlier findings that the tests didn't support.

2. Qubes Air users can lose control over which remote operations require their approval. In a nondefault gRPC setup, a compromised caller qube can bypass prompts and per-target grants for operations the agent permits. With SSH, the bypass was demonstrated only as far as the relay. The remote host still applies its own policy.

   Other users can encounter an unexpectedly persistent RF Swift installation, unusable Terraform policy examples, a crashing `qubes-task list`, or a Kali upgrade that would remove Qubes packages.

3. The change adds two advisories, an audit report, proof pages, logs and inventories. It documents how to identify affected installations and remove the unnecessary policy rules. It doesn't change the upstream software or installed policies.

4. Both policies assume qrexec checks authorization a second time after rewriting a RemoteVM request. It doesn't. Removing the redundant permissions closes the unintended path while keeping legitimate requests working. Separate advisories make sense because the affected configurations and demonstrated consequences differ.

5. I'd check three things before merging:

   - Do the linked Qubes Air proofs establish that the hand-written live policies match the relevant behavior of the shipped policies?
   - Can the SSH advisory's opening claim be narrowed to what the stub demonstrated? Sending a request to the relay and executing it remotely are different outcomes.
   - Can the six RPM signatures be attributed to the signing key as confidently as the audit table suggests? The package inspection log says `NOKEY` for all six. Only the task manager has a separate successful verification in dom0.

6. I would have skipped these sentences, including their repeated occurrences:

   > The audit ran in three passes on 14 December 2026.

   > The second pass challenged every finding.

   > Its [README][proof-readme] lists the setup, the names and the limits.

   > The [audit notes](../../docs/audits/exp-u52-2026-12-14.md) give the verdict.

   > The offline evaluation depends on neither memory nor timing.

   > Nothing else was changed.

   > The output follows them, on the same line or the next.

7. There is no collapsed “Testing and verification” section in the supplied text. I would open the linked Qubes Air proof pages because the distinction between live execution, parser decisions and stand-ins determines how much of each advisory I can accept.
