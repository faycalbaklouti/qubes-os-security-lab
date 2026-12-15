# EXP-U40: Debian, minimal and GNOME templates: Fedora parity, Flatpak and GNOME Software

| Field | Value |
|---|---|
| Rank | 10 |
| Category | `unspecified-high` |
| Hosts | aws4 private lab `u40` |
| Effort | 7 to 9 hours |
| Depends on | nothing |
| Coverage table rows | 69, 70 |

## Why it matters

Most live checks of this audit ran on `fedora-44-xfce`. The same repository ships Debian 13 and 12 templates, minimal templates and a GNOME flavour (`templates-itl`: `debian-13`, `debian-13-xfce`, `debian-13-minimal`, `debian-12*`, `fedora-44-minimal`, `fedora-44-gnome`), and Whonix and Kicksecure are built on Debian.

Several lanes say they did not run Debian. `EXP-U7/covered-clean.md` line 14: "Not inspected: `debian-13-xfce` and `whonix-18` template file systems". EXP-U27 finding 02: tested "not with a rebuilt RPM, a Debian template or real hardware". K2-e2e-apps: "Not tested: ... Debian and minimal templates". IF2: "no .deb builds". L4-e2e-net on `qubes-core-agent-linux#703`: "Debian packages ... not tested".

Debian differs where it counts. It has AppArmor instead of SELinux. It has other default handlers for files and URLs (EXP-U12 finding 01 depended on which helper `xdg-open` calls). `debian-13-xfce` has no `iptables` binary (ledger e5). Its sudo and polkit packaging and its systemd unit names differ.

This lane also covers the live path for the Summit talk "Installing software - the easy way": `qubes-gnome-software-plugin` was read in source only (ledger e4), forum guide #20984 on Flatpak in templates was read in source only (EXP-U30), and neither was run live over the updates proxy with `qubes.PostInstall` menu sync into dom0.

The attackers and boundaries are those of each original finding: another qube to this qube, a net qube to its clients, a qube to dom0 services that are fed by template tools.

## Already covered (read first, don't repeat)

- EXP-U6 (every chain of the live net-qube rulesets, Fedora 44), EXP-U7 (50 files in `/etc/qubes-rpc` and 16 in `/etc/qubes/rpc-config`, Fedora), EXP-U12 (file copy and open-in-qube paths; finding 01 on both Xfce templates), EXP-U21 finding 01, EXP-U27 findings 01 and 02.
- `docs/community-devuan-template-audit.md` for how a template was assessed as a whole.

## Scope

The templates named above from `yum.qubes-os.org/r4.3/templates-itl`, fresh and then updated. `QubesOS/qubes-core-agent-linux` Debian packaging (`debian/`, `series-debian-vm.conf`, `patches.debian/`), its `selinux/` policy (Fedora only), and the AppArmor profiles present in the Debian templates. `QubesOS/qubes-gnome-software-plugin` (`master` `13c83e0`, 623 lines; ledger e4 read it in source only and noted `debian/control` sets `Architecture: all` for a compiled `.so`), plus Flatpak and GNOME Software over the Qubes updates proxy in `fedora-44-gnome` and `debian-13` (Summit talk "Installing software - the easy way"; check whether the GSoC 2026 UI branches exist as open pull requests in `qubes-desktop-linux-menu` or `qubes-manager`).

## Method

1. Inventory for each template, compared with `fedora-44-xfce`: Qubes package versions, enabled units, hashes of the files in `/etc/qubes-rpc` and `/etc/qubes/rpc-config`, how passwordless root is packaged, sudo and polkit rules, the default handlers for the file and URL types that `qubes.OpenInVM` and `qubes.OpenURL` pass on, the firewall back end, whether SELinux or AppArmor is enforcing and for what, and the repository definitions and keys.
2. Rerun on Debian 13 the live checks whose result may depend on the template, and spot-check them on the minimal and GNOME templates: EXP-U12's open-in-qube cases and hostile file names; EXP-U6's ruleset walk with a Debian sys-firewall; EXP-U27 findings 01 and 02 with a Debian net qube; EXP-U21 finding 01. Build our open `qubes-core-agent-linux` fixes (the open pull requests among #703 to #715) as Debian packages and check that each one applies and behaves as on Fedora.
3. Flatpak and GNOME Software in `fedora-44-gnome` and `debian-13`: install `qubes-gnome-software-plugin` (if packaged, or built from `13c83e0`) and add a Flatpak remote through the updates proxy. Verify OSTree GPG verification on the template side, check whether a template-installed Flatpak app can leak past the updates proxy (`tinyproxy`), and verify that Flatpak-exported `.desktop` entries and icons crossing `qubes.PostInstall` to dom0 still hit `qubesappmenus/receive.py`'s allow-lists without bypassing them. Also check the `Architecture: all` Debian packaging note from ledger e4.
4. Minimal templates: which protections come from packages a minimal template does not install (for example `qubes-core-agent-networking`), and what the documentation tells users to add.

## Expected proof

The difference tables. For each rerun a before and after log on Debian next to the Fedora original. The Debian package build logs. A finding is a result that holds on Fedora and fails on Debian, or an exposure that only a Debian, minimal or GNOME template has.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u40-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U40/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
