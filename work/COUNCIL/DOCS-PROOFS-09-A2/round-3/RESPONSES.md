# Responses to the council

Every cut is answered. Taken cuts were applied to the pages by hand, not from the cut patch, and no cut touched a verbatim block or a pipeline models section. A refused cut would have removed a fact or broken the user's rule that a lead opens with plain English before any file path or code.

## Round 1

Cut pass and reader: openai/gpt-6.3-astra (as recorded by council.py). Result: clean, the reader restated the lead. 28 cuts.

| # | Page | Cut | Answer |
|---|---|---|---|
| 1 | mgmt-salt | replace "Such a qube can come from a backup restored with ..." with "This can happen even with `qvm-backup-restore --paranoid-mode`." | Refused: the sentence says where the qube comes from and that paranoid mode is the mode for untrusted backups; "even with" would drop that explanation. |
| 2 | mgmt-salt | replace "The runs used commit `27bb7960`, which has the same tree. Only the commit message changed afterwards." | Taken with changes: "which differs only in its commit message". |
| 3 | mgmt-salt | replace "The 4.2.4-1 run had left its files in the QubesIncoming folder of that qube ..." | Taken. |
| 4 | mgmt-salt | replace "Since then `arm.sh` resets the restored qube ..." | Taken with changes: "Since then" stays, because the reset began after the first `main` run. |
| 5 | mgmt-salt | delete "Checked with the fix installed." | Taken. |
| 6 | mgmt-salt | replace "The DispVM start was made to fail ... 60000 MB" | Taken with changes: "the memory of" stays, so the setting is named. |
| 7 | mgmt-salt | delete "The PR's current version keeps the name `disp-mgmt-<target>`." | Taken. The section heading now says "Other effects of the random name", which ties the list to the tested fix (and answers reader point 6). |
| 8 | mgmt-salt | replace "Two settings were made only for this test system and are not part of the test" | Taken. |
| 9 | notification-proxy | replace "The screenshots are full-screen captures ..." | Taken. |
| 10 | video-companion 48 | delete "Normal use still works with the PR sender." | Taken: "The normal share" opens the next sentence. |
| 11 | video-companion 48 | delete "So the template stayed unchanged." | Taken. |
| 12 | video-companion 49 | replace "The listing cases and the test ran in three arms ..." | Taken. |
| 13 | vmm-xen 224 | replace "A second run of the whole reverted arm ..." | Taken. |
| 14 | vmm-xen 224 | delete "The \"reverted\" build is the same source RPM with no change." | Taken: the explanation under the result table defines it. |
| 15 | vmm-xen 224 | replace "`main` itself was built in the same container too." | Taken. |
| 16 | vmm-xen 224 | replace "The test machine is a Qubes OS 4.3.2 system in a QEMU/KVM virtual machine ..." | Taken. |
| 17 | libxl | delete "They stay in this tracker." | Taken: the title says tracker only. |
| 18 | rdevel 4.22.0 | delete "It stays in this tracker." | Taken: the title says tracker only. |
| 19 | windows-utils 11 | replace the lead with "The PR adds `QpsGetClientToken()` so a pipe server can identify its clients." | Refused: the user's rule puts plain English before any code name in the first sentence; the function name follows in the second. |
| 20 | rust-vmm 1 | replace "This record found why the PR is a draft:" | Taken. |
| 21 | rust-vmm 1 | replace "The live log is in the [Files](#files) table below." | Taken (also on ansible-qubes 23). |
| 22 | ansible-qubes 23 | replace "stock missed it, because of the duplicate `stdout_len` check, and read until EOF." | Taken: the lead names the duplicate check. |
| 23 | five file-list pages | replace the two sentences about the copies | Taken with changes: one sentence on all five pages, merged with cut 24 (reader point 6). |
| 24 | five file-list pages | replace "Paths in the logs point into the scratch directories ..." | Taken with changes: merged into the sentence of cut 23. |
| 25 | qubes-pass | replace the two lead sentences with one that opens with `master` and the command | Taken with changes: the plain first sentence stays (user rule), and the second is cut to "On `master`, `qvm-pass show ENTRY` exits 0." |
| 26 | qubes-pass | replace "The patch file that this record names ... isn't in this folder." | Taken with changes: "is missing from this folder", plus one sentence for reader point 3. |
| 27 | shared-folders | the same for its patch file | Taken with changes, as in 26. |
| 28 | anon-gw 11 | delete "The change doesn't tighten filtering for the Whonix-Workstation." | Taken: the lead says the answers were the same with and without the change, and the next sentence gives the reason. |
| 29 | kloak 60 | replace "I built kloak from the base and from the first head ..." | Taken with changes, keeping "of the PR". |

council.py reported 28 cuts applied and 1 not found in its copy of the patch, 29 in all; every one is answered above.

Reader, answer 5 (questions before merging):

- video-companion 48, which `release4.3` revision was built: the log header says the PR head `63d4b5b8c828` was "cherry-picked onto release4.3 as 76269512", and `59c77ad4` is the tip of upstream `release4.3`, "version 4.3.2-1" (git fetch of the branch). The page now says that the stock sender comes from `59c77ad4` and the PR sender from `76269512`.
- shared-folders, "worked as before" for steps the stock arm didn't run: a real overstatement, inherited from the old page's first paragraph. The lead now says that mounts, reads, writes and remounts worked with both, and that the remount of the granted root and the prompt for a client without a grant worked with the patch and weren't run with `master` (the page's own table, steps 5 and 6).
- qubes-pass and shared-folders, the missing patch files: the pages now say the record can't show the tested change byte for byte, and what the merged commit contains (`40b5dc38`: `exit $?` to `exit $ret`; `bcef275d`: the `cd -P` check, the error message and exit 126 of the patched runs). The installed-file hashes can't settle it, because the RPM build changes the scripts: the stock installed hashes differ from the stock git blobs too.

Reader, answer 6 (sentences it would skip):

- "The list is `qvm-device webcam list`.": deleted; the command now sits in the next sentence.
- "These come from the random name of the fix tested here.": deleted; the section heading says it.
- "The steps in detail:" and "The cases in detail:": deleted.
- The three boilerplate sentences of the file-list pages: merged into one (cuts 23 and 24). It stays, because it says what was changed in the copies of the logs.
- "This isn't a timing or memory-accounting test.": kept. The workspace rules ask every proof to say where KSM stands and why it doesn't matter, and style-check fails a KSM sentence without that reason.
- The code-review sentence in the models line of notification-proxy, the "Models used:" lines and "Written with AI assistance.": kept; the disclosure always stays.

## Round 2

Cut pass and reader: openai/gpt-6.3-astra. Result: clean, the reader restated the lead. 43 cuts.

| # | Page | Cut | Answer |
|---|---|---|---|
| 1 | mgmt-salt | replace the paranoid-mode sentence with "Restoring an untrusted backup with `qvm-backup-restore --paranoid-mode` can create such a qube." | Taken with changes: "the restore mode meant for such backups" stays, because it says users did the right thing. |
| 2 | mgmt-salt | "This is the first version of the fix in" | Taken with changes: "This record tests the first fix in". |
| 3 | mgmt-salt | delete "The logs give each error in full." | Taken. |
| 4 | mgmt-salt | split the KSM sentence in two | Taken with changes: one sentence, "KSM was on in the host, and the results don't depend on timing or memory sharing", because style-check fails a KSM sentence without its timing or memory reason. |
| 5 | mgmt-salt | the module sentence | Taken with changes: "The module is" stays, because the build table uses the words module and RPM. |
| 6 | mgmt-salt | the check introduction | Taken with changes: "check for qubes with such a name". |
| 7 | notification-proxy | the first lead sentence | Taken with changes. |
| 8 | notification-proxy | "the application that sent the notification" | Taken with changes: "the application that sent it". |
| 9 | notification-proxy | delete "No dom0 package changed." | Refused: it says that no dom0 package at all changed, which the sentence before doesn't. |
| 10 | extra-rpm-keys | "The first row ran on bare metal, and the last one in a container." | Taken. |
| 11 | extra-rpm-keys | drop "real" before sys-firewall | Refused: the real sys-firewall, with one script replaced, is the point of the test setup. |
| 12 | video-companion 48 | replace the lead with "The webcam sender supports only `dev-video0`." | Refused: the user's rule puts plain English before code in the first sentence. |
| 13 | video-companion 48 | cut the not-covered note to "A physical webcam." | Taken with changes: "The PR doesn't change the `dev-video0` path." stays, because the result section doesn't say it. |
| 14 | video-companion 49 | delete "Root in the backend qube wrote each entry alone." | Taken: "How it was run" says it. |
| 15 | video-companion 49 | the CI sentence | Taken with changes. |
| 16 | stubdom audit | "Since this audit, the eight advisories ..." | Taken. |
| 17 | vmm-xen 224 | the patch sentence of the lead | Taken. |
| 18 | vmm-xen 224 | "The full output of each run is in" | Taken with changes: a full sentence. |
| 19 | vmm-xen 224 | drop the KSM clause | Refused: the KSM sentence keeps its reason (style-check rule). |
| 20 | vmm-xen 226 | delete "That includes starting a qube, so dom0 has to be rebooted." | Taken: the lead says it. |
| 21 | vmm-xen 226 | delete "The merge into 4.19.6-9 wasn't built." | Taken: the status paragraph says it. |
| 22 | libxl | the data-plane sentence | Taken. |
| 23 | subpage MMIO | the `0301`/`0302` sentence | Taken. |
| 24 | windows-utils 11 | the lead with the function name first | Refused: plain-English first sentence (user rule), as in round 1. |
| 25 | windows-utils 11 | delete "Existing binaries keep working." | Taken. |
| 26 | windows-utils 11 | delete "The new API does what QubesOS/qubes-core-agent-windows#19 needs." | Taken with changes: the next sentence now names the PR, because "that PR" referred to it. |
| 27 | qvm-create-windows-qube 102 | the QWT prompt sentence | Taken with changes: "on the screen of the qube" stays, because the click was real input on that screen. |
| 28 | ansible-qubes issue-22 | the lead | Taken with changes: the first sentence has no code name; `bombshell-client` is named in the second. |
| 29 | qubes-pass | the lead | Refused: plain-English first sentence (user rule). |
| 30 | qubes-pass | delete "The merged commit makes the one-line change described here." | Taken: the paragraph above says it. |
| 31 | shared-folders | the first lead sentence | Taken. |
| 32 | shared-folders | delete the sentence on steps 5 and 6 | Taken: the lead no longer claims "as before", and the table marks both steps as not run on `master`. |
| 33 | shared-folders | the removal note | Taken: the environment section says the dom0 package and its files were removed. |
| 34 | grub QEMU | the segment sentence | Taken. |
| 35 | landing-zone | the first lead sentence | Taken with changes: "instead of other memory". |
| 36 | Whonix-Installer 5 | delete "With the PR, the stand-ins were ignored." | Taken with changes: the next sentence keeps "With the PR". |
| 37 | Whonix-Installer 5 | "The issue text was rewritten ..." | Taken. |
| 38 | anon-gw 11 | "The workstation got the same control-port replies." | Taken with changes: "with and without the change" stays. |
| 39 | anon-gw 11 | delete "The generated profile is ..." | Taken: "What was tested" gives the path. |
| 40 | kloak 60 | the lead in one sentence with the file name | Refused: plain-English first sentence (user rule). |
| 41 | kloak 60 | delete the case 3 sentence | Taken: "Normal use" repeats it. |
| 42 | kloak 60 | delete "That is why I used a plain Debian guest with a real tty1." | Taken. |
| 43 | kloak issue-59 | the lead with the script name | Taken with changes: the first sentence stays in plain words, and the second is shortened. |
| 44 | five file-list pages | the sentence about the copies | Taken, on all five pages. |

council.py reported 43 cuts applied and 1 not found in its copy of the patch, 44 in all; every one is answered above.

Reader, answer 5:

- The audit title said every affecting XSA was fixed, though four fixes were only in security-testing: the title now says "fixed in security-testing", and the lead says four of the fixes were not yet in the stable repository (the record's table: 480 in `current`, 4 only in `security-testing`).
- qvm-create-windows-qube 102, the interrupted PR run: its table cell now says that the run later failed on a `qvm-shutdown` timeout, as the log `cw-pr-sigint-1s.log` shows and the old page said.
- Whonix-Installer 5, "the hijack happens after consent either way": UAC was off in every run, so the line now says the hijack would happen after consent, and that this is reasoning from the manifest, not a test.
- qubes-pass and shared-folders, the missing patch files: no copy exists in the tracker, so the explicit limit stays.

Reader, answer 6: the lead's log link, the dated status lines, the column and row explanations under the tables, the record of the failed first attempt in extra-rpm-keys, the note on the shared screen in notification-proxy, the note on short names in 224, the cleanup lines, the copy note and the KSM lines all stay. Each is a fact a reader checking the claim needs, or a rule of the tracker (KSM state, disclosure). "The steps are the checkpoints of the guest." was merged into the sentence before it. "That is why I used a plain Debian guest with a real tty1." was deleted (cut 42).

## Round 3

Cut pass and reader: openai/gpt-6.3-astra. Result: clean, the reader restated the lead. 30 cuts applied and 1 not found; the list below has the 31.

| # | Page | Cut | Answer |
|---|---|---|---|
| 1 | notification-proxy | "The messages in full: the first stock and reverted calls got" | Taken. |
| 2 | notification-proxy | the cherry-pick sentence | Taken: the section on `main` says that Qubes OS 4.3 ships 1.1.2. |
| 3 | extra-rpm-keys | drop "real" before sys-firewall | Refused, as in round 2. |
| 4 | video-companion 48 | the lead with the port name first | Refused: plain-English first sentence (user rule). |
| 5 | video-companion 49 | the first lead sentence | Taken. |
| 6 | stubdom audit | "four of them were only there, not yet in the stable repository" | Taken. |
| 7 | stubdom audit | the sentence on the second pass | Taken. |
| 8 | stubdom audit | the hardening sentence | Taken. |
| 9 | stubdom audit | "The audit showed no cross-boundary confidentiality or integrity break or other security impact ..." | Refused: "the audit showed no impact" claims more than the record, which says no impact was demonstrated. |
| 10 | stubdom audit | the index sentence | Taken. |
| 11 | vmm-xen 224 | drop the KSM clause | Refused, as in round 2 (style-check rule). |
| 12 | vmm-xen 226 | "Each returns before the function releases `domctl_lock`." | Taken. |
| 13 | libxl | delete "Only changing the net qube is blocked." | Taken: the lead says it. |
| 14 | libxl | the `sscanf` sentence | Taken. |
| 15 | rdevel 4.22.0 | the lead with the package name first | Refused: plain-English first sentence (user rule). |
| 16 | windows-utils 11 | the lead with the function name first | Refused, as in rounds 1 and 2. |
| 17 | windows-utils 11 | delete "Nothing changes without a caller of the new API." | Taken. |
| 18 | qvm-create-windows-qube 102 | delete "The cleanup is not in the current PR." | Taken: the sentence before says the PR changes only the signature check. |
| 19 | ansible-qubes 23 | the scenario sentence | Taken. |
| 20 | ansible-qubes issue-22 | the lead with `bombshell-client` in the first sentence | Refused: plain-English first sentence (user rule). |
| 21 | qubes-pass | the lead | Refused: plain-English first sentence (user rule). |
| 22 | qubes-pass | the missing patch sentence | Taken. |
| 23 | shared-folders | the missing patch sentence | Taken. |
| 24 | shared-folders | the package sentence | Taken. |
| 25 | grub issue-49 | "eight per branch" | Taken. |
| 26 | Whonix-Installer 5 | delete the repeated wizard sentence | Taken: the lead gives both facts. |
| 27 | Whonix-Installer 5 | the `cmd.exe` sentence | Taken. |
| 28 | Whonix-Installer issue-4 | the lead | Taken, with an ASCII apostrophe. |
| 29 | anon-gw 11 | the onion-grater sentence | Taken. |
| 30 | kloak 60 | the lead with the file name | Refused: plain-English first sentence (user rule). |
| 31 | kloak issue-59 | the lead with the script name first | Refused: plain-English first sentence (user rule). |

Reader, answer 5:

- mgmt-salt, "an existing qube with that name" right after the random name: it means `disp-mgmt-<target>`, and the sentence now says so.
- qubes-pass, `master` behaving wrongly although the fix is merged: the sentence now names the tested base, `master` at `528bff5`, before the fix. The same was done on shared-folders (`master` at `0a2fd607`).
- video-companion 49, the disclosure said every test ran on Qubes OS 4.3.2: the lint ran in a container, so the disclosure now says which ran where.

Reader, answer 6: the dated status lines, the copy note, the cleanup lines and the disclosure stay, for the reasons given in rounds 1 and 2.

## After round 3

Round 3 is the last round of this item. The four corrections above changed author text after it, so they went through a review of their own, item DOCS-PROOFS-09-A2-postfix (../COUNCIL/DOCS-PROOFS-09-A2-postfix/). Its artifact holds only the corrected passages, the old sentences and the reasons.

- Round 1, openai/gpt-6.3-astra: clean, lead restated. Its 6 cuts were all on the explanatory text of the review file, not on the corrected passages, so nothing on the pages changed. Its reader asked why the qubes-pass lead still said the command "still reports success" after the merge. The lead now puts the old behavior in the past tense, as the other pages of merged fixes do.
- Round 2, openai/gpt-6.3-astra: clean, lead restated. Two of its 5 cuts were on the explanatory text of the review file. Of the three on page text, "`ruddo.PassRead` returns the exit status of `pass` (`exit=2`)" was taken. The lead that names `qvm-pass show ENTRY` in its first sentence was refused, by the user's rule that a lead opens with plain English. "Tested on ... Logs:" was refused too: it is a fragment, and the other 25 pages say "This ran on ...". Its reader had no question that needed a change.
