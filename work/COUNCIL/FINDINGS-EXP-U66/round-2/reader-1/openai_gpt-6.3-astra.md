1. What is this about?

Two live tests of the community OpenBSD 8.0 template for Qubes OS confirmed that tester drop 2 still ships without OpenBSD's base security patches. The automatic update check also fails to start with dom0's defaults. The audit documents seven other findings and checks several features that weren't tested in drop 1.

2. What goes wrong today, and for whom?

People following the tester guide can end up running OpenBSD qubes with known security bugs and no recorded indication that updates are waiting. One missing fix affects the DNS resolver, which processes replies from an untrusted net qube. The audit confirmed the vulnerable code was present but didn't demonstrate an exploit.

On slow systems, installation can also report success even though the template failed to start. In one test, the template needed reinstalling.

3. What does the change do?

It updates the existing advisory and proof pages with live drop 2 results, adds an audit report and three proof pages, and records the upstream report. It corrects several claims from the first run and distinguishes observed failures from suspected ones. It doesn't change the template or fix any of the bugs.

4. Why this approach?

The earlier drop 2 assessment relied on the image and source alone. Running the template on two Qubes systems established which problems persisted in practice and exposed limits in the first run's conclusions. Keeping the individual logs on separate proof pages lets readers check a finding without reading the entire audit.

5. What would you check or ask before merging?

- Does the advisory title's claim that “nothing prompts the template's first update” go beyond the evidence? The missing update flag was observed, but the update widget wasn't.
- Why did drop 2 offer 17 patches rather than 35? The advisory links to an explanation, but I'd check it before accepting the comparison.
- Does the evidence support “the install changed nothing in dom0 beyond the new template”? The results table establishes a narrower claim about the RPM database, key ring and repositories.
- Why does the USB proof say the suspected race is unchanged when the new disassembly covers only two functions? I'd check which parts of that conclusion rely on unchanged source.
- Do the links to the new logs and scripts resolve, and do the cited lines support the claims? In particular, I'd check the install timeout and the distinction between the OpenBSD proxy results and the Linux harness.

6. Which sentences did you skim or would you have skipped?

I would have skipped these repeated statements after their first occurrence:

> The updates proxy is new in drop 2.

> Where the runs disagree, these pages follow the independent second run.

> The drop 2 logs were prepared as the drop 2 notes say.

> It is a cut of the static check log of the second drop 2 run.

> Markers name the sections left out.

> Qube names in the logs are role names.

> KSM was on at both KVM hosts.

> No result here depends on timing or memory.

> Nothing here depends on timing.

> Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, drop 2 live runs by Gemini 4 Neon and Claude Opus 5.5, drop 2 live text by Claude Opus 5.5.

> Models used: finding and first run by Gemini 4 Neon, second run by Claude Opus 5.5, text by Claude Opus 5.5.

> Models used: finding by Gemini 4 Neon, verification by Claude Opus 5.5, text by Claude Opus 5.5.

> Written with AI assistance.

7. Would you open “Testing and verification”? Why or why not?

Yes, but I didn't see a collapsed section with that title in the supplied text. I'd open it to check exactly what the live drop 2 tests established, especially whether the update was installed or merely offered. That distinction matters because the advisory describes a workaround tested only on drop 1.
