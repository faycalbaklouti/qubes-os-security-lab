1. **What is this about?**

The audit covers five community projects for Qubes OS 4.3.2. It identifies one security problem in two Qubes Air policies and documents functional bugs and hardening concerns in RF Swift, qubes-terraform-poc, qubes-task and the Kali installation guides.

2. **What goes wrong today, and for whom?**

A compromised qube allowed to use Qubes Air can bypass dom0's approval prompts and per-target permissions. The gRPC tests demonstrated command execution, file retrieval and access to a desktop socket under a nondefault configuration. The SSH tests demonstrated that calls reached the transport, but no command ran on a remote host.

Users of the other projects encounter misleading installation instructions, broken example policies, a task-listing crash and a Kali upgrade that would remove Qubes packages.

3. **What does the change do?**

It adds two security advisories, an audit report and supporting evidence. The advisories explain how to identify affected configurations, remove the unnecessary policy rules and check the result. The change itself doesn't modify either project's policies.

4. **Why this approach?**

Both policies assume qrexec checks a rewritten call a second time. It doesn't, so legitimate calls don't need the extra permissions. Removing those permissions preserves the intended approval process.

The separate advisories reflect different demonstrated consequences. The audit also explains why the remaining findings don't establish a security boundary violation.

5. **What would you check or ask before merging?**

- Can the opening claims of both advisories be supported with the installed policies and a real remote host? The live tests used hand-written policies, local agents and an SSH stub.
- Does the gRPC workaround preserve approved operations and a complete application-menu synchronization in an installed deployment?
- What does “Their only caller” refer to in Advisory 06? The distinction between the default configuration and the affected configuration needs to be explicit.
- Why does the Terraform audit say the management qube sees only dom0 and itself when the recorded output lists dom0 and the newly created qube?
- Can readers reproduce the offline policy summary without the unpublished input file?
- Does the empty bullet under RF Swift's “Not shown” represent a missing qualification?

6. **Which sentences did I skim or would I have skipped?**

- “The transport script logs in Chinese: 转发 means forwarding.” (Repeated in both advisories.)
- “Its [README][proof-readme] lists the setup, the names and the limits.” (Repeated in both advisories.)
- “The following corrections apply to the first two passes recorded in `work`.”
- “The first pass also wrote patches, which its records keep.”
- “The [audit notes](../../docs/audits/exp-u52-2026-12-14.md) give the verdict.” (Repeated across the proof pages.)
- “The carriage returns of a progress display stay as they were.”
- “Nothing else was changed.” (Repeated across the proof pages.)
- “So is the line in parentheses after the flush.”
- “An offline evaluation doesn't depend on memory or timing, so KSM can't change it.”

7. **Would I open “Testing and verification”?**

Yes. The distinction between a demonstrated policy bypass and an effect on a remote host determines whether the severity ratings are justified. I would also want to see which legitimate operations still worked after removing the rules. There is no section with that title in the supplied text, so I'd follow the evidence links in the two advisories.
