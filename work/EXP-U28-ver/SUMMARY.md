# EXP-U28-ver: independent verification of the six EXP-U28 documentation findings

All six findings were re-run from scratch on 14 Dec 2026 against QubesOS/qubes-doc `main` at `43dfee9c` (unchanged since the lane ran; re-fetched 06:57 UTC). Four are confirmed, one is confirmed with a corrected claim (02), one is downgraded (05), none is refuted. Five go out as documentation PRs, one per day; one stays in the tracker. Proof folder: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/README.md

| # | Finding | Verdict | Evidence tier | kind:priority | Where it should go | Proof |
|---|---|---|---|---|---|---|
| 01 | `firewall.rst` "single TCP port" examples use `qubes.ConnectTCP *` (every port); example 3's `+445` line never matches when added after example 1's | confirmed | live, bare-metal Qubes OS 4.3.2 (KSM off): page / patched / page again, and examples 1-4 under the patch | `sec:low` | PR to QubesOS/qubes-doc, lane's patch unchanged | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/01-connecttcp-single-port/README.md) |
| 02 | emergency restore steps 6 and 8 extract data before scrypt has verified it | confirmed, one claim corrected: the pipeline exits 0 only when the modified part is the last or only one; otherwise exit 2 after a partial write | real backups made on bare-metal 4.3.2, page's commands in a Debian 13 container without Qubes tools; 40 single-bit flips made without the passphrase; page / patched / page again; two-part regression | `sec:low` | PR, same diff, corrected commit message and body | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/02-emergency-restore-verify-first/README.md) |
| 03 | restored older-release templates keep the old repositories (qubes-issues#8701) | confirmed live (the lane had not run it); patch reworded and moved to the restore steps | live, nested 4.3.2 lab (KSM on at L0): official R4.2 template installed, backed up, restored, `qubes-vm-update`, then the upgrade guide's step | `bug:mid` | PR, "Related to QubesOS/qubes-issues#8701", first in the queue | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/03-restored-templates-old-repos/README.md) |
| 04 | `rpc-policy.rst` example under the name `qubes.FileCopy` never applies | confirmed | live, bare-metal 4.3.2: installed policy code for every request, real copies where the decision is allow or deny; page / patched / page again / name-only fix | `bug:low` | tracker only (no user report); manifest held | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/04-rpc-policy-filecopy/README.md) |
| 05 | Settings-tab note omits that DNS and ICMP stay allowed (qubes-issues#8892) | downgraded: the behaviour is confirmed, but the tab and the page's own screenshot state it; only the note's wording is ambiguous, and the lane's patch sentence ("rules that the tab doesn't show") was wrong | live, nested 4.3.2 lab: rules written by the dialog's model code, tcpdump on sys-net's uplink, four rule sets | `bug:low` | PR, "Related to QubesOS/qubes-issues#8892", last in the queue; the judge may drop it | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/05-firewall-settings-note/README.md) |
| 06 | `verifying-signatures.rst`: the "Good signature" line is also printed for a look-alike key | confirmed and strengthened: it also happens with every step of the page followed, when the imported key file holds a second key | real GnuPG 2.4.4 and the published 4.3.2 ISO on a plain Linux host; four keyrings | `sec:low` | PR, reworded patch | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/06-verify-iso-validity/README.md) |

Raw logs behind each row, in this lane dir (the proof folder holds name-scrubbed copies):

- 01: `logs/baremetal/f01-connecttcp.txt`; partial nested-lab run `aws4/logs/10-f01-connecttcp.attempt2-starved.txt`
- 02: `logs/baremetal/f02a-backup.txt`, `aws4/logs/32-f02b-restore.txt`, `aws4/logs/33-f02c-lastpart.txt`, one file per run in `aws4/restore/trials/`
- 03: `logs/mainlab/f03a.log`, `logs/mainlab/f03b.log`, tool outputs in `logs/mainlab/out/`, key check `aws4/logs/40-f03-key42.txt`
- 04: `logs/baremetal/f04-filecopy.txt`
- 05: `logs/mainlab/f05.log` (and `f05-first-run.log`), installed dialog code `aws4/logs/50-inspect-fwmodel.txt`
- 06: `aws4/logs/21-f06-signatures.txt`
- Sphinx: `logs/08-sphinx-build.txt`, `logs/09-sphinx-strict.txt`, `logs/71-v2-build.txt`, `logs/72-v2-restore.txt`, `logs/73-final-build.txt`; duplicates: `dup-check.md`

## What the re-check changed

- 02: the lane's backup had a single data part, so its "tar writes the file and the pipeline exits with status 0" was true for that backup only. With a two-part backup, a flipped bit in the first part gives exit 2 (`tar: Unexpected EOF`) after a partial `private.img` holding the changed byte was written (24 of 24 runs); a flipped bit in the last part gives exit 0 and the complete image with one byte changed (16 of 16 runs); `qubes.xml` (always one part) gives exit 0. The diff is unchanged (same `git patch-id`); commit message and PR body were corrected.
- 03: now run live. The restored R4.2 `debian-13-minimal` keeps `https://deb.qubes-os.org/r4.2/vm`; `qubes-vm-update` exits 0 after contacting only that repository and says nothing about it (agent 4.2.43 to 4.2.47, while r4.3 has 4.3.48); dom0 holds `qubes-agent-version 4.2`; after `qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade` the template is on r4.3 with agent 4.3.48. The note now sits in "Restoring from a backup" (which the migration section and the upgrade guide both send readers to), links the exact step, and no longer says the templates "stop receiving updates" (only the Qubes packages do).
- 05: the Firewall tab prints "All DNS requests and ICMP (pings) will be allowed", and the screenshot right above the note on the page shows that sentence. So this is a wording fix for an existing user report, not an omission. The new note mirrors the tab and says DNS means the Qubes DNS servers only (a query to another resolver was blocked).
- 06: also holds when every step of the page is followed and the imported release key file contains the published key plus a second key with the same user ID. The page's troubleshooting entry for gpg's warning lists only harmless causes. The patch sentence was made accurate for readers who checked a fingerprint by hand.
- 01 and 04: confirmed as stated. For 01, a stock Fedora 44 app qube has no other localhost listener that `qubes.ConnectTCP` can reach, so the exposure depends on what else the target runs; `90-default.policy` itself warns about the service and pins a port in its example. For 04, the name-only fix also works on 4.3.2 through `!compat-4.0`.

## Kind and priority, and why

`sec` is used where a boundary of the Qubes threat model is crossed with a binary before/after observable, and each such item states its grounds in the first lines of its README and planned PR body: 01 (compromised client qube reaches other localhost ports of the service qube; needs the recipe and a second service), 02 (whoever can change a stored backup gets modified data extracted; needs the manual procedure), 06 (whoever serves the download gets the page's stated criterion satisfied; needs the reader to wave through gpg's warning). All three are `low`: opt-in or rare paths, and for 02 and 06 the tool prints an error or warning. 03 is `bug:mid` (maintainers label the issue `P: critical`; the PR is only a pointer). 04 and 05 are `bug:low`.

## Duplicates, patches, spacing

- No duplicate: `dup-check.md`. We have no earlier PR on qubes-doc. Theme PR #1780 re-indents lines that patches 02 and 04 touch, and #1761 adds a paragraph next to patch 06; both need only a rebase by whoever lands second.
- All six patches apply on `main` one after another and build with Sphinx 8.1.3 in strict mode (`-W`, as Read the Docs runs this repository) with zero warnings: `logs/08-`, `09-`, `71-`, `72-`, `73-*.txt`. Final patches: lane's `0001` (01) and `0002` (04), and `patches-v2/` for 02, 03, 05, 06. Commits are unsigned, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.
- Manifests in `JUDGE-QUEUE/items/EXP-U28-*.json` were rewritten: title suffix, verdict, proof permalink, planned body from `planned/`, and `not_before` so that one qubes-doc PR goes out per day (03 first, then 02, 01, 06, 05). 04 is held with `not_before` 2099 and a "do not post" note. The doc team has 50 open PRs, 17 from one other AI-assisted contributor.

## Not done, and limits

- No second-family (Gemini) review ran in this lane, and none is claimed.
- The planned PR bodies in `planned/` were written by this lane, which could not start a prose subagent. The judge's prose and clarity pass is still due.
- 02: only single bit flips, no targeted change (defensive audit). A last part with highly compressible data was not tried.
- 03: the upgrade tool ran with `--only-update` on a shared lab; standalones and Fedora templates were not tested; the backup was made by 4.3.2 tools from a template built for 4.2.
- 05: the dialog's model code was called; the dialog was not clicked through.
- Side observations, not pursued: the emergency restore page calls the backup file `qubes-backup-<time>` while 4.3.2 writes `qubes-<time>`; `gui-domain.rst` sends readers to the ConnectTCP section for `sys-gui-vnc`.

## Environments and cleanup

- Package freshness: a dom0 update check with `security-testing` enabled offered only kernel packages (`aws4/logs/14-update-check2.txt`); the repositories' newest `qubes-core-agent`/`qubes-core-qrexec` for Fedora 44 equal the installed ones.
- Private nested lab `u28v` on aws4 (booted 05:36 UTC): too starved to finish (host load 60 to 100); used for the update check and a partial run of 01 only; destroyed 06:51 UTC (`aws4/logs/95-teardown-lab.txt`). aws4 work dir, ISO and container image removed (`logs/96-clean-aws4.txt`).
- perf3bm (01, backups for 02) and perf2bm (04): throwaway `e2e-u28v-*` qubes and `29-e2e-u28v.policy` removed; 04 ran under `/root/e2e/LOCK` with SWAP.log lines. My runs on perf3bm (06:19 to 06:25 UTC, own qubes and policy file only) overlapped with EXP-U23-ver's window there. The host carried stock packages during them: its SWAP.log has only EXP-U23-ver's "Arm 1 (stock unmodified, no dom0 file edits)" entries between 06:17 and 06:30 UTC, REBASE-1006's package swaps start at 06:30:59, and my logs record `qubes-core-dom0-4.3.53-1.fc41` at 06:19 and 06:21. Post-check at 09:56 UTC (`logs/99-postcheck.txt`): no `u28v` entry in `qubes.xml`, the policy directory, `/var/lib/qubes` or `/dev/mapper` on either host.
- Not this lane's, for the orchestrator: on perf3bm qubesd has been stuck in start-up since 06:52:35 UTC. REBASE-1006 holds `/root/e2e/LOCK`; its fifth `rpm -Uvh qubes-core-dom0-4.4.1-1.rbmain` has not returned, and four `lvm lvrename` processes for its `e2e-rebase-1006-m1` to `m4` volumes hang, so `qvm-*` and LVM queries block there. I touched none of it. One read-only `lvs` of my own post-check blocked on that lock and was stopped again (`scripts-local/99-kill-own-lvs.sh`).
- Shared main lab on aws (03, 05): one throwaway qube and one throwaway template, both removed; `qubes-dist-upgrade` was installed under `/root/e2e/LOCK` and removed again, dom0 package list identical before and after (SWAP.log lines 07:08 and 07:11 UTC).

## Model

Every step was done by `anthropic/claude-fable-5-2` (reasoning max). No step was declined or rerun on another model, and no subagent was used.
