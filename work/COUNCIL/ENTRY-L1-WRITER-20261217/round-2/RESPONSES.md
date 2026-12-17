# Round 2 responses (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

Cut critic and reader: openai/gpt-6.3-astra. RESULT: clean (0 open reader points). Every cut and every reader answer is answered below.

## issue-title.txt

- Cut DELETE "the ": accepted. The final title is the cut text byte for byte: "Limited sys-gui can assign dom0 PCI devices to qubes it displays [sec:low]".
- Reader answers 1 and 2 restate the lead. Answer 5 asks which restrictions apply, which devices, whether the receiving qube gets the hardware, and whether a fix keeps legitimate device management. The body answers the first two in Brief summary, says in Actual that no device was passed through, and asks the maintainers which local operations a limited interface qube should keep. No change.

## issue-body.md

Cuts: 10 accepted, 2 rejected.

1. "In #11323, limited means the interface qube's pillar omits `admin-global-permissions`.": accepted.
2. "This affects users who enabled sys-gui or its GPU or VNC variant and removed the key.": accepted. Both preconditions stay.
3. "With stock packages, dom0 accepted the assignment and saved it in `qubes.xml`.": accepted.
4. "It also accepted the assignment with `ro`.": accepted.
5. "According to #11323, a limited interface qube": accepted. The quote and its source stay.
6. "dom0 saves both options with the assignment in `qubes.xml`.": accepted. It matches the log (the assigned list and `qubes.xml` show both options).
7. "It can also change `work`'s settings, including its label.": rejected. "It" would point back to the subject of the sentence before, "Assigning the device to `test-gui` itself", not to the interface qube (description skill W7), and the possessive sits on a qube name written as an identifier (W12: never on an identifier). The sentence of this round's input stays: "The interface qube can also change the settings of `work`, such as its label."
8. "The key selects only the global lines.": accepted.
9. "Device calls check policy only for the receiving qube (#11323).": accepted.
10. "One run covered the unset key, `ro` and the control.": accepted.
11. "The excerpts replace the unique qube names on the shared system with `test-gui` and `work`.": accepted.
12. "The policy engine allowed attachment to a running qube, but we didn't test it live.": rejected. "we" goes against W10 (an external contributor doesn't speak as "we"), and "live" blurs the scope: the whole run was live, and only the attach call wasn't made (T7). The sentence of this round's input stays: "Attaching the device to a running qube wasn't run either, but the policy engine allows it."

Reader:
- Answers 1 to 3 restate the lead, who is affected, and that the report asks a question instead of proposing a fix. No gap.
- Answer 4 restates the control run's trade-off. No change.
- Answer 5 asks which operations a working GUI session needs, whether `ro` and a missing key should grant the same local rights, and whether a second run of the formula keeps a restriction. The text asks the first two as its questions and says the formula appends the lines again. No change.
- Answer 6, skimmed sentences: "main has the same lines." stays, because it is the affected-branch fact a maintainer needs to pick the fix target (D3.7 lists affected releases), and the release line of our #11416 carries the same fact ("A build of main behaves the same."). "Related to #11323." is deleted: the text links #11323 three times already (Brief summary, Expected, cause). The disclosure stays.
- Answer 7 asks for the evidence of both setups and of the control. The two plain folds hold those lines. No change.

## proof-README.md

Cuts: all 22 applied cuts accepted. The one cut not found replaced "The script builds each assignment in dom0 with the `DeviceAssignment` class of the installed `qubesadmin`."; the text has that sentence as "Requests: the script builds ...", so it stays as written.

Reader answer 6, skimmed sentences:
- "Calls outside its scope were refused." stays. The refused global and out-of-scope calls show that the limited mode was in effect, which is part of what was shown.
- "The log retains their unique names." stays. PROOF-RULES step 3 asks that the proof README say when excerpts map the unique names of a shared host to role names.
- "KSM was off." stays. The workspace rule says every proof states whether KSM was on where the test ran.
- Deleted: "The test doesn't depend on timing or memory.", "The installed package owns the macro file." (the `rpm -qf` line in the excerpt above it shows that), "The refused create call requested `test-x`.", "`default-dvm` is the default disposable template.", "The `qubesctl` lines keep its terminal color codes.", "Counts come from assistant messages in the session transcripts." and the "Models used:" line, whose models the table in the fold already lists.
- "I also skimmed the repeated command blocks": they are the evidence the page exists for. No change.

Reader answers 1 to 5 restate the page and list questions for a fix, which the issue asks the maintainers. Answer 7 concerns collapsing: the proof page shows its evidence open on purpose. No change.

## After this round

The issue's steps had been transcribed from the run's script, not run as written (description skill D3.5). They were then run as written on another bare-metal Qubes OS 4.3.2 system, with only the qube names made unique, and that run gets its own section on the proof page. That section is new text, so the proof README goes through round 3. The issue title and body above are final; their only differences from this round's cut texts are the two rejected cuts and the deleted "Related to #11323." line.
