# Responses to round 2 (prose), FINDINGS-EXP-U54

Author: Claude Fable 5.2. Critics: GPT 6.3 Astra (9 blocking), Gemini 4 Neon (4 blocking), Claude Opus 5.5 (2 blocking). Every replacement text is the author's own wording.

Size of the pages diff: 12 files, 1455 lines after round 1 and about the same after this round. The audit notes lost their copy of the clean-checks table and their list of unexplained log lines, both of which now live only on the checks page. The advisory gained the readiness check and the reading rules for both listings.

## GPT 6.3 Astra, blocking

1. Patch database conflated with the kernel's contents. **Fixed** on the advisory, the folder README, the audit notes and the proof page. The text now says that `syspatch` records no installed patch, that nine patches outside the kernel are missing, and that the build record of the kernel package lists the other 26 for the Xen kernel. The advisory's title and the proof page's title say "nine OpenBSD patches outside the kernel are missing".
2. Verify after shutdown, readiness check with half its condition. **Fixed.** The readiness command is the line of the second run's script and prints both the proxy and the relink state, with the logged output. Verify comes before shutdown, and the text says that patch names with exit code 0 mean that updates remain.
3. "`0` means that no OpenBSD patch is installed". **Fixed.** "Am I affected?" now lists the installed patches with the exit code and has four reading rules: nothing listed, no `015_libcasr`, all nine names, and a failed listing.
4. "dom0 is never told", "checks ... found nothing wrong". **Fixed.** The lead says that the automatic update check does not start with the default settings of dom0, and that the file-copy receiver refused all three invalid cases that were tested.
5. Net qube page: feature lookup, agent state, uplink cause. **Fixed.** The template's feature list and the net qube's own lookup (exit code 1) are stated separately, with the note that the audit did not check how dom0 reads the feature. "Right after the stop command" replaces "while the agent was stopped". The uplink paragraph reports the missing `UP` flag, the empty route listing and the failed requests at that check, without a cause and without a claim about later moments.
6. Repository page: title, working directory, fixtures. **Fixed.** New title, `cd` and `mkdir` lines, absolute path in the last command, and the block is introduced as a replay that needs prebuilt fixtures.
7. Key file comparison and "no root for the user". **Fixed.** The key row says what the first run compared and what the second run's log prints. The root row says that there is no `doas.conf` by default and that `doas` refused the tested root shell.
8. Install page: recovery and file copy conditions. **Fixed.** The check and the recovery are separate blocks, the recovery includes the shutdown, and the file copy paragraph names the second service and the policy line.
9. "could not repeat three tests", "No report had been sent". **Fixed.** The text says that the second run repeated the update on its virtualized system only and did not reproduce the firewall or the repository result. The report status carries the time, 20:35 UTC.

## GPT 6.3 Astra, non-blocking

1. Attacker first in the advisory. **Fixed.**
2. "every qube made ... before the first update". **Fixed:** a qube uses the unpatched resolver until its template is updated and the qube is restarted.
3. Folder README opening. **Fixed.**
4. "Published here", proof links. **Fixed:** finding names link their proof folders, and the repeated phrase is gone.
5. Order of the changes on the SSH page. **Fixed** for both runs.
6. "no build step rewrites it". **Fixed:** the search found none, and the audit did not rebuild the image.
7. Update check lead and times. **Fixed:** both times are given.
8. Checks page scope. **Fixed:** "most come with the log", the full list of new files, and "the live logs of the second run".
9. Hash row. **Fixed:** both logs are linked in the row.
10. USB timing sentence. **Fixed:** replaced by "Whether the sequence occurs in practice was not tested."
11. The 172 second start. **Fixed:** the log is linked at the statement.
12. Keep trailers, tables and priority apart from QSB eligibility. **Kept.**

## Gemini 4 Neon, blocking

1. Key row attribution. **Fixed** as under GPT 7.
2. Two XML files only. **Fixed:** the page lists all kinds of new files from both listings of the install log.
3. Shutdown before Verify. **Fixed** as under GPT 2.
4. Mixed paths in the repository commands. **Fixed** as under GPT 6.

## Gemini 4 Neon, non-blocking

1. Fronted phrase on the update check page. **Fixed.**
2. Bare "Qubes" for the operating system. **Fixed:** "Qubes OS".
3. Heavy subjects. **Fixed** in the ten places named.
4. Possessives on programs and files. **Fixed** ("the build record of the kernel package", "the source file of the driver", "the rules of the agent" and so on).
5. Ambiguous pronoun and vague quantifiers. **Fixed:** dom0 is named, "five leftovers", "the shared logs".
6. "none of the 35 patches", relink check. **Fixed** as under GPT 1 and 2. The text also says that `no` right after the start is not reliable.
7. "every command". **Fixed:** "the main commands", and the script has all of them.
8. Log references, row name, `lab-host`. **Fixed.** The row is now "Keys and passwords". The host-name note says that host names are stand-ins.
9. Permalinks, bare-metal limit, log link, disassembly lines, guide's explanation. **Fixed.**

## Claude Opus 5.5, blocking

1. Kernel patch state and false assurance from the count. **Fixed.** Wording as under GPT 1. "What the update does not change" starts with the kernel that the qube boots, and Verify says that neither listing covers it.
2. "dom0 is never told". **Fixed** as under GPT 4.

## Claude Opus 5.5, non-blocking

1. Attacker-first opening. **Fixed.**
2. Sentence-initial "Qubes". **Fixed.**
3. Heavy subject in the Precondition row. **Fixed.**
4. Possessive chains. **Fixed.**
5. Cleft about the relink check. **Fixed:** "The second run waited for this state before its update."
6. "no reason to pick the template". **Removed.** The sentence rested on a reading of dom0's update tool that the pages don't show.
7. Repeated sentence on erratum 015. **Cut.**
8. The 25 seconds in Limits. **Cut.**
9. Second copy of the clean-checks table. **Fixed:** a short list and the link.
10. Confidentiality blockquote. **Fixed:** two plain sentences with the link.
11. Repository page title. **Fixed.**
12. Priority. **Not changed here**, as in round 1. It is in SUMMARY.md for the orchestrator.
13. Model lines. **Checked:** the same three critics reviewed all rounds so far, and the lines name them.
14. Index links. **Recorded** as a follow-up in SUMMARY.md, because the brief forbids index edits.
15. "Am I affected?" start of the template, partial counts. **Fixed.**

## Where the critics disagree

- Net qube page: Opus would recommend `qubes-firewall=0` if one option must be recommended, GPT prefers documenting the role, and Gemini agrees with offering both. The page still gives both as the project's choice.
- Install page: all three now agree on the tested recovery first.
