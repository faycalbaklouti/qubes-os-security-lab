# EXP-U38: dom0's Fedora 41 base: which third-party packages see qube data, and which fixes they lack

| Field | Value |
|---|---|
| Rank | 8 |
| Category | `unspecified-high` |
| Hosts | aws2 (containers, source packages), perf3bm read-only for the package list |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Coverage table rows | 28 |

## Why it matters

dom0 is Fedora 41 plus the Qubes packages. The audit checked the Qubes-owned dom0 packages (`audit/tcb/dom0-bom-remaining-tcb.md`), checked Xen, the kernel and QEMU against every XSA (EXP-U24), and tested librpm and dnf for the update path (EXP-U1b). It did not ask the same question about the rest of dom0: the X server and its libraries, GTK and text shaping (window titles, notifications and menu entries come from qubes), the notification daemon, PipeWire and PulseAudio (audio streams come from qubes), systemd, Python, tar, gzip, scrypt, GnuPG and OpenSSL.

`EXP-U1/covered-clean.md` says so in one line: "Fedora 41 still receives updates was not checked."

The attacker is any qube, through data dom0 already accepts from it. The boundary is qube to dom0's user-space libraries. The result is a list, like EXP-U24's XSA table. It may well end with "nothing reachable is missing". That is worth knowing too.

## Already covered (read first, don't repeat)

- `audit/tcb/dom0-bom-remaining-tcb.md` (the seven Qubes-owned packages) and `audit/tcb/historical-qsb-gap-components.md` (the component classes of past QSBs).
- EXP-U24: the method and scripts for a per-advisory table (`EXP-U24/scripts/`).
- EXP-U1 and EXP-U1b: rpm, dnf5, libsolv, the order of checks in `qubes-receive-updates`; 55 of the 124 Qubes-signed package names in dom0 also exist in Fedora 41.
- `EXP-U5/covered-clean.md`: dom0 never runs an image library on bytes from a qube; how notification and menu text is sanitised.
- EXP-U22 (what `qubes-guid` passes on to the X server), EXP-U2 (udev, blkid, lvm2 on qube volumes), EXP-U3 (fwupd's libraries).

## Scope

The installed package set of a current R4.3.2 dom0 with vendor, build time and source package (take it read-only from perf3bm and from a nested lab). Fedora 41's update history and end-of-life date, from Fedora's own announcement and repository metadata. The Qubes r4.3 repositories (`current`, `security-testing`) for Fedora packages that Qubes rebuilds or patches.

## Method

1. Sort every non-Qubes dom0 package into one of three classes: (a) it parses or renders data a qube controls in a default setup, (b) only in an opt-in setup, (c) never. For (a) and (b) name the path, for example window title, `qubes-guid`, X property, window manager, text layout. Mark each path "shown in <lane>" or "by reading". This table is the first deliverable.
2. For classes (a) and (b), list the CVEs and upstream security fixes published after the installed build: later Fedora releases' changelogs and update notices, upstream advisories, distribution trackers. Decide per item: fixed in the installed build, not fixed, or not applicable to how Qubes uses the package. Keep the evidence (changelog line, patch present in the source package).
3. For "not fixed" items in class (a): can a qube reach the affected code with the data it controls? Read the path. If upstream has a regression test or a public test file, run it against the installed binary in a container with the same package. No new exploit work.
4. Report the table, the reachable-and-unfixed list (it may be empty) and a proposed action for each entry. Search qubes-issues for an existing issue about dom0's base release and link it.

## Expected proof

The package list with hashes. The classification table. For each CVE row the evidence behind the verdict. Container runs for the few items that have tests. Whether an advisory is "DoS only" is taken from upstream; say so.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u38-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U38/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
