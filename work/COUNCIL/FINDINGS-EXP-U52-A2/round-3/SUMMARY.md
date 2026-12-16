# Council FINDINGS-EXP-U52-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 45 cuts applied, 0 not found | - | - | 70 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 67 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U52-A2/round-3/cut-docs.patch` (45 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The qube addresses its call to the relay instead of the RemoteVM, and names the RemoteVM and the service in the argument of the call." WITH "The qube calls the relay instead, naming the RemoteVM and service in the argument."
- REPLACE "The dom0 policy that the Salt state writes allows that direct call to the relay's gRPC transport service, so the rules for calls to a RemoteVM never apply." WITH "The Salt state allows this direct call to the relay's gRPC transport in dom0 policy, so the RemoteVM rules never apply."
- REPLACE "Qubes Air treats this policy as the only check per caller: the policy file of qubes-air [calls local dom0 the only trusted decision point][air-policy-22]." WITH "Qubes Air relies on this policy alone to check callers and [names local dom0 as the only trusted decision point][air-policy-22]."
- REPLACE "Four direct calls did what the policy says needs a prompt or is denied. dom0 refused all four once the direct allow rule was gone." WITH "Four direct calls bypassed prompts or denials. Without the direct allow rule, dom0 refused all four."
- REPLACE "Rating: medium. The bypass defeats the prompt and the grants for each target that the project relies on, but only in a setup that changes the defaults as above." WITH "Rating: medium. The bypass defeats prompts and per-target grants only with the nondefault setup above."
- REPLACE "The callers come from the setting `remotevm.grpc.csr.allowed_callers`." WITH "`remotevm.grpc.csr.allowed_callers` lists the callers."
- DELETE "The change was tested as a policy change:"
- REPLACE "The [proof page][grpc-proof] has the four calls in all three runs, the decisions of the parser and the results of the project's tests." WITH "The [proof page][grpc-proof] shows all four calls across three runs, the parser decisions and the project test results."
- REPLACE "The policy identifies such qubes by the tag `remote-work`." WITH "These qubes carry the `remote-work` tag."
- REPLACE "Line 68 of the dom0 policy of qubes-air allows that direct call to the SSH transport service on the relay." WITH "Line 68 of the qubes-air dom0 policy allows that direct call to the relay's SSH transport."
- REPLACE "So the call skips the prompt that the same file sets for Exec and Deploy, and the deny for every other service." WITH "This skips the prompt for Exec and Deploy and the denial for every other service."
- REPLACE "The transport handed the calls to a stub in place of `ssh`, so nothing ran on a remote host." WITH "The calls ended at an `ssh` stub. Nothing ran on a remote host."
- DELETE "No effect on a remote host was shown."
- REPLACE "The readme of qubes-air also recommends installing through qubes-salt-config rather than this script." WITH "The qubes-air README recommends qubes-salt-config over this script."
- REPLACE "The comments of the policy file assume a second lookup of the rewritten call ([lines 31-33][policy-31] and [62-65][policy-62]), and line 68 was written for it." WITH "Line 68 assumes a second lookup, as the policy comments explain ([lines 31-33][policy-31] and [62-65][policy-62])."
- REPLACE "The audit of five community tools for Qubes OS found one security problem, in Qubes Air, and non-security bugs in the other four." WITH "The audit found one security problem in Qubes Air and non-security bugs in the other four tools."
- DELETE "The bugs stay in this tracker."
- REPLACE "The security problem sits in two policy files of one maintainer, so it has two pages: [Advisory 06][adv-grpc], rated medium, and [Advisory 07][adv-ssh], rated low." WITH "Two policy files from one maintainer share the flaw: [Advisory 06][adv-grpc] (medium) and [Advisory 07][adv-ssh] (low)."
- REPLACE "The first pass read the code or the guide of each tool and tested parts of each live." WITH "The first pass reviewed each tool's code or guide and tested parts of it live."
- REPLACE "The third pass, called the review on these pages, read the qrexec code and the code of both Qubes Air projects." WITH "The third pass (the review) read the code of qrexec and both Qubes Air projects."
- REPLACE "The two security pages share one cause." WITH "Both flaws have the same cause."
- REPLACE "These corrections apply to the records of the first two passes, which this repository keeps in its `work` folder." WITH "These corrections apply to the first two passes' records in `work`."
- REPLACE "The container of the run used a stand-in Alpine image with the default settings of RF Swift. So it shows those settings, not the user that the images of RF Swift run as." WITH "The run used a stand-in Alpine image. It shows RF Swift's default settings, not which user its own images run as."
- REPLACE "The test template was the Debian 13 template with the sources and the core packages of Kali. The full upgrade ran as a simulation only." WITH "The test used a Debian 13 template with Kali sources and core packages. It only simulated the full upgrade."
- REPLACE "The fix that was tested is the removal of the direct allow rules, on the two advisory pages." WITH "The two advisories describe the tested fix: removing the direct allow rules."
- REPLACE "In this run the release RPM, installed in a template the way the script installs it, did stay: an AppVM based on that template had `/usr/bin/rfswift` 4.1.1." WITH "After the run installed the release RPM as the script does, an AppVM based on the template had `/usr/bin/rfswift` 4.1.1."
- REPLACE "The container shared the network of the qube, had no SELinux separation and got the input devices of the qube, `/dev/uinput` among them." WITH "The container shared the qube's network and input devices, including `/dev/uinput`, and had no SELinux separation."
- REPLACE "The SHA-256 of the release RPM, as log 1 prints it:" WITH "Release RPM SHA-256 from log 1:"
- REPLACE "The first log ends during the RPM transaction. The binary in the AppVM, in log 2, shows that the install finished." WITH "Log 1 ends during the RPM transaction. The AppVM binary in log 2 confirms the install finished."
- REPLACE "Lines that start with `===` or `---` are labels that the test script printed before each step." WITH "The test script prefixes each step with a `===` or `---` label."
- REPLACE "Both fail closed: the provider can't do anything with them." WITH "Both policies fail closed."
- REPLACE "The provider also turns a newline in a rule field of its policy resource into a second rule, and its own check accepts the result." WITH "The provider renders a newline in a policy rule field as a second rule and accepts both."
- REPLACE "The rendered policy of the newline test, from log 2:" WITH "Rendered policy from the newline test (log 2):"
- REPLACE "The first attempt at a create, in log 1, stopped at an `ImportError` in the test setup, not at the policy." WITH "In log 1, the first create failed with a setup `ImportError` before reaching the policy."
- REPLACE "A simulation of that step would remove 17 packages. Three of them are Qubes packages, among them the one that connects the template to Salt management and the one that a qube needs to download dom0 updates." WITH "The simulation showed that the upgrade would remove 17 packages, including three Qubes packages. Two provide Salt management and dom0 update downloads."
- REPLACE "The full upgrade ran only as a simulation (`apt-get -s`), so the template still reports Debian 13 in `os-release`. Installing the Kali packages was real." WITH "The run installed the Kali packages but only simulated the full upgrade (`apt-get -s`), so `os-release` still reports Debian 13."
- REPLACE "The PulseAudio fix of the first post had nothing to fix: the template uses `pipewire-qubes`, and the directories for Kali's PulseAudio files didn't exist." WITH "The first post's PulseAudio fix didn't apply: the template uses `pipewire-qubes` and lacked Kali's PulseAudio directories."
- REPLACE "dom0 allows no call to its Admin API or its policy API from the four main qubes of Qubes Air, and asks for none." WITH "dom0 neither allows nor prompts for Admin API or policy API calls from the four main Qubes Air qubes."
- REPLACE "KSM was on at its host. An offline evaluation doesn't depend on memory or timing, so KSM can't change it." WITH "KSM was on at the host. The offline evaluation depends on neither memory nor timing."
- REPLACE "No qube was started and no call was made, so this shows policy decisions only." WITH "No qubes started or calls ran. These are policy decisions only."
- REPLACE "This repository's copy of the lab working files, in the `work` folder, has it as `policy-matrix-results.json`." WITH "The full output is in `work` as `policy-matrix-results.json`."
- REPLACE "The [setup page](https://qubes.3isec.org/tasks.html) of unman's qubes-task has the user add a repository to dom0 that isn't limited to his task packages." WITH "The [qubes-task setup page](https://qubes.3isec.org/tasks.html) tells users to add unman's repository to dom0."
- REPLACE "The four packages with Salt in `%post` are the ones for admin, cacher, git and mullvad-vpn." WITH "The admin, cacher, git and mullvad-vpn packages run Salt in `%post`."
- DELETE "dom0 would still check the signature of such a build."
- REPLACE "Only the file lists were saved, so the audit neither compared the contents nor filed a new report." WITH "Only file lists were saved, so the audit didn't compare contents or file a new report."

### Reader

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
