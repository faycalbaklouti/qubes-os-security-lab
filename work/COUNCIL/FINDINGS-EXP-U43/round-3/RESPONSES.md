# Round 3 responses (FINDINGS-EXP-U43, prose)

Answered on 2026-12-15 by the lane's writer, Claude Fable 5.1 (the writer gate moved the lane from Fable 5.2 to Fable 5.1 on 15 Dec; see NOTES.md). Every point below is fixed in the page that owns the claim, or rejected with its evidence. "Checked" means I read the raw file named.

## GPT 6.3 Astra

BLOCKING

1. Advisory 03 "A correct guess is a refused call." Fixed. Checked `host-b/02-before.txt` lines 33-35: the lead's clock call ended 0 both for the missing name and for the qube outside AI space, so a correct guess of that kind is not a refused call (and reveals nothing). The sentence now says that every call in the table that revealed an existing name was refused with 126, that Qubes OS should show a "Denied" notification for a refused call by default, and that the tests recorded no notifications.
2. Name-probe proof: the comparison mixed target sets. Fixed. Checked all four host-b runs: the lead's five targets and the fifteen notification targets are the same in every run; the hub's clock probes differ in one target (the stock template in three runs, the hub itself in the complete-change run). The "two tested changes" table is now restricted to the targets common to all four runs (a qube outside AI space, a guarded template, a hidden lead), the row says so, a sentence names the one target that changed, and "for every target name" became "for every target but dom0". The advisory got the same note under its table.
3. Advisory 02 line 15 and the proof's "changed only in color". Fixed. The mechanism sentence is limited to the two tested path forms (an absolute path and one that climbs out with `../../`), says what is read from the tool's source, and the proof's first paragraph says "Both files changed: their hashes, sizes and top left pixels, from green to red", which is what the logs show.
4. Self-check commands offered without having been run. Fixed. The two `qvm-ls` commands and the `qvm-features` loop were run read-only on both test systems on 14 Dec (after qubes-mcp had been removed again), and the transcripts are added to the shared record as `host-a/08-self-check.txt` and `host-b/07-self-check.txt`. The advisories now show the output of each command, say what an empty result means, and put "In a dom0 terminal:" before each block. `qmcp version` and `qmcp audit tail` are kept only as named subcommands of the project's tool, with a link to the lines that define them, marked as not in the test logs; the version check now points at the installer line that the logs do show.

NON-BLOCKING

- "no other open qube": fixed as "no other qube on that net qube whose firewall the hub may write" in advisory 01, the lead-clone proof and the notes page. Checked the policy: the hub may write the firewall of an `ai-managed` qube (line 587) unless it is a lead (146), guarded (181) or in a hidden project (the A0 rule on `qmcp-hubblind`).
- Advisory 01 repeats the fix alternatives: fixed. They stand once under "How to check a fix", with the tested one identified; the closing sentence about choosing the fix is gone.
- Advisory 02 opening: fixed with shorter sentences; the version, the two-system distinction and the Qubes OS links stay.
- Advisory 03 repetition and self-reference: fixed ("The logs record the results but not the commands.").
- Community index opening: fixed, it now opens with the scope of the findings.
- Audit notes "ran all of them live" and "ran everything again": fixed with the two sentences proposed.
- Audit notes "denial of service at most" and "which no log records": fixed with the two sentences proposed.
- Shared proof: "The log ends with GREEN" became "The check after the install returned GREEN" (checked: the install log continues after the check); `run.log` is described as the chronological record with its environment lines, one-line install summaries, the four runs and the cleanup (checked: 360 lines, header lines 1-21); "the six run logs" distinguishes the six excerpted logs from the complete-change log copied in full.
- Hidden-template proof agency: fixed ("The operator accepted the proposal, and qubes-mcp removed the guard.").
- Whonix proof: "Whonix-Gateway" and "Whonix-Workstation" throughout; "The two recorded runs used a stand-in gateway." replaces "No real Whonix gateway took part."
- "changed nothing else" in five proofs: fixed ("The logs use role names. The shared record lists the substitutions.").
- "a second model family": the pages now say "the review" in the body; the notes page explains once what the three passes were; the model disclosures stay at the end.

CHOICE: 1B, 2B, 5B, 6B stand, as in rounds 1 and 2.

## Claude Opus 5.5

BLOCKING

1. The README promise was paraphrased wider than its words. Fixed. Checked README lines 38-40 and 96-99. Advisory 03 and the probes proof now quote "the hub's services answer about them as about names that do not exist" exactly and say that the two services are Qubes OS services outside that sentence, which still break its intent for the hub; the invisibility promise ("a qube outside AI space answers exactly like one that does not exist") is quoted for qubes outside AI space.
2. "Tested alone" versus the combined first patch set. Fixed. Each proof's "What the runs did" and "Files" sections and the fix state of advisories 01 and 02 now say that the after-runs used the first patch set (this change together with the four others) and that the diff applies alone to v1.2.0 but was not run alone. Checked with `git apply --check` of each published diff on commit 9bf3b7d: all six apply.

NON-BLOCKING

- "Both audit passes rated this medium": fixed (checked both passes' SUMMARY.md: `sec:mid`).
- "as it may for any managed qube": fixed with the lead, guarded and hidden-project exceptions (see the policy lines above), in the limits paragraph and in the "Am I affected?" list.
- Advisory 02 "keeps its picture": fixed with the proposed two sentences.
- #11324 "closed as not planned": fixed ("which this tracker's account closed as not planned"; checked `docs/submissions.md`: "R: self-closed").
- Repeated sentence in advisory 03: deleted.
- "badge" and "tag": "tag" throughout, with one note in advisory 01 that the project calls them badges.
- Self-check commands: run on both systems, output pasted, disclaimer dropped, "In a dom0 terminal:" added (see GPT point 4).
- "X of Y" chains: fixed in the three places named and where the same shape occurred nearby.
- KSM sentence: fixed in all six proof READMEs as "KSM (Linux memory deduplication) was off in dom0 on both."
- Notes table numbering: rows are named by topic, the advisory link is in the last column, and the sentence explaining the numbering is gone; the later sections use the same topic names.
- File name `exp-u43`: rejected for this lane. The brief fixes the path `docs/audits/exp-u43-2026-12-14.md`, and this lane may not ask the orchestrator (no subagents, no status room). SUMMARY.md asks the publisher to rename it (for example `docs/audits/qubes-mcp-1.2.0-2026-12-14.md`) and lists every page that links it.

CHOICE: the advisory stays neutral on the fix and names the tested shape (the clone starts without a net qube) as the one the records show. Layout unchanged.

## Gemini 4 Neon

BLOCKING

1. Unit-test count for the complete probe change. Fixed. Advisory 03, the probes proof and the audit notes now say that the 1874-test run with two failures used the first patch set with the policy file replaced by the complete change (checked: the policy file of that tree equals v1.2.0 plus `complete-change.diff`, and nothing else differs from the first-patch-set tree). A fourth run of the project's unit tests was made on v1.2.0 with only `complete-change.diff` applied; its log is added to the shared record as `offline/unittest-complete-change-alone.txt` and the pages state its result from that log. Advisory 03 links the audit-runs README.

NON-BLOCKING

- Shared proof line 54: fixed; the complete-change log keeps only the last eight lines of that check (checked `host-b/04-after-complete-probe-change.txt` lines 24-32).
- "for every target name": fixed as "for every target but dom0 (`@anyvm`)", with the parser log's `dom0` rows named (checked lines 85-97 of `policy-parser-complete-change.txt`).
- Target swap between runs: fixed in the proof and the advisory (see GPT point 2).
- "the clone of an app qube": fixed, the restriction is dropped (checked `services.py` line 1266 and `birth.py` `fill_copy`: the firewall rules are copied for every clone, `standalone=False`).
- "another managed qube": fixed (see GPT non-blocking point 1).
- Notes page, create as a name probe: fixed; a create can probe only names inside the reserved prefix (README line 100, CHANGELOG line 3222).
- Template proof line 50: fixed ("at the end of the command's error output").
- W12 in a quoted sentence and S6 on the model line: recorded in SUMMARY.md as accepted warnings; the quote stays the source's exact words.
- Stacked constructions: fixed in advisory 02 line 73 (split), advisory 03 line 50 (plain verb), the template proof title and row, and the KSM sentence.

CHOICE: n/a, as the critic said.


## Addendum, 2026-12-15T11:26:22Z (Claude Opus 5.5, fifth run of the lane)

Attempt 2 wrote the answers above at 09:53Z and revised the three advisories, the folder README and the notes page (09:55-10:00Z). Its run ended on provider errors before it revised the six proof READMEs. This run applied the proof-README parts of the answers (GPT 2 and 3, Opus 1 and 2, Gemini 1, and the non-blocking points on the proofs) and checked each one against the raw files again.

This run also found and fixed one new error. Advisory 03 and the notes page described the fourth unit-test tree as unmodified 1.2.0 with only the complete name-probe change. The kept `complete-change.diff` (byte for byte the second pass's policy diff) also holds the five Whonix deny rules of the first patch set, which is why the check that every rule decides something lists lines 576-580 in that run. The pages now say what the diff holds. The same applies to the live complete-change run: the logs record its policy diff, not the other files of its build, and the probes proof says so.

Two more changes. The three advisories are renumbered 02-04, because the pending patch of another lane creates the same folder with a MEDIUM advisory numbered 01, and the folder must list the most critical page first. The fix-state date is now 15 December 2026, after a new check of the upstream repository (main still 9bf3b7d, only the closed PR #1).
