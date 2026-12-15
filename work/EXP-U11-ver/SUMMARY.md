# EXP-U11-ver: Cross-provider sceptical verification of EXP-U11 (12 Dec 2026)

Cross-provider review (`gemini-4-carbon` verifying `claude-fable-5-2`'s `EXP-U11`), extra line-by-line coverage of `qubes-gui-agent-windows` and `xeniface/wmi.c`, live check of the Windows `qrexec-agent` hang lead, and full cleanup of `e2e-u11-*` on `perf2bm`.

## Per-item verdicts

| Item | Verdict | Key verification result & action |
|---|---|---|
| `EXP-U11-01` (`xenvif.sys` `ReceiverRingProcessLargePacket` GSO validation) | **Confirmed; patch improved** | Confirmed unfixed at upstream `xenvif` `master` `c042e3b5beb1` (and Qubes pin `94853a036fb3`) with no earlier guard in `ReceiverRingPoll`, `ReceiverRingProcessPacket`, or `ParsePacket`. Challenging `EXP-U11`'s 10-line patch uncovered three gaps: (1) it relied on 32-bit unsigned underflow wrapping `Length` near 4 GiB; (2) it left two `ASSERT(Info->...Offset != 0)` lines before the runtime check, crashing checked (`DBG=1`) builds on non-TCP GSO frames; and (3) it leaked detached `Payload.Mdl` pages whenever `Length == 0` (e.g. IPv4 total length 40 with trailing frame bytes) or `0 < Length < Payload.Length` reached `Length == 0` after segmentation, even with default LRO on. Refined patch passes 16/16 cases under `gcc` ASan/UBSan (release + `DBG=1`) and `x86_64-w64-mingw32-gcc -Wall -Wextra -Werror` with 0 leaks. Proof published (`1b25437a6a`) and anonymous `[RFC PATCH]` queued in `JUDGE-QUEUE`. |
| `EXP-U11-02` (`file-sender.exe` `ProcessDirectory` directory symlinks) | **Confirmed; issue-only (`[bug:low]`), no PR** | Confirmed at `qubes-core-agent-windows` `main` `02d51a15` (no duplicates; `C:\Users -> Q:\Users` root symlink from `relocate-dir` is unaffected). However, `EXP-U11`'s 8-line skip-reparse patch silently drops user-created file symlinks and directory junctions inside copied folders with no GUI warning, while `file-sender.c:190,223-235` has an unfinished `#if 0` `S_ISLNK` block requiring a maintainer design decision. Given 3 open PRs (`#19`, `#20`, `#21`) in `qubes-core-agent-windows` and no MSVC/EWDK installer build, published the live proof (`b19c7e836d`) and queued a `Minor bug report` `[bug:low]` issue-only item in `JUDGE-QUEUE`. |
| Open lead: Windows `qrexec-agent` hang after interrupted `Filecopy` | **Refuted (harness teardown artifact)** | `qrexec-agent.c` runs every data vchan in a separate `qrexec-wrapper.exe` process. Live tests on `perf2bm` (`live/ver-qrexec-check.log`) aborting 1 and 5 inbound `qubes.Filecopy` streams mid-transfer, killing `qvm-run` mid-command, and interrupting outbound `qrexec-client-vm.exe` left `qrexec-agent` responsive (`rc=0`, subsequent `qvm-copy-to-vm` succeeded). `EXP-U11`'s `NOTES.txt` shows `qvm-shutdown` had already been issued to `e2e-u11-win` at `16:04:16Z` before `t5b` ran at `16:05:19Z`. |
| Extra files skipped by `EXP-U11`: `qubes-gui-agent-windows` (`capture.c`, `send.c`, `main.c`) & `xeniface` `wmi.c` (post-11 Dec) | **Clean (added to `covered-clean.md`)** | Read all 2,704 LoC of `capture.c`/`send.c`/`main.c` at `e32cf3a0` (including framebuffer copy commits `790d5da`, `036b5a7`, `5f7f503`) and all 3,294 LoC of `xeniface/src/xeniface/wmi.c` at `e2ae4b01` (after Mounah's five 11 Dec commits). No new security or functional bugs beyond open QWT PRs `#15`/`#16` and Advisory 40 `PV-F3`/`PV-F5`. |

## Published proofs & Judge Queue items

- `EXP-U11-01` proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b25437a6a879aa07b2f3255525d01eb61af60c3/proofs/xenproject__xenvif__gso-rx-length-validation/README.md
- `EXP-U11-01` queue manifest: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U11-ver-xenvif-gso-rx-rfc.json`
- `EXP-U11-02` proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/README.md
- `EXP-U11-02` queue manifest: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U11-ver-file-sender-symlinks-issue.json`

## `perf2bm` cleanup

- Removed `e2e-u11-win` and `e2e-u11-snd` (`qvm-ls` verified `qubes_removed=OK`).
- Removed `/etc/qubes/policy.d/29-e2e-u11.policy` (`policy_removed=OK`) and `/root/e2e/EXP-U11` (`dir_removed=OK`) after archiving `ver-qrexec-check.log` to `EXP-U11-ver/live/`.
