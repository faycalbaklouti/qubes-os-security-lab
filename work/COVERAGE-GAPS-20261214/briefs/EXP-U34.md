# EXP-U34: A nested lab that runs the R4.4 development packages, and the regression set on it

| Field | Value |
|---|---|
| Rank | 4 |
| Category | `unspecified-high` |
| Hosts | aws4 private lab `u34` (16 GiB, 8 vCPUs), aws2 for package builds if needed |
| Effort | 8 to 12 hours |
| Depends on | nothing. EXP-U36 and the live parts of EXP-U35 and EXP-U41 wait for it, so start it first |
| Coverage table rows | 32 |

## Why it matters

Every live result of this audit comes from R4.3.2. The next release already exists as code: `qubes-vmm-xen` `main` is Xen 4.22.0 (`rdevel` build `xen-4.22.0-1.18`), `qubes-linux-kernel` `main` is 7.3.7, the stubdomain on `main` is QEMU 11.1.3 with Linux 6.18.62, and `qubes-core-admin` `main` (`e4f81ba1`, 14 Dec) is 478 commits ahead of `release4.3` (`d092db8b`, v4.3.55).

The lanes that looked at `main` say what they could not do. N2-core-fresh: "Nothing was tested live". IF1: the main packages "conflict with R4.3 dom0". ADV20-REMOTEVM: "Not covered: a 4.4 system". EXP-U16 finding 01 (the R4.4 development builds miss four XSA fixes that R4.3 has) rests on source and a hypervisor build.

This lane is tooling plus verification. It has no attacker of its own. It makes every boundary testable on the release where new code lands, and it shows which of our open fixes are still needed there.

## Already covered (read first, don't repeat)

- `INFRA4/SUMMARY.md` and `/srv/e2e/README.md` on the lab hosts: how labs are built from the base image.
- I3-e2e and EXP-U25: unattended installs from a signed ISO in a nested VM, and an in-place upgrade.
- EXP-U16 (versions and patch queues on `main`), N1-xen-fresh, N2-core-fresh.

## Scope and method

1. Find out how the development release can be installed today: the `r4.4` or `rdevel` repositories on yum.qubes-os.org, any development ISO or openQA image, the repository files in `qubes-release` for it, and `qubes-builderv2` `example-configs`. Write down what exists, with URLs, and check every signing key against `QubesOS/qubes-secpack`.
2. Build the lab. First choice: install from a signed development ISO. Second: a fresh 4.3.2 install moved to the development repositories the way the project documents. Third: build the dom0 and VM packages from the `main` branches with builderv2 on aws2 and install them. Say which path was used. A lab built from our own packages is labelled so in every later proof.
3. Bring-up checks: Xen and kernel versions, qubesd running, a template installed, sys-net, sys-firewall and sys-usb start, qrexec works, the GUI is visible on the lab's display, a disposable starts.
4. Regression set. Take the open security-tagged and `[bug:mid]` items from the tracker's `docs/submissions.md` whose proof has a script. Candidates are the pull requests that are still open among `qubes-core-admin` #997, #999, #1000, #1011, #1022, #1023; `qubes-core-agent-linux` #703 to #715; `qubes-core-qrexec` #256 to #262; `qubes-core-qubesdb` #88, #89; `qubes-gui-daemon` #190 to #200; `qubes-core-admin-client` #545, #546; `qubes-app-linux-usb-proxy` #66; `qubes-core-admin-linux` #254, #255. Check each one's state first. For each, run the proof's script and record one of: still reproduces on main, already fixed on main (name the commit), does not apply.
5. Check EXP-U16 finding 01 on the running hypervisor: are the fixes for XSA-524, 525, 535 and 543 in the installed build (package changelog and the SRPM's patch list)?
6. Save the lab as a base image that other lanes can overlay, under a new name next to the existing base image (never overwrite it), and write `LAB.md`: how to boot, update and reset it.

## Expected proof

`LAB.md`, the bring-up log, the image's sha256, and one table for the regression set with a log per item. Any regression on main that is a security problem goes to `finding-NN/` like in any other lane.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u34-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U34/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
