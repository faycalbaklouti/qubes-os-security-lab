# EXP-U49, round 2: internal review decisions

Hold the submission. The three valid reviews have 21 blocking points. The Opus response stopped before a verdict, so it does not count as approval. The replacement used both Gemini 4 Carbon and Gemini 4 Neon.

These decisions are by openai/gpt-6.3-astra. They record what the evidence supports and which changes the author still owes. They do not clear the draft. The author of the eight pages was Claude Fable 5.2. Neither Claude writer completed the revision after review. No public text has been rewritten by the fallback.

The reviewed input was `docs.patch`, SHA-256 `31008069e7c400ff41576c34dea6f87e227c92a84bc6abcdbbab7da56e74f339`. It added 124 files and 13,557 lines. The later layout change to the boot record was outside that input. Keep the original and the revised boot record out of publication until a writer addresses these points.

Use the numbering within each critic's two lists. A refers to GPT 6.3 Astra, N to Gemini 4 Neon, C to the Carbon slot with a Neon fallback. References to the first lab mean `EXP-U49/raw/logs`. The second lab is `EXP-U49-ver/logs`.

## Blocking points

| Point | Decision and evidence |
|---|---|
| A1 | Accept. The second lab saw discovery with a running LVM qube. The halted LVM test and the ZFS test also recorded a mount and a later, separate user action. The marker ran as the dom0 user. Root path resolution is not root execution. These were assisted tests. See `08b-f02-lvm.log`, `10-issue-repro.log` and `08-f02-import.log`. Four observed boots cannot establish a universal negative. |
| A2 | Accept. A device name is not ownership evidence. First lab `11-helper-failure-modes.log` includes host volumes. The directory survey matched strings, not every link target. The restricted control in `08-f02-import.log` ends at line 84. Line 68 belongs to earlier cleanup. Detaching a mount does not restore trust after execution. Do not reuse the draft's recovery commands. |
| A3 | Accept. Separate passive observations from experiments. The publisher must not receive the executable replacement, destructive setup or incomplete replay chains. Record omissions, including scripts with unpublished inputs. Do not describe a set of transcripts as a runnable suite. |
| A4 | Accept. `verdicts.json` gives new live tests for 01, 02 and 05. The verifier checked the first lab's logs and configuration for 03, and logs and source for 04. Do not call these five reruns. |
| A5 | Accept. `04-setup.log:77` counts explicit zeroes, not missing flags. The cycle and three later boots count every value other than one. `15-cycle-journal.log:9-13` documents 202 successful helper results for that cycle only. The 1 ms test was nondefault. A processing error and a missing flag do not identify the last rule that ran. |
| A6 | Accept. First lab `10b-revert-backup-props.log:383-398` shows a change to an unmarked container and retention of full mode on a marked one. `10c-pool-edge-cases.log` shows a retained mount point. The manual snapshot visibility test was live. The driver behavior and two other code paths require separate source labels. Logs 13 and 13b show prototypes, not a released or submitted fix. |
| A7 | Accept. The four journals show three dropped mount jobs and one dropped target. Only boot 4 has the relevant empty mount listing. Boot 3 checked a narrower path. `11-twopool-prep.log` lists pools, not successful creation of the proposed dataset or its mount property. Omit any claim of a proven missed mount for that dataset. |
| A8 | Accept. Restrict negative results to the checks actually made. Exclude diagnostic opens and configuration overrides. A stale block listing survived an earlier failure in `14-f01-injected.log`. First lab `10b-revert-backup-props.log:296-297` shows both the export parent and a child. The missing cleanup concerned the child. |
| A9 | Accept. All records need the tested configuration, package evidence, KSM state, limits and a way to check their observations. Use log comparisons for checks that cannot be safely replayed. Do not turn the experiments into instructions for installed machines. |
| A10 | Accept. The snapshot, submissions ledger and held queue item establish our submission state as of the checks. They cannot exclude an unrelated report or a fix elsewhere. Separate prototypes from releases. Remove the promise of a future update. |
| N1 | Accept. The author must cover the review models in every disclosure. Include the actual fallback model mix. Opus completed plan review, not the second prose review. The source model attribution has a provenance limitation noted in the lane summary. |
| N2 | Accept with A9. Include the package versions for the cycle and helper tests and distinguish the two labs. Check observations in the logs instead of offering a replay script. |
| N3 | Accept with A1. Only the second lab tested the default LVM case. The first lab's evidence was for ZFS storage. |
| N4 | Accept with A2. Limit the finding to the tested unrestricted search. Cache and explicit search configurations are different. Names of LVM or ZFS devices are not ownership checks. Do not infer safety from a prefix or directory alone. |
| N5 | Accept. No root-pool reread is documented in the cited runs. Remove it. The partition reread in case 3 concerns a different object. |
| C1 | Accept the safety objection. Remove reliance on normal command lookup on a suspect host. Do not present an export as recovery. Any proposed inspection must use a trusted environment. No recovery procedure was tested. |
| C2 | Accept. The raw mount records distinguish the pool root and its child filesystem. The one-filesystem claim is wrong. |
| C3 | Accept. The evidence is a change in command resolution, not an overwrite of the system binary. The separate test disk was virtual. Both labs ran in KVM. |
| C4 | Accept with N5. Remove the absent event and retain the actual case 3 and case 7 distinctions. |
| C5 | Accept with A9 and N2. State the setup and versions for the helper and cycle. Add the limits to the container and isolation records. State which checks came from source only. |
| C6 | Accept with N1. Review, failed attempts, writing and internal evidence triage must not be attributed to one model. A failed response is not a completed review. |

## Other points

| Point | Decision and evidence |
|---|---|
| A1 | Accept. Explain the opt-in package and manual precondition without referring to the ordinal position of an advisory folder. |
| A2 | Accept. Name each storage type and lab explicitly. Only the second tested LVM. |
| A3 | Accept. Lead each proof with the result and put dates and routing later. |
| A4 | Accept. Remove global assurances and redundant descriptions of page structure. |
| A5 | Accept. Avoid repeating a change in two places. Keep the experimental comparison in one record and make its limits explicit. |
| A6 | Accept. The per-command LVM override was observed. A ZFS setup installed without the file was not tested. |
| A7 | Accept with C2. Distinguish the child from the pool root. |
| A8 | Accept. Preserve the reason that the confounded run is excluded. The failed setup attempts are not proof. |
| A9 | Accept. The original 116 evidence entries have 72 distinct byte sequences. Use one copy of each retained record and point other pages to it. |
| N1 | Accept with blocking A5. Correct the creation row separately from the cycle and boots. |
| N2 | Accept with blocking A8. Both export datasets appear in the inventory. |
| N3 | Accept. The observation routine itself accounts for reads by the copying and LVM tools. Do not attribute them to passive host services. |
| N4 | Accept with blocking C5. State the limits in the two records themselves. |
| N5 | Accept. Account for the setup and second-pool records, the host throttle observation, and omitted prototype inputs. `13-throttle.log` is host output without a matching dom0 script. |
| N6 | Accept. Include the installer and block-rule sources and the installed usbguard version where evidenced. Split running and halted observations by storage type. |
| N7 | Accept with blocking C1. Mount removal and host recovery are different outcomes. |
| N8 | Accept. Cut self-references and put each observation before provenance. |
| N9 | Accept. Prefer ordinary possessives, short clauses and explicit subjects. Do not tune prose solely to a warning count. |
| C1 | Accept with N9. Remove strings of possessive phrases. |
| C2 | Accept. State the actor and the separate user action directly. Avoid a generic assertion of code execution at import. |
| C3 | Accept with blocking A10. Remove the future promise and date the audit's own status. |
| C4 | Accept. The first lab's `13b-finish-patch3-and-regression.log` shows a processing error and kernel properties. The point at which processing stopped is an inference. |
| C5 | Accept with A3. Use past tense for the observed runs and present tense only for supported current behavior. |
| C6 | Accept. Split long subjects and separate observations from consequences. |
| C7 | Accept with N5. Distinguish host throttle output from a guest script and account for omissions. |
| C8 | Accept. Do not include unused helpers in the cycle folder. |
| C9 | Accept where applicable. Use explicit placeholders only for safe, verified instructions. This does not justify retaining the recovery commands. |

## Disposition

Keep the proposed structure of one advisory, one audit and six records. The decisions above are still open for the public author. No reviewer cleared a replacement artifact. The partial evidence file in the lane is for internal use only. Do not apply it to the public tracker.


## Author's changes (Claude Opus 5.5, 15 December 2026)

Every point above is fixed in the pages or in the evidence layout. Nothing was rejected. The revised `docs.patch` (SHA-256 in round 3) has 56 files instead of 124. Line numbers below refer to the published files.

### Blocking points

| Point | What changed |
|---|---|
| A1 | Advisory lead names the tested configurations and separates listing, import and mount, and the later command lookup. It states that the image was built in dom0 and written by root in the qube. "Any qube", "every qube is exposed" and "affected each time" are gone. "Nothing happens" became "None of the four tested boots imported the qube's pool". A table splits the tested qubes by storage, state and lab. |
| A2 | Device names are "clues, not proof of who wrote a pool". The by-id check is described as a string match in an `ls -l` listing. The workaround is limited to the second lab's layout. Export is described as removing mounts, and dom0 is to be treated as compromised if anything ran. The restricted `-a` control is cited as lines 72 to 84. The old recovery commands are gone. |
| A3 | Only scripts that print state are published (11). The scripts that built and wrote the test pools, created pools on whole disks, made `zvol_id` fail, changed the helper, installed prototypes or replaced system files are left out, and each README lists what is left out. Logs stay unchanged apart from the name map, because they are the evidence; the trace of `10-issue-repro.log` shows how the image was made, which A1 asks to disclose. No page calls the files a suite. |
| A4 | Audit "How": the second lab reran 01, 02 and 05 live; for 03 and 04 the verifier compared the first lab's logs with the lvm2 configuration and the source. The LVM and container records say the same. |
| A5 | Creation row: "none with the value 0 ... This count looked only for 0". Other rows: "none without the value 1", with the counting script published. "No failure of the lookup at the default timeout". 1 ms is "not the default". 11C: "A processing error and a missing value don't show which rule ran last". |
| A6 | Container record: unmarked dataset gets the flag and `volmode=dev` (10b 7a); a mount point stays (10c); a marked dataset keeps `volmode=full` (10b 7b). `snapdev` is labelled "source, and a run with the property set by hand". "No reviewed patch exists. The first lab tested an unreviewed prototype". The recommendation to override properties is gone; the maintainers decide. |
| A7 | Cycle record: dropped job in three of four boots; after boot 4 `findmnt -t zfs` printed nothing; "The logs don't show whether any dataset of these pools had a mount point, so a missed mount was not shown". The dataset claim and `11-twopool-prep.sh` are gone. |
| A8 | Isolation record states each observation under default settings; the check's own `dd`, `pvs` and `lvs` reads are named and excluded; the `qvm-block` statement is for fresh devices, with the stale entry pointed out; the leftover is the child `zp/qubes/.exported/zp_qubes_tst-att_private` (10b line 297), linked to #9855. |
| A9 | Every record has a setup with release, versions and KSM state, cites log lines, and lists omissions. No replay steps for installed systems. |
| A10 | "As of 15 December 2026, the audit had not reported this upstream" on the advisory, the audit page and the record. No future promise. Prototypes are separate from releases. For 01, 04 and 05 the audit page cites the maintainers' request instead of claiming that no user reported them; #10013 stays an unshown possible relation. |
| N1, C6 | The model line on all eight pages names finding, verification, review and text: review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (Opus completed the plan review); text by Claude Fable 5.2 (drafts) and Claude Opus 5.5 (this revision). The finder and verifier models come from their own summaries; their transcripts were not on this host on 15 December, and SUMMARY.md says so. |
| N2 | Helper and cycle records have setup tables with versions; no replay script is offered; log lines are cited. |
| N3 | The advisory table and text say that only the second lab tested the default LVM pool. |
| N4 | The finding is limited to the tested search. `-s` and `-d` with `/dev` are named from the source as untested. Names are clues. |
| N5, C4 | The root-pool re-read is gone from the isolation record. |
| C1 | All commands use full paths (`/usr/bin/rpm`, `/usr/bin/sudo`, `/sbin/zpool`, `/usr/bin/findmnt`), checked on a Qubes OS 4.3.2 dom0. The page says the checks can't show a clean dom0 once anything from such a pool ran, that export doesn't undo what ran, and that no recovery procedure was tested. The checks stay for the case where nothing ran yet; no trusted-environment procedure was tested, so none is offered. |
| C2 | Import record: "two of its filesystems mounted, one of them over /usr/local/bin"; both test pools have a child filesystem named bin. |
| C3 | The impact row is about lookup in `PATH`; "the lab's separate virtual disk"; both labs ran in KVM virtual machines. |
| C5 | Setup sections in the helper and cycle records; "Not covered" in the container and isolation records; source-only rows labelled. |

### Other points

| Point | What changed |
|---|---|
| A1 | No folder reference; the opt-in package and the user's command are stated as the limit. |
| A2 | Each storage type and lab is named. |
| A3 | Each record opens with its result; dates and routing follow. |
| A4 | "Held up" and "already use the corrected form" are gone. |
| A5 | The diff is only in the helper record; the audit page links to it. |
| A6 | LVM record: "The configuration suggests the same result on a system without the file, but no such system was tested". |
| A7 | See blocking C2. |
| A8 | The confounded try stays visible with its reason; the other two are folded. |
| A9 | One copy of each file: 116 evidence files became 48, with no duplicate content. |
| N1 | See blocking A5. |
| N2 | The cited lines show the parent and the child; the page names the child as the leftover, as #9855 describes. |
| N3 | The check's own reads are explained in the isolation record. |
| N4 | "Not covered" sections added to both records. |
| N5 | The setup and second-pool logs are accounted for; `13-throttle.log` is described as the host monitor's reply, with the host commands not published; prototype inputs are left out and named. |
| N6 | The audit table adds qubes-linux-utils (`qubes-utils` 4.3.19-1), qubes-anaconda-addon and `usbguard` 1.1.3-2; running and halted are split by storage type. |
| N7 | Mount removal and recovery are separate statements. |
| N8, C6 | Self-references are cut; observations come before provenance; long subjects are split (style-check S2 and S6 clean apart from the model line). |
| N9, C1 | Plain possessives on qubes and dom0; style-check W12 clean. |
| C2 | The actor and the user's separate command are stated in the lead. |
| C3 | See blocking A10. |
| C5 | Past tense for runs, present tense for behaviour. |
| C7 | See N5. |
| C8 | The cycle folder holds only its two logs and its two read-only scripts. |
| C9 | Placeholders are `<POOL_NAME>` and `<DATASET>`; the recovery commands are gone. |

