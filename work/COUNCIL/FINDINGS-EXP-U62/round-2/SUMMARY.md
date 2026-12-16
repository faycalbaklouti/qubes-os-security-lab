# Council FINDINGS-EXP-U62, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose-r2.patch: openai/gpt-6.3-astra | 36 cuts applied, 0 not found | - | - | 65 s |
| reader docs-prose-r2.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose-r2.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U62/round-2/cut-docs-prose-r2.patch` (36 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "No qube or UpdateVM can send the updater a byte that isn't valid UTF-8." WITH "Neither a qube nor the UpdateVM can send the updater invalid UTF-8."
- REPLACE "In a re-check on 15 December 2026, a qube that sent invalid UTF-8 on both streams left 0 bytes above 0x7E in the stream the window reads, on 4.3.26 and on `main`." WITH "On 15 December 2026, invalid UTF-8 on both qube streams left 0 bytes above 0x7E in the window's input on 4.3.26 and `main`."
- DELETE "The audit covered the tools below, including the update agent and `qubes.NotifyUpdates`, which lets qubes report pending updates."
- REPLACE "Two runs on two machines, by two models, each with its own harness." WITH "Two models ran separate harnesses on different machines."
- REPLACE "The second, a re-check, ran on Qubes OS 4.3.2 installed in a KVM virtual machine, with KSM off in dom0 and on at the host." WITH "The second ran on Qubes OS 4.3.2 in a KVM guest, with KSM off in dom0 and on at the host."
- REPLACE "Both updated a throwaway StandaloneVM and TemplateVM, which ran a stand-in in place of the update agent that dom0 copies in." WITH "Both updated a throwaway StandaloneVM and TemplateVM that replaced the update agent copied in by dom0 with a stand-in."
- REPLACE "The 12 probe lines with a fake prefix of the template or dom0 all arrived under the prefix of the standalone, and the template got only its own status lines." WITH "All 12 lines with fake template or dom0 prefixes kept the standalone's prefix. The template got only its own status lines."
- REPLACE "It shows with a stand-in that fails with exit code 24 and with the real agent, which fails with exit code 23 without network." WITH "Both the stand-in (exit 24) and the real agent without network (exit 23) showed this."
- REPLACE "The first run inferred that removals fail because handlers in `qui/tray/updates.py` store either a `QubesVM` or its name. But qubesadmin's `QubesVM` compares equal to its name and hashes like it, so they work." WITH "The first run predicted failed removals because `qui/tray/updates.py` mixes objects and names. But a `QubesVM` compares equal to its name and has the same hash."
- REPLACE "The second run called the real handlers of the 4.3.26 and `main` trays with real qubes and real feature changes, and every add was matched by a remove." WITH "With real qubes and feature changes, the tray handlers on 4.3.26 and `main` removed every entry they added."
- REPLACE "Finding 06 of our [historical QSB gap notes][f06], from 30 November 2026, says in part (b) that the Qubes Update window crashes on bytes that aren't valid UTF-8 in the update output of qubes." WITH "Finding 06(b) in our [historical QSB gap notes][f06] of 30 November 2026 says invalid UTF-8 from a qube crashes the Qubes Update window."
- REPLACE "The shared `qubes-vm-update.log` got only lines from dom0, so this stays in the log of the qube itself." WITH "The shared `qubes-vm-update.log` got only dom0's lines."
- REPLACE "The second run left 32 of them and removed them at cleanup." WITH "Cleanup removed all 32 left by the second run."
- REPLACE "The first run said the bug of finding 3 hadn't been reported. The output in #9449 already shows it, though nobody reported it as a bug." WITH "Finding 3 wasn't reported as a bug, but the output in #9449 already shows it."
- REPLACE "A failed qube update, run with the no-progress and show-output options, prints the standard output of the qube twice and drops its error output. So the message that says why the update failed never appears. This happens with the 4.3.26 package of Qubes OS 4.3.2, and the command is `qubes-vm-update --no-progress --show-output`." WITH "On Qubes OS 4.3.2, `qubes-vm-update --no-progress --show-output` version 4.3.26 prints a failed update's stdout twice and drops stderr, hiding the reason for failure."
- REPLACE "On the main branch both streams appear, but every line is printed twice, with both the `:out:` and the `:err:` prefix." WITH "On `main`, every line from both streams appears under both prefixes."
- REPLACE "Status: confirmed in two runs on Qubes OS 4.3.2, not a security issue, `bug:low`." WITH "Status: confirmed in two runs on Qubes OS 4.3.2, `bug:low`."
- REPLACE "After a failed run with these two options, the block of `cfm-d12:err:` lines there repeats the `cfm-d12:out:` block line for line." WITH "After the failed run with both options, `cfm-d12:err:` repeats `cfm-d12:out:` line for line."
- REPLACE "On 16 December 2026 the `main` branch had moved to `3cddca7`, and this function was unchanged there." WITH "On 16 December 2026, `main` at `3cddca7` still had the same function."
- REPLACE "The command `rpm -q qubes-core-dom0-linux` shows the installed version, and 4.3.26 was tested." WITH "Check the installed version with `rpm -q qubes-core-dom0-linux`."
- REPLACE "This record is also the evidence for the [correction of Finding 06(b)][f06]: no qube can send the updater a byte that isn't valid UTF-8." WITH "This supports the [correction of Finding 06(b)][f06]: no qube can send the updater invalid UTF-8."
- REPLACE "The 12 probe lines with a fake `:out:` or `:err:` prefix of the template or dom0 all sat under the prefix of the standalone, as the attribution check in the results file shows." WITH "The attribution check found all 12 fake template or dom0 prefixes under the standalone's own prefix."
- REPLACE "The counts are `high_byte_count` and `probe_seq_counts` in the results file of the first run." WITH "See `high_byte_count` and `probe_seq_counts` in the first run's results."
- REPLACE "The whole `qubes-dom0-update` flow wasn't run, because that needs a change of the global UpdateVM." WITH "Testing the full `qubes-dom0-update` flow would require changing the global UpdateVM."
- REPLACE "Payloads that aren't plain digits were rejected with exit code 1 and the features unchanged." WITH "Non-digit payloads returned exit code 1 without changing the features."
- REPLACE "On the main branch of qubes-desktop-linux-manager, the Qubes Update window stops handling an update when one of the qubes being updated prints a single line of about 64 KiB." WITH "On `main` of qubes-desktop-linux-manager, the Qubes Update window stalls when a qube prints a line of about 64 KiB."
- REPLACE "The second run used the real updater page, qubes and update command in four arms:" WITH "The second run used the real updater page, qubes and update command:"
- REPLACE "The details text of the standalone stayed empty. The template's ended after its first line, with 19 characters against 40 in G2." WITH "The standalone's details stayed empty. The template's stopped after one line (19 characters versus 40 in G2)."
- REPLACE "The capture isn't published, because it also shows the internal names of the test qubes in the lab and the notifications of another test." WITH "The capture is unpublished because it shows lab qube names and another test's notifications."
- REPLACE "The reader raises `ValueError`, and nothing on the way up to the update task catches it. `update_selected()` catches only the error of a failed command." WITH "The reader's `ValueError` escapes the update task because `update_selected()` catches only failed commands."
- REPLACE "Then it calls the method that starts the update command. That is `do_update_selected()` on the main branch and `do_update_templates()` on 4.3.26." WITH "It starts the update with `do_update_selected()` on `main` or `do_update_templates()` on 4.3.26."
- REPLACE "The two wrappers of the run weren't kept." WITH "Neither wrapper was kept."
- REPLACE "The claim was that the updates tray of qubes-desktop-linux-manager stores qube objects in some places and qube names in others. Then a qube that was deleted, or no longer needs an update, would stay in the lists behind the tray's notifications." WITH "The claim was that mixing objects and names leaves deleted or up-to-date qubes in the notification lists of qubes-desktop-linux-manager."
- REPLACE "In qubesadmin, a `QubesVM` object compares equal to its name and has the same hash, so a name and its object match in a set either way." WITH "A `QubesVM` and its name compare equal and have the same hash, so either matches the other in a set."
- REPLACE "The `main` tray module gave the same lines, with its own module paths and object addresses." WITH "On `main`, only the module paths and object addresses differed."
- REPLACE "The check ran in the second run's lab: Qubes OS 4.3.2 installed in a KVM virtual machine, with KSM off in dom0, on 15 December 2026." WITH "The second run used Qubes OS 4.3.2 in a KVM guest with KSM off in dom0 on 15 December 2026."

### Reader

1. **What is this about?**

   This is an audit of what a compromised qube can make dom0 display or record during updates. It documents two functional bugs, refutes a suspected tray bug and corrects an earlier claim that a qube could crash the updater with invalid UTF-8.

2. **What goes wrong today, and for whom?**

   - Users running `qubes-vm-update --no-progress --show-output` on 4.3.26 can lose the reason an update failed. On `main`, they see both output streams twice.
   - Users running the unreleased `main` version of the Qubes Update window can get stuck with Next disabled when a qube prints a 64 KiB line. The released 4.3.26 window finishes normally.

3. **What does the change do?**

   It adds an audit report and four supporting records, and corrects Finding 06(b) in the historical audit. It documents the affected versions, reproduction steps, results and limitations. Neither confirmed bug is fixed by this change.

4. **Why this approach?**

   Two independent runs compare installed packages with `main` and check whether the behavior predicted from source actually occurs. That distinction matters here: the tray's object and name comparisons work, and the updater's strict UTF-8 decoder receives filtered qube output. Both would be easy to misjudge from the individual call sites.

5. **What would you check or ask before merging?**

   - Can the summary distinguish `qubes-vm-update` from the UpdateVM path? The latter explicitly passes BEL, CR, BS and TAB, so the general claim about non-printable bytes is too broad.
   - Can the findings table qualify the attribution result as applying to the tested cases? The notes acknowledge an untested case involving concurrent output on `main`.
   - Can someone reproduce all four GUI runs from the published files? The instructions depend on two wrappers that weren't kept.
   - Can the historical entry state the corrected conclusion directly? Its original description still presents the updater crash as reachable by default, immediately before the correction.
   - I'd check that the linked captures, scripts and logs are present and support the reported results, particularly the comparison between the two GUI versions and the real-agent failure.

6. **Which sentences did I skim or would I skip?**

   These repeat information already established elsewhere in the report or supporting records:

   > The second run used independently written probes.

   > Finding 3 wasn't reported as a bug, but the output in #9449 already shows it.

   > The audit notes list the other results.

   > The files use same-length substitutes for qube names and lab paths to preserve byte counts.

   > It also runs the wrapper installer from `poc/` in each qube.

   > The wrapper replaces `/usr/bin/python3`.

   > Root in a template or standalone can do the same, so the stand-in plays a compromised qube.

   > dom0's code stays unchanged.

   > `poc/cleanup.sh` removes the qubes and the policy file.

   > On `main`, only the module paths and object addresses differed.

   > Steps 1 and 3 store an object in one set and a name in the other.

   > Steps 2, 4 and 6 still empty both sets.

   I'd also skim the repeated setup tables after reading the first one, returning to them only to check a version or reproduce a result.

7. **Would I open “Testing and verification”?**

   Yes. The correction to an existing finding makes the evidence particularly important. There is no fold with that exact title in the supplied text. I'd open the captured output for the failed update and the G1 and G3 GUI logs, then check the filtering record for the limits of the corrected claim.
