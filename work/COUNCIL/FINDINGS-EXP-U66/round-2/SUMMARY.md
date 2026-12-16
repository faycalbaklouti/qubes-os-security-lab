# Council FINDINGS-EXP-U66, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose-r2.patch: openai/gpt-6.3-astra | 31 cuts applied, 0 not found | - | - | 58 s |
| reader docs-prose-r2.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 49 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose-r2.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U66/round-2/cut-docs-prose-r2.patch` (31 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Like any newly installed template, this one is meant to be updated after the install."
- REPLACE "With the default settings of dom0, the update check of the template doesn't start, so dom0 never records that updates are waiting." WITH "With dom0's defaults, the template's update check doesn't start, so dom0 never records pending updates."
- REPLACE "The tester guide leaves the template in that state, because none of its numbered steps runs `syspatch`." WITH "None of the tester guide's numbered steps runs `syspatch`."
- DELETE "Drop 2 was booted but not updated."
- DELETE "Of 66 files, none equals the copy in the archive."
- REPLACE "A different hash rules out an identical copy of the file in the archive, but it does not show which change is missing." WITH "A different hash shows that the files differ, but not which change is missing."
- REPLACE "Row 4 is about code that is new in drop 2. Row 2 is why dom0 never learns of the missing patches of row 1, so the report covers both." WITH "The updates proxy is new in drop 2."
- REPLACE "Where the two runs disagree, these pages follow the second run, which tried to refute the first on another system." WITH "Where the runs disagree, these pages follow the independent second run."
- REPLACE "Its summary said that all 54 files of the agent package match the source. Its log shows 53 identical, and the 54th, an empty file, was not recovered from the image." WITH "The first run reported 54 matching agent files. Its log shows 53 matches and one empty file it couldn't recover."
- REPLACE "It counted every user call through `doas` that it tried as refused. Five were refused. A sixth, `qubes.GetDate` to `@default`, ran, because the rule set allows exactly that command line." WITH "It reported that `doas` refused all six calls. Five failed. The rules explicitly allow the sixth, `qubes.GetDate` to `@default`, which ran."
- REPLACE "These results apply only to the conditions shown. The [folder of drop 2 checks that held][lc] has the log lines behind each one." WITH "The [drop 2 logs][lc] document each result under the conditions shown."
- REPLACE "What the Qubes update widget shows for the template. That was read in the dom0 code for the report, not seen on a screen." WITH "The update widget's behavior for the template was inferred from dom0 code, not observed on screen."
- REPLACE "The package, the image and the source were read on a Linux host, and drop 2 was not installed or booted. So each row below is image or source evidence only." WITH "The table covers only the package, image and source inspected on Linux before drop 2 was installed or booted."
- REPLACE "53 files of that package were recovered from the image, and all 53 are identical to the source." WITH "All 53 package files recovered from the image match the source."
- DELETE "Drop 2 has four more small items:"
- REPLACE "From that net qube, both runs reached the SSH daemon of the app qube and a listener that the normal user had started." WITH "In both runs the net qube reached the app qube's SSH daemon and a listener started by the normal user."
- DELETE "The app qube presented the host key of its template."
- REPLACE "A drop 2 template ran live in two later runs, with dom0's default settings and `check_updates_vm` set to `True`." WITH "Both live drop 2 runs used dom0's defaults, with `check_updates_vm` set to `True`."
- DELETE "Neither run tried to trigger the race, and it remains unreproduced."
- REPLACE "The user calls through `doas`, which drop 2 turns on by default in app qubes, refused every bad command and target that was tried." WITH "Drop 2 enables `doas` by default in app qubes. It refused every bad command and target tested."
- DELETE "These results cover only the tested paths."
- REPLACE "The findings of the same audit are listed in the [audit notes]" WITH "See the [audit notes]"
- REPLACE "The logs are in `logs/`, unless the row names another folder. The second run's logs are in the folders of the findings that they mainly serve." WITH "Logs are in `logs/` unless linked elsewhere. The second run's logs accompany their main findings."
- REPLACE "The test doesn't show what happens while dom0 has a real microphone with sound on it." WITH "The test says nothing about a live microphone in dom0."
- REPLACE "The network back-end and Xen device patches of the kernel. The first run read them in the patch series, without a saved log, so this page claims nothing about them." WITH "The kernel's network back-end and Xen device patches. The first run read them without saving a log."
- DELETE "These tests ran on drop 2 only."
- REPLACE "In an OpenBSD app qube of drop 2, root can't send a URL to another qube with the Qubes tool for it. `qvm-open-in-vm` stops with `doas: Operation not permitted` and exit code 1, while the normal user gets past that step." WITH "In a drop 2 OpenBSD app qube, `qvm-open-in-vm` exits 1 with `doas: Operation not permitted` when root sends a URL. The normal user gets past that step."
- REPLACE "The URL path could make the call directly when root runs the tool, as the file path does." WITH "For root, the URL path could call directly, as the file path does."
- REPLACE "The proxy forwards a bare line feed in the request line and splits its own log entry at that line feed." WITH "The proxy forwards a bare line feed in the request line and splits its log entry there."
- REPLACE "None of these proposed changes was written, built or tested." WITH "None was written, built or tested."
- DELETE "None was shown."

### Reader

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
