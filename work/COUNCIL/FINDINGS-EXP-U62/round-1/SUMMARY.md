# Council FINDINGS-EXP-U62, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 27 cuts applied, 0 not found | - | - | 67 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U62/round-1/cut-docs-prose.patch` (27 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`qubes-dom0-update` passes the output of the UpdateVM through the escape filter of `qvm-run`. That filter turns each byte above 0x7E into `_`." WITH "`qubes-dom0-update` filters UpdateVM output through `qvm-run`, which replaces each byte above 0x7E with `_`."
- REPLACE "The audit covered the tools that carry output from a qube being updated into dom0. They are the update command `qubes-vm-update` with its agent, the Qubes Update window, the updates tray and `qubes-dom0-update`. It also covered the service through which a qube reports pending updates, `qubes.NotifyUpdates`." WITH "The audit covered the tools below, including the update agent and `qubes.NotifyUpdates`, which lets qubes report pending updates."
- REPLACE "The probes of the second run were written independently of those of the first." WITH "The second run used independently written probes."
- REPLACE "With the options `--no-progress --show-output`, a failed update goes through a function that passes `err.output` as both stdout and stderr." WITH "With `--no-progress --show-output`, the failure handler passes `err.output` as both stdout and stderr."
- DELETE "That is only half right."
- REPLACE "The first run read in `qui/tray/updates.py` that some handlers store a `QubesVM` object and others the qube name, and concluded that removals fail." WITH "The first run inferred that removals fail because handlers in `qui/tray/updates.py` store either a `QubesVM` or its name."
- DELETE "The entry now carries a dated correction."
- DELETE ", and 4.3.26 doesn't have it"
- DELETE ", one per qube update,"
- REPLACE "A failed qube update, run with the no-progress and show-output options, prints the standard output of the qube twice and drops its error output on Qubes OS 4.3.26. So the message that says why the update failed never appears. The command is `qubes-vm-update --no-progress --show-output`." WITH "On 4.3.26, `qubes-vm-update --no-progress --show-output` prints stdout twice and drops stderr when an update fails, hiding the reason."
- REPLACE "have the other results of the same audit." WITH "list the other results."
- DELETE "That passes the same text as both stdout and stderr."
- REPLACE "The test qubes and the lab paths had other names in the lab. The files here show names of the same length, so the byte counts still match." WITH "The files use same-length substitutes for qube names and lab paths to preserve byte counts."
- REPLACE "The script `poc/cli_matrix.py` runs these commands, for 4.3.26 and for the copy of the main branch, once with the stand-in and once with the real agent:" WITH "`poc/cli_matrix.py` runs these commands on 4.3.26 and the `main` copy with each agent:"
- DELETE ", which dom0 wrote"
- REPLACE "The 54 and 56 probe lines count the lines that carry a probe marker. The 56 include the two benign lines of the template." WITH "The counts include only marked lines. The 56 include the template's two benign lines."
- REPLACE "It writes the captures, the logs and `results/cli_stand-in_results.json`." WITH "It also writes `results/cli_stand-in_results.json`."
- DELETE ", as said above"
- REPLACE "On the main branch of qubes-desktop-linux-manager, the Qubes Update window stops handling an update when one of the qubes being updated prints a single line of about 64 KiB." WITH "The window stalls on `main` of qubes-desktop-linux-manager when one qube prints a line of about 64 KiB."
- DELETE "It isn't a security issue."
- REPLACE "The second run drove the real updater page with real qubes and the real update command, in four arms:" WITH "The second run used the real updater page, qubes and update command in four tests:"
- REPLACE "The middle arm of that run used a patched copy of the window code that wasn't kept. So its passing result can't be reproduced, and it isn't a tested fix." WITH "The middle arm passed, but its patched window code wasn't kept. The result isn't reproducible and doesn't count as a tested fix."
- REPLACE "Whether Cancel updates or closing the window still works after the stall wasn't tried." WITH "Neither Cancel updates nor closing the window was tested after the stall."
- DELETE "The claim is refuted."
- REPLACE "The first run concluded from the source alone that membership tests and removals between the two types fail. It didn't run the code." WITH "Without running the code, the first run inferred that membership tests and removals fail across types."
- REPLACE "The second run called the real tray handlers with real qubesadmin objects from qubesd while it changed real features of the TemplateVM" WITH "The second run changed TemplateVM features and called the tray handlers with qubesadmin objects from qubesd"
- DELETE ", as the claim said"

### Reader

1. The audit checks whether a qube being updated can manipulate what dom0 displays or records. It corrects an earlier UTF-8 crash claim, documents two updater bugs and rules out a suspected updates tray bug.

2. Users running `qubes-vm-update --no-progress --show-output` lose the error explaining a failed update on 4.3.26 and see duplicated output on `main`. Users of the unreleased GUI on `main` can also get stuck with Next disabled when a qube prints a 64 KiB line.

3. It corrects Finding 06(b) in place and adds audit notes and four evidence pages. It doesn't change the updater or fix either confirmed bug.

4. The existing filters prevent invalid UTF-8 from qubes reaching the updater's strict decoder. The two confirmed bugs stay in the tracker because the audit found no security impact. The tray claim was refuted because qube objects and their names compare equal and have matching hashes.

5. I'd ask for four things before merging:

   - Reconcile the opening claim that no non-printable bytes reach dom0 with the later observation that the UpdateVM filter passes BEL, CR, BS and TAB.
   - Qualify the claim that output can't appear under another qube's name. The audit itself identifies an exception involving concurrent output and a final line over 8 KiB. Was that case tested?
   - Distinguish Qubes OS 4.3.2 from the 4.3.26 package versions throughout.
   - Check that the GUI reproduction works from the published files without the two missing wrappers. Clarify that the full `qubes-dom0-update` path wasn't exercised.

6. I would have skipped these sentences, including their repetitions across the evidence pages:

   - “The first run said the bug hadn't been reported.”
   - “The first run called its result for Finding 06(b) a refinement.”
   - “The re-check downgrades the updater half, as finding 5 says.”
   - “The updates tray keeps its sets right (finding 4, live).”
   - “It stays in this tracker, because we send only security fixes upstream for now.”
   - “The audit notes list the other results.”
   - “The audit notes have the other results of the same audit.”
   - “The test qubes and the lab paths had other names in the lab.”
   - “Status: refuted, not a bug, nothing to send.”
   - “The first run read the tray code in `qui/tray/updates.py` on both branches.”

7. Yes, but there is no “Testing and verification” fold in the supplied text. I'd open the individual trace folds to check the missing stderr and the GUI exception. For the broader filtering and attribution claims, I'd want the evidence behind the exceptions in question 5.
