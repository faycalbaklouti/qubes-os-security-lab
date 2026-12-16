# Council FINDINGS-EXP-U62, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose-r3.patch: openai/gpt-6.3-astra | 36 cuts applied, 0 not found | - | - | 68 s |
| reader docs-prose-r3.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose-r3.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U62/round-3/cut-docs-prose-r3.patch` (36 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "the updater half of (b) is downgraded, because no qube or UpdateVM can send the updater such bytes, as the [audit notes](../../docs/audits/exp-u62-2026-12-15.md) show." WITH "the [audit notes](../../docs/audits/exp-u62-2026-12-15.md) downgrade the updater half of (b): neither a qube nor the UpdateVM can send it such bytes."
- REPLACE "No qube that is being updated can put escape sequences or other non-printable bytes into dom0 through the update command for qubes or the Qubes Update window." WITH "A qube being updated can't send escape sequences or other non-printable bytes to dom0 through `qubes-vm-update` or the Qubes Update window."
- REPLACE "Two models ran separate harnesses on different machines. The first ran on a bare-metal Qubes OS 4.3.2 machine with KSM off. The second, a re-check, ran on Qubes OS 4.3.2 in a KVM guest, with KSM off in dom0 and on at the host." WITH "Two models ran separate harnesses on Qubes OS 4.3.2: first on bare metal with KSM off, then in a KVM guest with KSM off in dom0 and on at the host."
- REPLACE "The source of both branches was read for every path, and nothing was fuzzed." WITH "Both branches were reviewed for every path, without fuzzing."
- REPLACE "The 12 probe lines with a fake prefix of the template or dom0 all arrived under the prefix of the standalone, and the template got only its own status lines." WITH "All 12 fake template or dom0 prefixes appeared under the standalone's prefix. The template got only its own status lines."
- REPLACE "No release tag contains the commit, and `release4.3` doesn't have it." WITH "Neither a release tag nor `release4.3` contains the commit."
- REPLACE "It shows with a stand-in that fails with exit code 24 and with the real agent, which fails with exit code 23 without network." WITH "Both the stand-in (exit 24) and the real agent without network (exit 23) showed this."
- REPLACE "The first run predicted failed removals because `qui/tray/updates.py` mixes objects and names. But a `QubesVM` compares equal to its name and has the same hash." WITH "Mixing objects and names in `qui/tray/updates.py` doesn't prevent removals: a `QubesVM` compares equal to its name and has the same hash."
- DELETE "The backup-restore part of the entry and its `qvm-template-gui` half weren't re-checked."
- REPLACE "Lines of the agent log are copied into the dom0 log of that qube without dom0's timestamps. So a qube can add lines there that look like dom0's entries, in printable ASCII." WITH "dom0 copies agent log lines into the qube's own log without adding timestamps. A qube can therefore imitate dom0 entries in printable ASCII."
- REPLACE "The first run said the bug of finding 3 hadn't been reported. The output in #9449 already shows it, though nobody reported it as a bug." WITH "Finding 3 appears in the output in #9449, though nobody reported it as a bug."
- REPLACE "From the source, the re-check found that text of one qube could land under the prefix of another only if that other qube ends with a line over 8 KiB. This wasn't tested." WITH "Source review suggests one qube's text could appear under another's prefix only if the latter ends with a line over 8 KiB. This wasn't tested."
- REPLACE "A failed qube update, run with the no-progress and show-output options, prints the standard output of the qube twice and drops its error output. So the message that says why the update failed never appears. This happens with the 4.3.26 package of Qubes OS 4.3.2, and the command is `qubes-vm-update --no-progress --show-output`." WITH "On Qubes OS 4.3.2, `qubes-vm-update --no-progress --show-output` (4.3.26) prints a failed update's stdout twice and drops stderr, hiding the reason for failure."
- REPLACE "The first run, on a bare-metal machine with KSM off, showed the same pattern with its own stand-in (`first-run/error_exit_noprog_show__*.stdout`)." WITH "The first run reproduced this with its own stand-in (`first-run/error_exit_noprog_show__*.stdout`)."
- REPLACE "On `main`, the copy helper of the same class, `_copy_file_from_dom0()`, already passes the two streams separately." WITH "On `main`, the same class's `_copy_file_from_dom0()` passes the streams separately."
- REPLACE "The dom0 log of the qube doesn't make up for the lost stream: on 4.3.26 it says `Refreshing failed with code: 1` but not why" WITH "On 4.3.26 the qube's dom0 log says `Refreshing failed with code: 1` but not why"
- REPLACE "You see this only when an update fails in a run with both `--no-progress` and `--show-output`." WITH "Only failed updates with both `--no-progress` and `--show-output` are affected."
- REPLACE "The results of the stand-in runs are in the [results file of the filtering record][standin]." WITH "The [filtering record][standin] has the stand-in results."
- REPLACE "This is a difference in the agent and doesn't change the result." WITH "The agent difference doesn't affect the result."
- REPLACE "A qube that is being updated can't put escape sequences or other bytes outside printable ASCII into the terminal or the update logs of dom0, or into the output the Qubes Update window reads." WITH "A qube being updated can't send escape sequences or other bytes outside printable ASCII to dom0's terminal, update logs or Qubes Update window input."
- DELETE "The qube ran a stand-in update agent that printed terminal escapes, C0 and C1 controls, invalid UTF-8 and lines that name another qube."
- REPLACE "The default mode prints progress bars only, so no probe line reached the terminal there. The counts include only marked lines. The 56 include the template's two benign lines." WITH "Default mode showed only progress bars. The counts cover marked lines only, including the template's two benign lines among the 56."
- REPLACE "The attribution check found all 12 fake template or dom0 prefixes under the standalone's own prefix." WITH "All 12 fake template or dom0 prefixes appeared under the standalone's prefix."
- REPLACE "The first run, on a bare-metal machine with KSM off, used its own stand-in on a terminal and over pipes, from a StandaloneVM and a TemplateVM." WITH "The first run used its own stand-in in a StandaloneVM and a TemplateVM, on a terminal and over pipes."
- REPLACE "The escape sequences around the stdout bytes are the red colour that `qvm-run` adds itself when it filters" WITH "`qvm-run` adds the red colour escapes around stdout when filtering"
- REPLACE "The whole `qubes-dom0-update` flow wasn't run, because that needs a change of the global UpdateVM." WITH "Testing the full `qubes-dom0-update` flow would require changing the global UpdateVM."
- REPLACE "On the main branch of qubes-desktop-linux-manager, the Qubes Update window stalls when a qube being updated prints a line of about 64 KiB." WITH "The Qubes Update window on qubes-desktop-linux-manager's `main` branch stalls when a qube prints a line of about 64 KiB."
- REPLACE "The first run, on a bare-metal machine with KSM off, got the same exception in its first and last arms, which ran the unchanged `main` code" WITH "The first run got the same exception in its first and last arms, both on unmodified `main`"
- REPLACE "Its two middle arms passed, but they ran a patched copy of the window code that wasn't kept. Those results aren't reproducible and don't count as a tested fix." WITH "The two middle arms passed with a patch that wasn't kept. The results aren't reproducible and don't count as a tested fix."
- REPLACE "That reader has a default limit of 64 KiB, and the window keeps it" WITH "The window uses the reader's default 64 KiB limit"
- REPLACE "The 4.3.26 window reads each stream in its own thread with blocking reads, which have no line limit." WITH "The 4.3.26 window uses blocking reads without a line limit, one thread per stream."
- REPLACE "Neither wrapper was kept. These two files, written for this page, do the same:" WITH "Neither wrapper was kept. These are equivalent replacements:"
- REPLACE "The claim was that the updates tray of qubes-desktop-linux-manager mixes qube objects and names, so deleted or up-to-date qubes stay in its lists." WITH "The claim was that mixing qube objects and names leaves deleted or up-to-date qubes in the tray's lists."
- REPLACE "A live check against a real qube, with the 4.3.26 and the `main` tray code, showed every add paired with a remove." WITH "In a live check on 4.3.26 and `main`, every added entry was removed."
- REPLACE "Without running the code, the first run inferred that membership tests and removals fail across types." WITH "The first run inferred, without testing, that membership checks and removals fail across types."
- REPLACE "Steps 1 and 3 store an object in one set and a name in the other, and steps 2, 4 and 6 still empty both sets." WITH "Steps 2, 4 and 6 empty both sets despite the mixed types in steps 1 and 3."

### Reader

1. **What is this about?**

This audit checks what a qube being updated can display in dom0 and whether it can impersonate another qube. It documents two functional bugs, refutes a suspected tray bug and corrects an earlier claim about invalid UTF-8 crashing the updater.

2. **What goes wrong today, and for whom?**

Users running `qubes-vm-update --no-progress --show-output` on 4.3.26 can lose the error explaining why an update failed. On `main`, they see both output streams twice. Users of the unreleased `main` updater can also get stuck on the progress page with Next disabled when a qube prints a line of about 64 KiB.

3. **What does the change do?**

It adds audit notes and four proof pages, and corrects Finding 06(b) in the historical audit. It documents the affected versions, reproduction steps, evidence and limitations. It doesn't change the updater or fix either bug.

4. **Why this approach?**

The two runs distinguish released behavior from regressions on `main`. The historical correction preserves the original finding while explaining why its assumed input path doesn't work. The two confirmed bugs stay in the tracker because the audit found no security impact.

5. **What would you check or ask before merging?**

- Does the filtering claim distinguish `qubes-vm-update` from `qubes-dom0-update` clearly enough? The latter's filter explicitly passes four control characters, and the full UpdateVM flow wasn't tested.
- Can the findings table qualify the attribution result as applying to the tested cases? The simultaneous-output case remains untested.
- Why does the stall record say “No fix was tested” when it also describes two passing runs with a discarded patch? Those are different from having no reproducible fix.
- Are the linked logs, scripts and replacement wrappers sufficient to reproduce the results? I'd particularly check the GUI runs because the screenshots aren't published and the original wrappers weren't retained.
- Does the historical finding still read as an active updater vulnerability to someone who reads only its heading and original source citations?

6. **Which sentences did I skim or would I have skipped?**

I would have skipped these on a first pass, including their repeated occurrences across the proof pages:

- “The [audit notes](../../docs/audits/exp-u62-2026-12-15.md) list the other results.”
- “The files use same-length substitutes for qube names and lab paths to preserve byte counts.”
- “The files use a same-length substitute for the lab's qube name.”
- “The second run used independently written probes.”
- “The first run, with other probes, found the same on a terminal and over pipes.”
- “Finding 3 appears in the output in #9449, though nobody reported it as a bug.”
- “The first run gave the rule for qube names as `[a-zA-Z0-9_-]`.”
- “That changes nothing for the markup in finding 1.”
- “Cleanup removed all 32 left by the second run.”
- “It also runs the wrapper installer from `poc/` in each qube.”
- “The wrappers sit in the test directory, in `bin-main` and `bin-stock`.”
- “The first runs the copy of the main branch as `python3 -m vmupdate.vmupdate`.”
- “The second runs the installed `/usr/bin/qubes-vm-update`.”
- “`poc/cli_matrix.py` starts the two commands the same way.”
- “On `main`, only the module paths and object addresses differed.”
- “Models used: finding and first run by Gemini 4 Neon, verification run and text by Claude Opus 5.5.”
- “Written with AI assistance.”

7. **Would I open “Testing and verification”?**

There is no collapsed section with that title in the supplied text. I would open the failed-update captures and the G1 and G3 logs to check the two confirmed bugs against their controls. I'd also open the filtering evidence because it supports a correction to an existing finding.
