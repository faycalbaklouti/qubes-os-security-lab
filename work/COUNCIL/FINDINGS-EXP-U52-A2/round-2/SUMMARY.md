# Council FINDINGS-EXP-U52-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 31 cuts applied, 0 not found | - | - | 60 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 55 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U52-A2/round-2/cut-docs.patch` (31 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The qube addresses its call to the relay instead of the RemoteVM, and names the RemoteVM and the service in the argument of the call." WITH "The qube calls the relay, naming the RemoteVM and service in the argument."
- REPLACE "The tests showed the bypass on bare-metal Qubes OS 4.3.2, with the released v0.2.3 binaries." WITH "The bypass worked on bare-metal Qubes OS 4.3.2 with the v0.2.3 release binaries."
- DELETE "The defaults have neither."
- REPLACE "Rating: medium. The bypass defeats the prompt and the grants for each target that the project relies on, but only in a setup that changes the defaults as above." WITH "Rating: medium. Bypassing prompts and per-target grants requires the nondefault setup above."
- REPLACE "So what a direct call really skips is the prompt and the grants for each target, not a tag." WITH "A direct call skips the prompt and per-target grants, not a tag."
- DELETE "The desktop stream is different."
- DELETE "The change was tested as a policy change:"
- REPLACE "The 141 tests of qubes-salt-config pass with and without those lines." WITH "All 141 qubes-salt-config tests pass with or without those lines."
- REPLACE "In the policy these are the qubes with the tag `remote-work`." WITH "The policy identifies them by the `remote-work` tag."
- REPLACE "The remote Qubes host behind the SSH transport applies its own policy to the call." WITH "The remote Qubes host applies its own policy."
- REPLACE "The readme of qubes-air also points to qubes-salt-config, not to this script, as the current way to install." WITH "The qubes-air README recommends installing through qubes-salt-config rather than this script."
- REPLACE "The shipped file has two such rules. You may be affected if one of them is this line:" WITH "You may be affected if either shipped rule matches this line:"
- REPLACE "Delete that line. Keep the deny that follows it, on line 71." WITH "Delete line 68 and keep the deny on line 71."
- REPLACE "The audit of five community tools and template recipes for Qubes OS found one security problem, in the Qubes Air projects, and bugs that are not security issues in the other four." WITH "The audit found one security problem in Qubes Air and non-security bugs in the other four projects."
- REPLACE "The security problem sits in two policy files of one maintainer, so it has two pages:" WITH "Two policy files from the same maintainer are affected:"
- DELETE "The audit ran in three passes on 14 December 2026."
- REPLACE "The first two passes kept their records in this repository's copy of the lab working files, in the `work` folder. Where those records differ from these pages, this list says how." WITH "The following corrections apply to the first two passes recorded in `work`."
- REPLACE "The first pass also read the following and found nothing to report. They were not read again for this page." WITH "Only the first pass checked the following and found no further problems."
- REPLACE "In this run the release RPM, installed in a template the way the script installs it, did stay: an AppVM based on that template had `/usr/bin/rfswift` 4.1.1." WITH "After installing the release RPM as the script does, the template's AppVM had `/usr/bin/rfswift` 4.1.1."
- DELETE "The run installed the RPM with `dnf`. It didn't run `get_rfswift.sh`."
- REPLACE "The check of the provider runs qrexec's policy parser, and it accepted both lines." WITH "The provider's qrexec policy parser accepted both lines."
- REPLACE "The policy that log 2 ran with isn't in the log." WITH "Log 2 omits the policy used."
- REPLACE "A simulation of that step would remove 17 packages. Three of them are Qubes packages, among them the one that connects the template to Salt management and the one that a qube needs to download dom0 updates." WITH "The simulation listed 17 packages for removal, including three Qubes packages, two of which support Salt management and dom0 update downloads."
- REPLACE "No connection to sshd was tried, from the net qube or from anywhere else." WITH "No connection to sshd was tried."
- REPLACE "The full upgrade was not run for real, so the effect of the removals on Salt management and on updates was not tried." WITH "The simulated upgrade didn't test how the removals affect Salt management or updates."
- REPLACE "The first pass of the audit evaluated the policy offline, with qrexec's own policy parser, on a nested Qubes OS 4.3.2 test machine." WITH "The first pass used qrexec's policy parser offline on nested Qubes OS 4.3.2."
- REPLACE "No qube was started and no call was made, so this shows policy decisions only." WITH "No qube was started or call made."
- REPLACE "This repository's copy of the lab working files, in the `work` folder, has it as `policy-matrix-results.json`." WITH "The full output is in `work/policy-matrix-results.json`."
- REPLACE "The [setup page](https://qubes.3isec.org/tasks.html) of unman's qubes-task has the user add a repository to dom0 that isn't limited to his task packages." WITH "The [qubes-task setup page](https://qubes.3isec.org/tasks.html) adds unman's repository to dom0."
- DELETE "dom0 would still check the signature of such a build."
- REPLACE "The audit kept only the file lists, so it didn't compare the contents with those reports, and it filed nothing new." WITH "Only file lists were saved, so the audit neither compared contents nor filed a new report."

### Reader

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
