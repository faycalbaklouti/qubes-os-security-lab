# Answers to council round 7 (FINDINGS-EXP-U54, prose)

Round 7 was incomplete: GPT 6.3 Astra answered (5 blocking, 16 non-blocking), and Gemini 4 Neon and Gemini 4 Carbon timed out after 900 s. Their files hold only their first planning line. Every Astra point was checked against the logs and scripts and is answered here. The author is Claude Opus 5.5, through the writer gate.

Shortstat before: 71 files changed, 9291 insertions. After: 71 files changed, 9321 insertions. The growth is the two new reproduction sections that B4 asked for.

## Blocking points

| # | Point | Outcome |
|---|---|---|
| B1 | The install output has no start error; the error is in the `qubesd` journal, so the proposed recovery names the wrong condition. | Fixed. The error block is now introduced as the `qubesd` journal in dom0, in the same log, after "The install output has no error" (`first-run-10-install.log` lines 329 to 337). The recovery's condition reads "If it prints nothing and the `qubesd` journal in dom0 has the start error shown above (`journalctl -t qubesd`)". |
| B2 | "None of the eight had been reported" is not something the audit can know: a tester reported the file-copy failure. | Fixed. "This audit had reported none of the eight to the project ... A tester had already reported the file-copy failure of finding 5, as the drop 2 release notes say" (`drop2-03-source-check.log` lines 190 to 191). The last section says "This audit had sent no report" and "This audit publishes findings 2 to 8 here only." |
| B3 | "stopped it 8 seconds before the interface got its address" was not measured. | Fixed on both pages, and in the same claim on the SSH page: `ntpd` exited 8 seconds before the network setup script logged the address of the qube (`first-run-21-ntpd-check.log`: "ntp engine exiting" at 12:54:46, the script's line at 12:54:54). "Without network" became "its DNS probe failed". |
| B4 | The checks page and the image hygiene page lack reproduction steps, and two scripts call `guest-check.sh` under its old name. | Fixed. Both pages have a "How to reproduce" section. The checks page gives the two scripts that need no Qubes OS system with their inputs (from their usage lines), points to the first drop 2 script for unpacking a package, and says that `first-run-template.sh` copies the command list under its original name `guest-check.sh`. The hygiene page reads the image the same way and gives the `diff` for one of the three scripts, with the image paths of all three (`first-run-02-image-inspection.log` lines 339 to 341). The SSH page notes the same old name for its app qube script. |
| B5 | The SSH page's scripts don't remove qubes. | Fixed. "they create, start and change qubes with fixed names. The qubes were removed in a separate step", with the cleanup log linked. The do-not-run warnings on the other pages were checked against their scripts (`qvm-create`, `qvm-template install`, `qvm-remove`, `qvm-start` counts) and are accurate. |

## Non-blocking points

| # | Point | Outcome |
|---|---|---|
| 1 | Folder README repeats the before-and-after claim. | Fixed. "The drop 1 logs show 35 missing patches before the update and none afterwards." |
| 2 | "did not check the patched resolver code" seems to conflict with the archive comparison. | Fixed. "The audit did not disassemble the libc that the update installed." Same on the folder README. |
| 3 | "A differing hash shows that the image does not hold the patched file" is too strong. | Fixed. "A different hash rules out an identical copy of the file in the archive, but it does not show which change is missing." The drop 2 page already said so. |
| 4 | Put the Verify commands inside the workaround sequence. | Rejected. The brief asks for a separate verify command after the workaround, and the workaround step links to it and says to run it before the shutdown. |
| 5 | Date the branch observation. | Fixed. "On 15 December 2026 the project's `main` branch was at the drop 2 commit." |
| 6 | "could not repeat three tests": the update did run. | Fixed. "The second run had three limits." |
| 7 | The bare-metal row claims "the same" for a count that needs the network. | Fixed. "On bare metal, 0 installed patches and an empty `/var/syspatch`." |
| 8 | File-copy statuses. | Fixed. Receiver status 84 for the first two, receiver status 67 and sender exit code 96 for the link (`first-run-14-filecopy.log` lines 78 to 86). |
| 9 | "So the source and the image use different helper paths" repeats the diff. | Fixed. Deleted. |
| 10 | "the net qube can attempt logins" is not shown. | Fixed. "could attempt logins. The tests did not cover that case." |
| 11 | "without the service": the service defaults to on. | Fixed. "with a GUI, without switching the service on". |
| 12 | "Nothing configured the uplink" and "in the one test that was run". | Fixed. The page already states that the uplink was down with no address after it came back; the inference sentence became "The client then stayed offline until the test ended", and the proposal says "in the first run's test". |
| 13 | The repository key commands need their setup named. | Fixed. "The listing and download checks of the first run, from its script, with the test repository already prepared." |
| 14 | Update check lead, clause order. | Fixed. "The update check of an OpenBSD qube does not start with the default settings of dom0, so dom0 gets no notice ..." |
| 15 | USB: "The verdict stays the same". | Fixed. "The suspected race was not reproduced." |
| 16 | Drop 2 scripts: say where to run them, with absolute paths. | Fixed. "Run them from the `scripts/` folder, with absolute paths for the clone and the work directory", and the clone gets an absolute target. The five-column archive table stays, because the zero column is the result. |
| 17 | All pages: repetition and disclosure. | No change needed; Astra keeps the layout. |
| CHOICE | Check and recovery first for the install guide; documentation first for the net qube role. | Both already applied in round 6. |

## Rejected points that stay rejected

- Round 5, A-N7: "How to reproduce" stays as the heading on the repository key page.
- Round 5, A-N10: the grounds table stays below the lead.
- Round 7, point 4: the Verify section stays separate.
