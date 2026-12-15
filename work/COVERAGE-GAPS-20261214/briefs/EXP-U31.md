# EXP-U31: The stubdomain kernel's network path: which fixes since Linux 6.6.44 matter

| Field | Value |
|---|---|
| Rank | 1 |
| Category | `architect` |
| Hosts | aws2 (kernel build), aws3 private lab `u31`, perf3bm for a short confirmation |
| Effort | 7 to 9 hours |
| Depends on | nothing |
| Coverage table rows | 8 |

## Why it matters

Every HVM qube has a small Linux stubdomain that runs QEMU for it. In R4.3.2 that stubdomain's kernel is Linux 6.6.44 (`xen-hvm-stubdom-linux` 4.3.4-1, built in March 2025; `Makefile.vars`: `LINUX_VERSION := 6.6.44`). When the HVM qube has a net qube, the stubdomain holds the network front end and bridges the qube's traffic (`rootfs/init` lines 74 to 88: `brctl addbr br0`, `udhcpd`).

The attacker is a compromised net qube (sys-net or sys-firewall), which the Qubes threat model expects to happen, or the HVM guest itself. The boundary is net qube to stubdomain kernel. A stubdomain is a PV domain with device-model rights over its HVM, so code running there stands on the hypervisor interfaces that EXP-U19 and EXP-U26 audited. Affected setups: Windows qubes, standalone HVMs and every other HVM-mode qube with networking.

Lane EXP-U24 (13 Dec) found the kernel 28 months behind and counted 138 CVE fixes in the bridged network path of 6.6.y after 6.6.44. It left them unread: "Nobody checked which of them are built into the stubdomain kernel or reachable."

## Already covered (read first, don't repeat)

- `EXP-U24/finding-01/report.md`, `EXP-U24/evidence/perf3bm/live-stubdom-vif.log` and `evidence/aws2/logs/sd1.log`, `sd2.log`: XSA-522 and XSA-465 reach the stubdomain's netfront (denial of service only), XSA-544 does not.
- `EXP-U16/SUMMARY.md` and `covered-clean.md`: the stubdomain patch queue, `rootfs/init`, QEMU's sandbox flags, `evidence/stubdom-xsa544.txt`. Lines 218 to 221 list the submodules it did not audit.
- EXP-U20 (QEMU device models), EXP-U19 and EXP-U26 (what a stubdomain can do to Xen), GX-net (netfront and netback fixes already mailed).

## Scope

1. `QubesOS/qubes-vmm-xen-stubdom-linux`, `release4.3` at `45b6b8687b08` (Linux 6.6.44, QEMU 9.0.2) and `main` at `33cfacfd50a1` (Linux 6.18.62, QEMU 11.1.3): `linux/config/05-base`, `10-xen`, `20-qemu`, `30-boot-img`, `40-mem`, `50-full`, `linux/patches/`, `rootfs/init`, `rootfs/qemu-ifup`, `rootfs/qemu-ifdown`, `Makefile.stubdom`, `Makefile.vars`.
2. The network path inside the stubdomain: `drivers/net/xen-netfront.c`, `net/bridge/`, `net/core/` (skb, GRO and GSO handling), `net/ipv4/`, `net/ipv6/`, netfilter if it is built, the TAP device QEMU uses, and busybox 1.36.1 `udhcpd`, which answers the guest.
3. Upstream `linux-6.6.y`, `v6.6.44..v6.6.164`, limited to files the stubdomain configuration compiles.
4. The submodules `qrexec`, `usbproxy` and `pulseaudio/gui-agent` at the pinned commits, only for what the stubdomain build compiles and who can talk to it.

## Method

1. Build the stubdomain kernel on aws2 exactly as the spec does. Keep the final `.config` and the object list. From them, work out which fixed files are built. The first deliverable is a table: fix, file, built or not, who can reach it (net qube, guest, dom0 only).
2. For each built and reachable fix, read the fix and the 6.6.44 code and say what the unfixed bug gives a net qube. Use upstream's own reproducers and selftests where they exist. Don't write a new crash trigger for a memory-safety bug unless a fixed build is there to compare with.
3. Live check in the private nested lab: a throwaway HVM qube behind a throwaway net qube. Confirm the topology (`xl list`, the stubdomain's `device/vif` in XenStore). Run the net-qube side tests against the stock package and against a stubdomain package rebuilt with a newer kernel (6.6.164, and the 6.18.62 that `main` uses if the `release4.3` tree takes it).
4. Regression with the rebuilt package: an HVM boots with and without PV drivers, its network works, audio and USB passthrough to the HVM work, and sys-net and sys-usb (HVM by default) start.
5. Repeat the topology check and the regression set once on bare metal (perf3bm, throwaway qubes, package swap under the lock).
6. If nothing reachable turns up, the result is still an update request with evidence: the fix table and a tested kernel bump.

## Expected proof

The fix table. For each reachable item, a stock and a rebuilt run in the nested lab with the stubdomain console log. The regression runs. A tested change to `Makefile.vars` and the kernel configuration for `release4.3`. A security claim needs a shown effect of the net qube on the stubdomain beyond a crash of that one qube's device model; otherwise the item is a reliability or hardening item.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u31-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U31/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
