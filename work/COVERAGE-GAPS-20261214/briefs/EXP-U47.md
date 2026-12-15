# EXP-U47: Stubdomain QEMU follow-up: the IDE targets, xen_pt and xen-platform, and the open QSTUB-02 run

| Field | Value |
|---|---|
| Rank | 17 |
| Category | `unspecified-high` |
| Hosts | aws2 (8 cores, 6 hours of fuzzing), perf3bm for one live confirmation |
| Effort | 8 to 10 hours including the campaign |
| Depends on | nothing |
| Coverage table rows | 7 |

## Why it matters

EXP-U20's fuzzing campaign (13 Dec) left three named holes. A hang (its finding 02) ended every IDE job after 3.6 to 23 minutes, so: "IDE coverage is thin; a re-run on a build with finding-02's fix is still open." `xen_pt`, the PCI passthrough emulation that sys-net and sys-usb use, and `xen-platform` "were not fuzzed". And QSTUB02-REPRO has a fix for the remaining unplug use-after-free in `lsi53c895a` but no observed crash on the unmodified code; its status is `blocked`.

The attacker is code with kernel rights inside an HVM qube. The boundary is the HVM to its own stubdomain QEMU. QEMU there is sandboxed, and by QEMU's and Qubes' rules a guest that stops its own device model has not broken a boundary. A bug here is step one of a chain at most. The expected value is modest. The lane closes holes that are already written down.

## Already covered (read first, don't repeat)

- `EXP-U20/SUMMARY.md`, `covered-clean.md`, `campaign-stats.md`, `campaign/scripts/` (build and target scripts), `finding-02/patch/`.
- EXP-U16, ledger s2, advisories 30, 38 and 46, qubes-issues#11403, `T6-live/SUMMARY.md` (the `xen_pt` Patch0005 check with an xHCI controller passed to an HVM).
- `QSTUB02-REPRO/SUMMARY.md`: the source trace, the fix, the upstream qtests it ran, and why it stopped.

## Scope

QEMU 9.0.2 with the Qubes `release4.3` patch queue, the tracker's published fixes and EXP-U20's finding-02 patches; QEMU 11.1.3 with the `main` queue. Targets: `piix3-ide` with `ide-hd` and `ide-cd`, and the `default-all` set; `hw/xen/xen_pt*.c` (configuration-space emulation in `xen_pt_config_init.c`, `xen_pt_msi.c`); `hw/i386/xen/xen_platform.c`; `hw/scsi/lsi53c895a.c` with unplug through `xen-platform` and through ACPI hotplug.

## Method

1. Rebuild EXP-U20's harness on aws2 from its kept scripts, add the finding-02 patches, and rerun the three IDE targets with the original time budget. Report executions and coverage next to the old numbers.
2. `xen_pt` can't be started without Xen. Take its configuration-space register emulation into a harness with a fake host device, and fuzz guest reads and writes of configuration space and of the MSI and MSI-X capabilities. Confirm any result live with T6-live's method.
3. `xen-platform`: add it to a fuzz target with stubs for the Xen calls it makes at start, or fuzz its I/O handlers alone.
4. QSTUB-02: let the fuzzer find the unplug-during-script path on unmodified QEMU master, with `lsi53c895a` and the unplug port in its I/O set, and check that the sanitizer reports disappear with the fix. If a model declines to produce test inputs, record that and leave the item blocked. Never claim a run that did not happen.

## Expected proof

Campaign statistics. The triage of every report against the tracker (new or already published). For new items, the stock and fixed result. QEMU's contribution policy asks for human-written reports, so results stay in the tracker unless they belong to the Qubes patch queue.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u47-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U47/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
