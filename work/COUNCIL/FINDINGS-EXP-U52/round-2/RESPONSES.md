# Round 2 (prose): responses

Author: Claude Opus 5.5. Result: incomplete. GPT 6.3 Astra gave the one valid critique (7 blocking points). Gemini 4 Neon and Gemini 4 Carbon both timed out after 900 s; Carbon's file holds only its opening line. Round 3 runs on the revised patch. `git diff --shortstat` before: 24 files changed, 4839 insertions. After: 23 files changed, 4149 insertions (the uncited Fedora inventory is dropped). The prose pages grew only by the qualifications that the points below asked for.

## Blocking

B1. "decided each call the same way" (both advisories). Accepted. Advisory 05 now says the parser "gave the same decisions as the live run for every call that both tested". Advisory 06 says what the parser decided, and that both RemoteVMs carried the tag there but only one did in the live run. Checked against `checks/policy-decisions-grpc.txt` and `-ssh.txt`: the only call the parser checked that the live run didn't make is FileCopy on `remote-dev2` plus the call from `other`.

B2. "Calls through a RemoteVM keep working", "The test didn't use Ping", console blocks with untested output, the untested Salt command. Accepted. Both "How to check a fix" sections now show the direct Ping command without output. They state the expected answer in prose, say that the test made no direct Ping call, and cite the calls that did get that answer. The normal Ping output is given as what the run printed. The workaround names the three normal calls that were checked. The "applying an edited state was not tested" sentence comes before the command, and the result after it is "should".

B3. "the default RF Swift container runs as root". Accepted. The run retagged Alpine as `myrfswift:latest` (part 3 lines 26-28, part 2 lines 312 and 405). The proof README and the audit page now say RF Swift started a stand-in Alpine image with its default settings. The user that RF Swift's own images run as is listed as not observed. The template step is described as a direct RPM install; what the install script does is marked as read from the script.

B4. Kali removals. Accepted. The dry run proposes 17 removals (line 103, `Remv` lines 104-122). The log keeps only a filtered part of the apt list (lines 84-86). The page now lists the seven Qubes, Salt and dnf packages among the 17. It says the template inventory confirms only the three Qubes packages, since it lists no others, and it gives the loss of Salt management and dom0 updates as expected effects ("would probably", "couldn't") with "only the dry run was made".

B5. "Unfixed shaker files". Accepted. The audit page, the duplicates section and the qubes-task README now say that the packages contain files of those names, and that their contents were not compared, because the audit kept only the file lists.

B6. "Six other packages" and "each task package runs Salt". Accepted. All six packages, the task manager among them, carry key ID `4731b36c`; the task manager verified with the key in dom0. Four of the five task packages run Salt. The general statement is now that dom0 runs a package's install scriptlets as root, which is RPM behaviour and doesn't depend on Salt.

B7. "It ran each tool", "Bare-metal Qubes OS 4.3.2 showed four defects", "found no reports". Accepted. The opening now says the audit combined source review, offline policy checks and live tests. The first pass "tested parts of each", and each proof README says which. The Terraform README names the method next to each defect. The no-report sentence covers the new findings and the repositories searched, and says which repositories were searched again on 15 December.

## Non-blocking

N1. Boundary sentence in the opening. Rejected: the brief and the workspace rules require the four security grounds (attacker, control, boundary, precondition, what was shown) in the first lines. The policy mechanics stay in their own section.
N2. Order of sections. Accepted: "Am I affected?", "Workaround" and "How to check a fix" now come before "Why the rule only serves direct calls". The reporting channel stays under "Fix state", which is not a user instruction.
N3. "no existing test covers this rule". Accepted: "The project's 141 tests pass with and without the three lines."
N4. "three test arms", "Its relay qube", "the policy asks". Accepted: "ran three times", "The relay qube", "When the caller names the RemoteVM instead, the test policy asks".
N5. Audit page lead, table order, review chronology. Lead accepted: the page opens with the two findings. The findings table stays after "What was audited" and "How", the order the brief prescribes and the previous audit page uses. The version inventory is folded. "was done by another model family" is removed; model names stay in the trailer.
N6. Repeated "The first pass said". Partly accepted: the bullets are reworded with varied openings. Rejected as a table: long cells scroll sideways on phones (render check), and the previous audit page uses a list. The patch-history sentence is removed.
N7. "changed nothing in dom0 or sys-usb", "every app qube". Accepted: "The setup writes only inside the qube" (its printed root script, lines 179-234) and "the memory settings of `sys-usb` stayed the same"; "the app qube that was tested".
N8. Terraform delete. Accepted, as suggested.
N9. Fold secondary material. Accepted for the version inventory. The decisive comparisons and limits stay visible. The shared proof dependency is recorded in SUMMARY.md.
N10. Model lines and the file name. Model lines accepted: every page now names the verification models and "text review by GPT 6.3 Astra". The final round's critics are added once the round is clean. File name rejected: `docs/audits/exp-u52-2026-12-14.md` is prescribed by the brief and matches the existing audit pages of other lanes. Renaming it here would break the orchestrator's expected path.
