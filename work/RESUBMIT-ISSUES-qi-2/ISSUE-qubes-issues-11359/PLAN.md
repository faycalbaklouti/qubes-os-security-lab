# Plan: new bodies for eight of our own open issues on QubesOS/qubes-issues

Lane RESUBMIT-ISSUES-qi-2, version 6 (15 Dec 2026). Claude Fable 5.2 wrote versions 1 and 2 and the drafts of all eight bodies on 14 Dec. Claude Opus 5.5 wrote versions 3 to 6 on 15 Dec, after the writer gate moved this lane off Fable 5.2. It revised the prose of #11350, #11354, #11356, #11358 and #11359 and changed only the model line of #11351 and #11355. #11362 is unchanged since 14 Dec (body hashes and the transcripts in body-writers.txt).

## Problem

Eight issues predate the rules of 14 Dec 2026: #11350, #11351, #11354, #11355, #11356, #11358, #11359 and #11362. Their bodies are long, repeat what our fix PRs explain, show stale results or lab names, and have no `Models used:` line. The author rewrites each body in place. Only #11358 also gets a new title, because its kind tag changed.

## State of the threads (snapshot of 15 Dec 14:13 UTC)

All eight are open, and each has at least one open fix PR of ours. No maintainer disputes a finding. Only #11350 has comments by people. An Arch Linux maintainer confirms the regression there, and marmarek writes that community templates get no QSB, "But (if correct) this definitely want fixing". No comment quotes a sentence of a body. On 15 Dec marmarek asked a design question on QubesOS/qubes-gui-daemon#193, the fix for #11351; it doesn't dispute #11351. So no issue is skipped. Each queue item records the hash of the body it replaces, and the judge holds the item if the live body, its edit history or the comments changed.

## Options

- A. Pointer issue with a reproduction: the six template headings, the symptom first, numbered steps, one observable in Expected, the decisive output in Actual, the fix PRs, a tested workaround and the limitation, and one fold with the unpatched run.
- B. Pointer only: two or three sentences and the PR links.
- C. The current bodies with the model line added and the stale sentences cut.

B is shortest, but a maintainer can't triage it without opening the PR. Maintainers ask for steps and Expected/Actual when they are missing (https://github.com/QubesOS/qubes-issues/issues/11042, https://github.com/QubesOS/qubes-issues/issues/11015). C keeps each explanation twice and keeps the lab names in the folds. Maintainers object to verbose AI text (https://github.com/QubesOS/qubes-core-admin/pull/905), and on #11350 an Arch Linux maintainer found "the AI prose and wording choice" hard to follow (https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7583397382). ben-grande asked in the Qubes chat on 12 Dec that the PR carry the explanation (AGENTS.md 7d). In the issue study (references/issues-qubes.md), human bug reports with a command or code block were fixed more often (42% against 28%), as in https://github.com/QubesOS/qubes-issues/issues/11298 and https://github.com/QubesOS/qubes-issues/issues/10819.

Choice: A.

## Decisions

1. Release line: `R4.3` and the package NVR the bug lives in, as the per-issue table shows. #11351 names both unpatched builds it reproduced. #11358 names the two packages its two fixes change.
2. Brief summary: sentence 1 says what the user sees and names no file, function or variable. A `sec` item opens with its grounds: the attacker as subject, what they control, the boundary and the precondition with how common it is. The next sentences say what was shown and what wasn't. No QSB prediction and no severity words. A `bug` item that looks like a security issue says in one sentence why it isn't one (#11362).
3. Claims stay inside their evidence. An untested consequence says so ("could", "I expect", "I didn't test"). Scope is a necessary condition from the code and its history, never a count that no linked page shows.
4. Steps are numbered where the reader acts, and each says where it runs. This lane re-ran the printed steps of #11355 on a Qubes OS 4.3.2 lab on 14 Dec. The other steps describe or adapt the published runs:
   - #11350: three commands as root in the template, the commands of the run.
   - #11351: the reader builds and runs the published reproducer (sections 1 and 2 of its README). The numbered list says what its test program sends; it isn't a list of reader commands. Isolated test system and throwaway qube.
   - #11354: the reader takes the shipped hypervisor, saves a dom0 kernel, builds the initramfs and runs the probe script in a QEMU guest. Never on a real Xen system.
   - #11355: two commands in the user session of a qube; the application name and summaries are neutral.
   - #11356: four steps in dom0 on a test machine. The run did steps 3 and 4 from a script, which also ran the test daemon with `-f` and paused the other daemons; Additional information says so.
   - #11358: preparation in prose, because the run didn't log those commands. Then three dom0 commands: the restore command of the proof README (line 19), a tag listing, and the call from the restored qube. The `qvm-tags <qube> list` syntax was checked read-only on a lab dom0 on 15 Dec.
   - #11359: four dom0 steps with placeholders for devices dom0 can boot without.
   - #11362: steps in a Windows 11 qube with placeholders, adapted from a run that drove PowerShell remotely.
   Placeholders stand for lab names, addresses and passwords.
5. Additional information links each open fix PR as `QubesOS/<repo>#N` and says what it does or that the fix needs it. It may hold one cause pointer in one sentence with one permalink, a tested workaround with its cost where a run shows one (#11350: it removes keys you added), the affected or unaffected releases, one limitation and one untested item. A secondary run links its own record (#11354). #11351 has no cause pointer, because the mechanism is under discussion on #193. No issue mentions @ben-grande: that rule covers only newly filed issues.
6. Every issue ends with one fold of the primary unpatched case it reports. The fold has a summary line naming the run, the commands where the log recorded them, the complete output of that case, and a commit permalink to the raw log below the code block. A note says in general words what was renamed, where anything was (never the original lab strings). Boot messages, harness setup and cleanup, and parts that test a fix PR stay behind the permalink. #11359 links the proof folder of QubesOS/qubes-core-admin-linux#251 at c654971 and names the file by its ending. The file name trips the checker's lab-name rule, and a renamed copy would put the same log in the tracker twice. The model line and `Written with AI assistance.` come after the fold.
7. The brief limits title changes: "Write the new bodies (and titles, only where the kind tag changed)". So the seven titles with an unchanged tag are outside the edit this lane may make. Keeping them also avoids rename events on threads that maintainers labelled already. The checker flags the prefix of #11351, #11354 and #11359. #11350 and #11362 have prefixes it doesn't flag. All five are recorded exceptions.
8. #11358 becomes "Paranoid backup restore can leave backup-restore-mgmt on a restored qube [sec:low]". Only the tag changes, as the cross-family kind review decided, and QubesOS/qubes-core-admin#1032 carries `[sec:low]` already. The held retitle of QubesOS/qubes-core-admin-client#543 waits for a tracker commit that corrects one sentence of its proof README. This lane supplies the corrected folder, identical to the tracker folder apart from that sentence. The body links the corrected README as `PROOF_URL` and the raw log as `PROOF_BASE/raw/run-c543c.log`, the tokens the queue format and proof_step.py use. So both links point at the corrected commit. The publisher uploads the corrected folder and replaces the two tokens. The judge then checks that the README at that commit has the corrected sentence, runs one council round on the exact body to be posted, and applies the edit, the new title and the retitle of #543 together.
9. #11350 keeps `[sec:high]` and the grounds of the paragraph posted on 14 Dec after five council rounds, with "could" for the mirror attack that wasn't run.
10. Screenshots: #11351 keeps one full-screen pair from the 4.3.18 run, because the 4.3.20 captures show a pop-up with the name of another test qube. Its fold has the text of both unpatched runs and the workaround run. #11356 shows no screenshot: a window disappears, and the exit record says more. Its proof folder has the captures.
11. Model line: `Models used: finding by ..., verification by ..., review by ..., text by ....`, with no patch step on an issue. Earlier steps come from RESUBMIT-ATTRIB/attribution.json, `unknown` where it says so. Where the record credits a finding to work done after the issue was filed, the line says `finding by unknown, later analysis by <models>` (#11358). Verification also names the verifiers of a PR run that the body quotes. Review names each model with a record of reviewing the issue: the earlier reviewers, the kind reviews of 14 Dec (#11350, #11358), and each critic that returned a valid critique in its prose council or in the plan council, by the model that actually answered. Text names each model that wrote or revised the posted body; a model that changed only the model line is named for that.
12. Council: every round gets a RESPONSES.md. After a clean round, a body changes only for a factual error, a wrong or missing link, an incomplete model line, or a change the plan council asks for. The changed body gets one more round. The loop stops when the reviewed model line names every critic that returned a valid review. Points open after four rounds go to one arbiter round (#11350 round 5, plan round 5).

## Per issue

| Issue | Tag | Open fix PRs | Release line | Fold |
|---|---|---|---|---|
| #11350 | `[sec:high]` | QubesOS/qubes-builder-archlinux#83, QubesOS/qubes-core-agent-linux#712 | template `qubes-template-archlinux-4.3.0-202608190001` | the whole log (186 lines: before, workaround, after) |
| #11351 | `[sec:high]` | QubesOS/qubes-gui-daemon#193 | `qubes-gui-daemon` 4.3.18-1 installed, 4.3.20-1 from current-testing | version lines, runs 1, 3 and 5 in full (two unpatched builds, workaround) |
| #11354 | `[bug:mid]` | QubesOS/qubes-vmm-xen#226 | `xen-hypervisor-4.19.6-7.fc41` | hypervisor lines and the whole test-program output (lines 3-5, 596-609 of 615) |
| #11355 | `[bug:low]` | QubesOS/qubes-notification-proxy#24 | `qubes-notification-agent-1.1.2-1.fc44` | the whole run with the stock agent (lines 4-25) |
| #11356 | `[bug:low]` | QubesOS/qubes-gui-daemon#196 | `qubes-gui-daemon-4.3.20-1.fc41` | the whole run with the shipped package (lines 11-38) |
| #11358 | `[bug:mid]` to `[sec:low]` | QubesOS/qubes-core-admin-client#543, QubesOS/qubes-core-admin#1032 | `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41` | restore, tags and call with the stock client (lines 20-32) |
| #11359 | `[bug:mid]` | QubesOS/qubes-core-admin-linux#251 | `qubes-core-dom0-linux-4.3.26-1.fc41` | the boot with both options (lines 33-53) |
| #11362 | `[bug:low]` | QubesOS/qubes-core-agent-windows#19, QubesOS/qubes-windows-utils#11 | Qubes Windows Tools 4.3.0-1 | the three requests with the shipped tools (lines 13-24) |

## Left out on purpose

- detailed diagnoses that the fix PRs carry;
- post-fix traces of earlier patch versions;
- the Wine run of #11362 and the harness run of #11359, because real runs exist now;
- the old note of #11354 that no Qubes system booted the patched hypervisor;
- the timing numbers of the second trigger of #11351, which differ between issue and PR;
- the `rd.qubes.dom0_usb` remark of #11359, a second problem (https://github.com/QubesOS/qubes-issues/issues/11331);
- results for Arch template builds other than the one tested on Qubes OS.

## Record

- 14 Dec 20:15 UTC: version 1, option A. 20:55 UTC: version 2.
- 15 Dec 11:40 UTC: version 3. 14:10 UTC: version 4. 15:00 UTC: version 5 puts every decision of the record into the list above, after plan council round 3. 15:45 UTC: version 6, after plan council round 4.
