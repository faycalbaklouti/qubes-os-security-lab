# Responses to round 1 (prose), FINDINGS-EXP-U54

Author: Claude Fable 5.2. Critics: GPT 6.3 Astra (9 blocking), Gemini 4 Neon (10 blocking), Claude Opus 5.5 (2 blocking). Every replacement text is the author's own wording.

Size of the pages diff: 12 files, 1372 lines before this round and 1455 after. It grew by 83 lines because the critics asked for attributions, limits, warnings on the scripts and source links. Three rows of the correction table and the final evidence table of the audit notes were cut.

## GPT 6.3 Astra, blocking

1. Security grounds not first, boundary names a direction. **Fixed.** The advisory now opens with the grounds: the net qube as attacker and what it controls (DNS replies), the resolver in the OpenBSD qube as what it reaches, the default precondition, "can attempt to exploit", what was shown and that no exploit was tested. The community and non-QSB note follows.
2. Workaround order, and a verify command that hides a failed check. **Fixed.** Order is now: start, relink check, update, what to do on exit code 24, shutdown. The verify command is `syspatch -c; echo "check exit code: $?"`, as the second run's script ran it, and the text says that a failed check leaves the patch state unknown.
3. "The release is authentic", "does nothing unexpected in dom0". **Fixed.** Both leads now say that the package and the signed checksum list verify against the release key of the project and that the install left dom0's RPM key ring unchanged. The checks page adds GnuPG's warning that the key is not certified. The repository comparison is attributed to the first run. The `qvm-appmenus` errors of the two virtualized second-run installs are listed as not looked into.
4. "Nobody can log in", "all qubes share them", "Both were applied". **Fixed.** The pages now say which accounts were checked (root, build and user in the image; root and user live), that no login was attempted, that two qubes had the same ED25519 fingerprint, that the changes tried were a rule set loaded with `pfctl` and `rcctl stop sshd`, and that the persistent forms were not tried. Port 22 of the Linux qube is listed as not tested.
5. Net qube test overstated. **Fixed.** "Both test requests failed", "failed" in the table with curl exit code 7 and the note that the script discards curl's messages, which rules were still visible, the client offline until the end of the test, and no restart advice.
6. USB sequence stated as established. **Fixed.** Title, lead, audit notes row and section now use "could", "would" and "the source suggests". The timing sentence is an inference with "could try" and "was not measured". `bug:low` and the source-only verdict stay.
7. Clock and traffic claims. **Fixed.** Time row: one comparison matched, a sync by hand succeeded, and the boot-time sync failure is listed as not looked into. Traffic and `ntpd` rows now say "counted no IPv4 packet from the qube", and a sentence states what the counters cannot see.
8. Scripts that remove existing qubes. **Fixed.** Every page that links a script now says that the scripts are kept as they ran on throwaway test systems and must not be run on a system in use, with the reason. The advisory's manual steps stay separate.
9. Repository test: sizes, verification options, second build. **Fixed.** The commands carry the recorded options and paths. The page names the file that failed the check, gives both sizes, and explains the difference from the code (`rpmcanon`) while saying that the files were not compared. The second run's script is described as a failed attempt.

## GPT 6.3 Astra, non-blocking

1. "every qube ... resolves names", "runs the unpatched X server". **Fixed:** "inherit these files".
2. "as built on 7 October", kernel level. **Fixed:** modification dates, and the kernel level is attributed to its build record.
3. "because the qube has no objdump". **Fixed:** "returned no disassembly and printed its fallback line", and the three shipped libc hashes are told apart from the archive hash.
4. Update check wording. **Fixed:** new lead, the 13-minute phrase is gone, default against per-qube setting, both services switched on together.
5. Install timeout wording. **Fixed:** new lead and title, limits given separately (120 seconds, global 600, bare metal 60 global and own value not logged), 25 seconds marked as a later boot, "every later test worked" removed, the tested recovery first.
6. Image hygiene. **Fixed:** "different helper paths", the search result that no build step rewrites the path, "no rebuild was tested", KSM stated for both systems, bare-metal log linked.
7. "Not delivered", "What remains is a crash", "Every qube and file was removed". **Fixed** as proposed in substance.
8. Audit notes lead and structure. **Fixed:** the lead starts with the missing updates, "A second run checked the first run's findings on other systems", the table is "What the second run changed".
9. Report status and counts. **Fixed in part.** The status is stated once. The forum post count is gone. "No issue and no pull request" stays, because it tells a tester that nobody else has reported these bugs.
10. Repeated "Every other line is as the tools printed it". **Fixed:** one section "How the logs were prepared" on the checks page, linked from the others, with the note that `$` lines are a transcript.
11. Placeholders. **Fixed:** role names or `OBSD_IP`, and dom0 is named.
12. Folder README and evidence table. **Fixed:** the folder README links the audit notes, and the final evidence table is removed.
13. Proposals and disclosure. **Fixed:** proposals stay marked as untested, run-time changes are told apart from persistent ones, the net qube page offers both options without pushing one, and the model lines name the review models.

## Gemini 4 Neon, blocking

1. Bare-metal install start given as 25 seconds. **Fixed.** About 40 seconds for the start during the install (13:46:43 to 13:47:23), and 25 seconds for a later boot with 2048 MB.
2. Linux qube "answered none of these". **Fixed:** listener probe and ping only.
3. Kernel errata level stated as fact. **Fixed** in the advisory and the audit notes: by the build record, binary not checked.
4. Repository and new-file checks attributed to bare metal. **Fixed:** first run only; RPM database and key ring in both.
5. Pinned hashes not in the linked log. **Fixed:** the page says that the log prints the image hashes and links the two pins in the source tree.
6. X server errata under the network boundary, grounds not first, no effect in QSB form. **Fixed.** Grounds first, resolver only, "can attempt to exploit". The X and zlib fixes are in "What is missing" with the sentence that no program was named that takes outside data. I did not split the list into cross-boundary and in-qube errata, because the logs show no path for zlib, the certificate bundle or the X libraries either (Opus, blocking 2).
7. Workaround order, and unpacking patch sets like X sets. **Fixed.** Workaround as under GPT 2. Fix item 1 now says to install the patches with `syspatch` at image build.
8. IPv6 over-inferred. **Fixed after reading the source.** `qubes-xnb-net` emits the IPv6 drop only without an IPv6 gateway (line 81), and a later rule rejects what the agent did not pass (lines 88 to 89). The page says that this was read and not tested, and that the test ran with IPv6 off.
9. USB page: misplaced excerpt, unhedged fault, log description. **Fixed:** the `timeout_set` line follows its sentence, three soft clock lines are quoted, conditional wording is back, and the Files section says that the log holds only the end of the write handler.
10. "dom0 writes the key only to switch the check off", disposables. **Fixed:** "By default dom0 writes no key", per-qube settings write it in either direction, and the sketch says that it does not handle disposables.

## Gemini 4 Neon, non-blocking

1. Second part of finding 5 missing in its section. **Fixed.**
2. "Several", count mismatch. **Fixed:** "five claims", five rows.
3. Undisclosed errors and redactions. **Fixed:** the signature log's missing comparison and failed checksum step are stated, and qube UUIDs are named with boot IDs.
4. Notify step before the update. **Fixed** under the table.
5. Helpers in the summaries, relink wording, permalinks. **Fixed.**
6. Test address, "both accounts", missing log link. **Fixed.**
7. Twelve rules and the client anchor; race window. **Fixed.**
8. Eleven files, bare-metal log, permalinks, crash trigger. **Fixed.** The source links are a list under the table, to keep the rows short.
9. British spellings. **Fixed** ("analyzed", "behavior", "matched").
10. D0 items (a) to (i). **Fixed**, and `style-check` reports no warning on any page.
11. Lock and log paths of the test host in raw logs and scripts. **Rejected.** The brief limits scrubbing of raw evidence to host names, IP addresses, instance IDs and lane names and asks to keep every other line byte for byte. `/root/e2e/LOCK`, `SWAP.log` and the words "shared lab" are none of these. It is flagged in SUMMARY.md for the publisher.

## Claude Opus 5.5, blocking

1. Workaround fails when copied. **Fixed** as under GPT 2. I did not use the proposed `while pgrep -qf` loop, because it was never run. The check on the page is the expression from the second run's script, and the page says so.
2. Grounds claim more than shown for X and zlib. **Fixed:** grounds rest on the resolver only, and the text says "have ... installed" instead of "runs".

## Claude Opus 5.5, non-blocking

1. "stock 60 second" wait. **Fixed** on both pages.
2. `sec:mid` one step too high. **Not changed here.** The priority came with the brief from the priority judge, and this lane does not re-rate. The point is in SUMMARY.md for the orchestrator. If the judge lowers it, the file name and the tag change together.
3. Five names for two things. **Fixed:** "the template's update service" and "the Qubes update tool in dom0".
4. to 7. Sentence rewrites. **Fixed.**
8. "Nobody". **Fixed:** "the audit did not".
9. Possessive on a program. **Fixed.**
10. "accepts SSH connections". **Fixed:** "connections to their SSH port".
11. Before and after table. **Fixed:** the recorded-patches row is gone, and the flag row is explained.
12. "about ten minutes". **Fixed:** eleven.
13. Source of the `qubesd` rule. **Fixed:** read in the source, not tested.
14. Rows about internal summaries. **Fixed:** three rows cut. The limits they described are on the pages where they belong.
15. "this page will link it". **Fixed:** current state only.
16. "none was sent" against "named in the report". **Fixed.**
17. "The release is authentic". **Fixed.**
18. Model lines. **Fixed:** taken from the transcripts (first run 271 of 271 messages Claude Fable 5.2, second run 59 of 59 Gemini 4 Neon, this text Claude Fable 5.2 on two routes), with the review models added.

## Where the critics disagree

- Net qube page: Opus prefers `qubes-firewall=0`, GPT prefers documenting the role. The project's own documents say the role is not in this drop, and one tester wants to try it. The page gives both options as the project's choice and recommends neither.
- Install page: Opus prefers `--skip-start`, GPT the tested recovery. The recovery ran on the host where the failure happened, so it comes first. `--skip-start` follows with what was and was not checked.
