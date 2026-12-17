# Round 15 (mail, cut and reader test, hold fix of 17 Dec): answers

Author of the texts: Claude Opus 5.5 (lane EXP-U41-02-FABLE, 17 Dec). Cutter and reader for all five files: GPT 6.3 Astra.
RESULT: clean (0 open reader points).

Rule used for the cuts. Cuts to text written for this hold fix are taken: it was never judged before. Cuts that only reword
text that rounds 7 to 14 judged clean are answered as wording preferences and not taken. That follows the lane's rule after
round 12 (judged text changes only for a factual error), and it keeps both commit messages as shape round 14 judged them.
None of the rejected cuts fixes a factual error.

## 0000-cover-letter.txt

| Cut | Outcome |
|---|---|
| REPLACE "The PF also keeps the filters of a VF when the VF is reset." | Not taken: judged text (rounds 7-13), wording only. |
| DELETE "The Assisted-by lines below name each model and its part." | Taken (new text). The Assisted-by block follows the paragraph directly. |
| REPLACE "Patch 1 removes the filters of a VF when the VF is reset" | Not taken: judged text, wording only. |
| DELETE "Three questions:" | Not taken: judged text; the line introduces the list of questions. |

Reader, answer 6 (skimmed sentences):
- "Models of other families reviewed the patches and the text." Kept: it is the cross-family review that gate (a) and council rule 5c require.
- "That branch has been rebased since.", "On its head, 78bbcc7d51cb, git am applies both patches unchanged.", "The igb driver there differs ..." Kept: they carry the case a reviewer would assume was tested (the tests ran on another base) and gate (d).
- "On 41ffdc2844dc it also built that way under allyesconfig and after patch 1 alone." Deleted: a testing detail that the proof page carries (`builds/w1-igb-dir.txt`).
- "After patch 2 a VF gets an entry of its own ..." and "The emulated 82576 delivers such a frame to both pools." Kept: they are the behaviour change behind question 1.
- "Written with AI assistance." Kept: the disclosure always stays.
- The five Assisted-by lines "interrupt the explanation": kept where they are. The orchestrator asked for the models near the top (gate a).
Reader, answer 5: the proof link is a placeholder until the proof page is published (fixed fact); the request for a human to take the series over is the point of the disclosure paragraph.

## 0001 and 0002 (patch mails)

All six cuts of patch 1 and seven of the nine cuts of patch 2 reword the commit messages, and none changes a claim. Not taken: the
messages were judged in rounds 7 to 13 and in shape round 14, and they go into git history. Two would also weaken a reference:
"Such a VF can still hold filters" would become "The VF can still hold filters" (the antecedent is "an untrusted VF whose MAC the
host has set"), and "A filter that a VF had added" would become "A filter the VF added" with no VF named before. Five add a
possessive form ("the PF's queue", "another pool's receive address entry"), which the texts avoid on purpose.
The other two cuts of patch 2 reword its note below --- ("Not new and not changed here:" and "The patch also leaves alone an i210
case"). Not taken: judged text (round 13), wording only.

Reader, answer 6 for both patches: only disclosure sentences ("An AI code review found this.", the AI sentence of the commit message,
the disclosure paragraph of the note, the three "Models used:" lines, "Written with AI assistance."). Kept: gate (a) asks for this
disclosure in both notes below ---, and the commit message keeps its judged disclosure for git history.
Reader, answer 5 (patch 2): the -ENOSPC slot leak is already named in the note ("if no receive address entry is free, the failed
request still keeps its slot ..."), and i210 steering is listed as untested.

## REPORT.txt

| Cut | Outcome |
|---|---|
| DELETE "This mail adds the security impact and the test scripts." | Taken (new text). |
| REPLACE "What the test shows" WITH "Test results" | Not taken: judged heading. |
| REPLACE "Workaround until the fixes are in" WITH "Temporary workaround" | Not taken: judged heading. |
| DELETE "Each check belongs to one group." | Not taken: judged text; the next sentences define the groups. |

Reader, answer 6:
- "The Assisted-by lines below name each model and its part." Deleted, as in the cover letter.
- "The scripts below cover more cases." Deleted. "They are also on the proof page of the series." becomes "The scripts below are also on the proof page of the series.", so the sentence names what it means (gate b: the scripts are public).
- "The same file asks for security@kernel.org in Cc when a report goes to two maintainers." Changed for a factual error found after the round: at dev-queue 78bbcc7d51cb, MAINTAINERS lists three igb maintainers (Jacob Keller was added on 10 Dec, with Alexander Lobakin and Maciej Fijalkowski as reviewers; net main has the change, net-next and mainline don't yet). The report now gives the reason that does apply, from "Copying the security team": it is the first report from this address. The temporary section says the same.
- The sentences of "Test scripts" (what the scripts need, the kernel configuration, the QEMU command lines) and "Both causes are in igb_main.c", "New VFs start with no MAC set and with trust off", the apply-check sentence: kept. The report is the reproducer mail for the maintainers (security-bugs.rst: affected version, conditions, reproducer), and the workaround needs the trust and MAC defaults.
- "Models of other families reviewed ..." and "Written with AI assistance.": kept (disclosure).
Reader, answer 5, "whether the patched result of pf=3/3 guest=3/3 is intentional": taken. After the series excerpt the report now says that on the emulated 82576 a frame goes to every pool with an entry for its address, so with both patches the guest still gets copies of the frames for the PF address (the cover letter and the proof page already said so; the report didn't).

## proof-README.md

| Cut | Outcome |
|---|---|
| REPLACE "This was shown on the 82576 that QEMU emulates, not on real hardware." | Not taken: judged text, and "QEMU's" puts a possessive on a program name (D0 W12). |
| REPLACE "Two patches fix it. They go to the Linux lists as" | Not taken: judged text. |
| REPLACE "Each cell is the number of passed checks in a group:" | Not taken: judged text. |
| REPLACE "A second test drives the PF and both VFs in one kernel and covers more cases:" | Not taken: judged text. |
| REPLACE "That branch has been rebased since. The mailed patches ..." | Taken (new text). |
| REPLACE "... is the same file on both heads." WITH "... is identical on both heads." | Taken (new text). |
| REPLACE "Each results file names its kernel by the commit ..." | Not taken: judged text. |
| DELETE "These are the trees of the base and of the two patches on the tested base:" | Taken (new text); the table's columns say it, and "What ran" names the tested tree. |
| REPLACE "The scripts that produced these results are in `scripts/`." | Taken (new text). |
| REPLACE "Only one comment line in the header ..." | Taken (new text). |
| REPLACE "The files in `results/` are what they printed ..." | Taken (new text). |
| REPLACE "They take the first network device that virtio_net drives ..." | Taken (new text). |
| REPLACE "Real 82576 or I350 hardware. Which pools receive ..." | Not taken: judged text. |

Reader, answer 6: kept. The public reproducer sentence is gate (b); the machine sizes and the KSM line are facts every proof page
states (KSM rule); the file, scripts and results sentences map the folder; the "Models used:" line and the disclosure are required.
Reader, answer 5, "the functional tests repeated on the rebased tree": not done. aws3 and aws4, the KVM hosts the runs need, don't
answer ssh today, and a kernel build plus nested KVM guests don't belong on the agent host. The page and both mails say plainly that
the tests ran on 41ffdc2844dc and not on the new head; igb_main.c is the same file on both.

## Changes after this round (all reviewed in round 16)

- Recipients: get_maintainer.pl on dev-queue 78bbcc7d51cb adds Jacob Keller (maintainer, To) and Alexander Lobakin and Maciej
  Fijalkowski (reviewers, Cc) to the series; the report goes to the three maintainers, with security@kernel.org in Cc because it is a
  first report. (texts/recipients.json, builds/recipients.txt.)
- The cuts taken above, the two reader-6 deletions in the cover letter and the report, and the report's new sentence on guest copies.
