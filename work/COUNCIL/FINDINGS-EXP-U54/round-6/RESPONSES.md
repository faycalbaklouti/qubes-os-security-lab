# Answers to council round 6 (FINDINGS-EXP-U54, prose)

Round 6 was incomplete: GPT 6.3 Astra answered (7 blocking, 17 non-blocking), and both Gemini 4 Neon and Gemini 4 Carbon timed out after 900 s with empty answers. The round does not count, but every Astra point was checked against the logs, the scripts and the source, and answered here. The author is Claude Opus 5.5, through the writer gate.

Shortstat before: 71 files changed, 9277 insertions. After: 71 files changed, 9291 insertions. The growth is the full package hash on the install page, the waiting check in the advisory, the two setup lines on the repository key page and the shutdown line of the proposed guide recovery.

## Blocking points

| # | Point | Outcome |
|---|---|---|
| B1 | The advisory's steps differ from the tested sequence: the second run waited for the updates proxy as well as the relink, and checked the result before any shutdown. | Fixed. The waiting step now prints both states with the echo line of `second-run-full-update.sh` (lines 41 to 48), and says what it printed (`proxy_ready=http://127.0.0.1:8082 reorder_running=no`) and what failed right after boot (empty proxy, `syspatch -c` could not resolve the mirror; `second-run-03-update-right-after-boot.log` lines 35 to 38). The checks under Verify now come before the shutdown, and the intro says that the second run used the steps up to the check of the result. The base-errata page points to the same check. |
| B2 | "check the package against the hash above" on the install page has only a cut hash above. | Fixed. The full SHA-256 is in a code block in the reproduction step. |
| B3 | The repository key commands omit the working directory and the two directories they need. | Fixed. The block starts with `cd /root/audit` and `mkdir dl chkdb`, and the sentence says that the script makes those directories before it uses them (`first-run-repo-scope.sh` lines 3 to 4 and 51 to 57). |
| B4 | "The first run's log has every command" is not true. | Fixed on the audit notes and the base-errata page: the log shows the results, and the linked script has the full commands. |
| B5 | "The first three scripts print each command before its output" is not true. | Fixed. "They show selected commands with their results, and the scripts hold the exact commands." |
| B6 | "OpenBSD's welcome mail" goes beyond the first line that was read. | Fixed. "The first line of `/var/mail/root` names an OpenBSD sender. The message itself was not read." |
| B7 | The net qube exception is conditional on a ruleset file, and "Inbound IPv4 still meets the stock rule set" reads as a claim about net qubes. | Fixed. The rules keep the stock IPv4 rules in place, and the script leaves the packet filter alone when `/var/run/qubes-pf.conf` exists and is not empty (source line 60). |

## Non-blocking points

| # | Point | Outcome |
|---|---|---|
| N1 | The advisory should open with the attacker. | Fixed. "A malicious net qube can attempt to exploit a known buffer overflow in the DNS resolver of qubes made from tester drops 1 and 2 ..." |
| N2 | "none of the 35 patches installed that OpenBSD had published" has a heavy subject. | Fixed. "Neither image records any of the 35 patches that OpenBSD had published for 8.0 by 14 December 2026." |
| N3 | "the upgrade puts the unpatched drop 2 files in place" needs its conditional. | Fixed. "would replace the updated root image with the unpatched drop 2 image". |
| N4 | The erratum 015 sentence is stranded. | Fixed. Moved beside the disassembly in "How it was shown". |
| N5 | The first sentence of the audit notes is long. | Fixed. Split in two. |
| N6 | The dom0 row is long, and the later listing has desktop files for the template only. | Fixed. Three sentences; "menu entries for both qubes, desktop files for the template" (`first-run-10-install.log` lines 363 to 377). |
| N7 | Not every second-run log ends with cleanup. | Fixed. "The three complete live-test logs of the second run end with cleanup sections" (each ends with `=== CLEANUP ===`). |
| N8 | The preparation note must cover the encoded file name. | Fixed. The note now names encoded forms of qube names, the second run's work directory and policy file, the two `grep` patterns in its scripts, and the heading changes in all second-run logs, so "Every other line is as the tools printed it" holds. |
| N9 | "The next start took 172 seconds" sits before a block that ends before that start. | Fixed. The sentence follows the block and links `first-run-12-template.log`. |
| N10 | The proposed guide lines differ from the recorded recovery. | Fixed. The proposal now has the lookup, the shutdown and the reset, in the order of `first-run-11-guide-as-written.log` lines 23 to 37, and says when to use them. |
| N11 | The repository key title implies that `enabled` decides the key lookup. | Fixed in part. The title now states the two facts without "so": "the repository file is enabled by default, and dom0 accepts its key for any template name". The finding as tested needs the enabled file, so the title keeps it. |
| N12 | Prefer the documentation fix for the net qube role. | Fixed. The documentation fix comes first, and the feature change is left to the project. |
| N13 | "recovered files ... identical to the image" names the wrong side. | Fixed. "files of that package recovered from the image are identical to the source". |
| N14 | Drop 1 had 33 kernel patches, not 36. | Fixed. "36 patches, up from 33 in drop 1. Both records name 26 kernel errata, from `001_ppp` to `035_pfafto`" (`first-run-02-image-inspection.log` line 306 and the errata line after it). |
| N15 | American English. | Fixed. "neighbor discovery" on both pages. |
| N16 to N18 | Keep the layout, the single advisory and the correction table. | No change needed. |
| CHOICE | Prefer checking and restoring the feature over `--skip-start` in the install guide. | Applied: the check and recovery come first, and the `--skip-start` paragraph keeps its note that the features after such an install were not checked. |

## Also changed

- The waiting-step point applied to the base-errata page too: its reproduction now waits for the proxy and the relink, with the advisory's check.
- The net qube setup block lacked `qvm-prefs obsd-net qrexec_timeout 900`, which the test script ran (`first-run-net-qube-test.sh` line 19). It is in the block now.

## Points of round 5 that stay rejected

- A-N7: "How to reproduce" stays as the heading on the repository key page. The brief asks every proof README for a reproduction part, and the page says which commands were not kept.
- A-N10: the grounds table stays below the lead. The brief asks for the four grounds first, and the table lets a reader check each one.
