# EXP-U33: Windows qubes: PV drivers under a hostile back end, and QWT-NG in a real guest

| Field | Value |
|---|---|
| Rank | 3 |
| Category | `architect` |
| Hosts | aws2 (clone, harness, driver build), perf2bm (Windows qube) |
| Effort | 9 to 12 hours |
| Depends on | nothing; must not share perf2bm's display lock with EXP-U50 |
| Coverage table rows | 77, 78 |

## Why it matters

A Windows qube with Qubes Windows Tools runs the Xen PV drivers in its kernel. Their peers are the net qube (xenvif and xennet), dom0 or a storage qube (xenvbd) and xenstored (xenbus). The attacker is a compromised net qube. The boundary is back end to Windows guest kernel: in the Qubes model a net qube must not be able to take over the qubes behind it.

Most of this code has no review record. The lab clone of `qubes-vmm-xen-windows-pvdrivers` never had its submodules initialised, so ledger s7 (lines 296 to 300) marks `xenbus`, `xeniface`, `xennet`, `xenvbd` and `xenvif` "NOT AUDITED". EXP-U11 (12 Dec) then read two files (`xeniface` `wmi.c`, `xenvif` `parse.c`), found one receive-path bug in a harness (mailed as an RFC to win-pv-devel) and wrote: "the PV network and block paths were read, not run".

QWT-NG (the Summit talk "QWT-NG") was reviewed in source on 11 Dec. Its one live proof says "no Windows guest or win-idd driver was involved".

## Already covered (read first, don't repeat)

- Ledger s7, advisory 40, `EXP-U11/SUMMARY.md` and `covered-clean.md`, EXP-U11-ver: `file-receiver.exe` against 36 hostile names live, the GUI agent's `capture.c`, `send.c`, `main.c`, xeniface ACLs listed live.
- L7-e2e-windows and L7b: how a Windows 11 qube was created on perf2bm and how drivers and agents were built with the EWDK through qubes-builderv2's Windows build script.
- sub-f6 and sub-vf6 (QWT-NG source review), advisory 64, proofs `xenproject__xenvif__gso-rx-length-validation` and `arkenoi__qubes-win-idd-driver__11`.

## Scope

1. `QubesOS/qubes-vmm-xen-windows-pvdrivers` `master` at `b3a10ee` (version 4.2.1, 8 Dec 2026) with its submodules at their pins: `xenbus` `1647577` (github.com/omeg/xenbus), `xeniface` `7b8732c`, `xennet` `cea8572`, `xenvbd` `db1af4d`, `xenvif` `94853a0` (xenbits `pvdrivers/win/*`). Clone on aws2 with `--recurse-submodules` and record the commits.
2. Peer-facing code first: xenvif receiver and transmitter rings, front-end state handling, checksum and segmentation offload; xennet's NDIS glue; xenvbd ring, front end, grant handling and indirect descriptors; xenbus store (replies from xenstored), event channels, grant table, suspend and resume; xeniface IOCTLs and who may call them.
3. The Windows vchan library and QWT components, only where a peer controls the input.
4. QWT-NG: `arkenoi/qubes-win-idd-driver`, `arkenoi/qubes-core-agent-windows`, `arkenoi/qubes-gui-agent-windows`, and the update subsystem the Summit talk names. Find it in those repositories and record which commit you read.

## Method

1. Line-by-line review with the back end as the attacker. Record every file with the line ranges read.
2. ASan and UBSan harnesses on aws2 for the ring and packet parsers, as EXP-U11 did for the GSO path.
3. Live on perf2bm: a Windows 11 qube with QWT 4.3.0-1 behind a throwaway net qube (no uplink is needed). Drive the guest from that net qube with short and oversized frames, bad checksum and segmentation metadata, ring index jumps and front-end state flaps. Attach a block device from a throwaway storage qube with odd sector sizes and state changes. Turn on Driver Verifier for the Xen drivers in the guest and collect any bugcheck.
4. Where a fix is written, build the driver test-signed, install it in the throwaway guest and repeat. Don't write crash inputs beyond what the stock and fixed comparison needs.
5. QWT-NG: install it in a second throwaway Windows qube and run its display driver and update paths the same way.
6. perf2bm rules apply: throwaway qubes only, no reboot, package swaps under the lock.

## Expected proof

The file list with line ranges. Harness logs. For each live item the guest's result on the stock driver and on the fixed one. Fixes for upstream drivers are prepared as `[RFC PATCH]` kits for win-pv-devel through the judge queue (security fixes only), and as an issue for the xenbus fork.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u33-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U33/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
