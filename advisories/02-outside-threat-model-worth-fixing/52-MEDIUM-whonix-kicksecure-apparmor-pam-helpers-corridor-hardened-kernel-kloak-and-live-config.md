# Whonix 18 and Kicksecure: an AppArmor escape inside the qube through PAM helper scripts, plus `corridor`, `hardened-kernel`, `scurl-download`, `kloak` and `live-config-dist` fixes (15 patches across 38 repositories)

A program that AppArmor confines in a Whonix 18 or Kicksecure qube could run commands without confinement in the same qube, through five PAM helper scripts that the base profile lets it start unconfined. Other fixes add an IPv6 lock to the optional `corridor` gateway, OpenPGP checks to the `hardened-kernel` build script and HTTPS-only downloads to `scurl-download`. There is no separate workaround: the fixes need updated packages.

None of this is a security vulnerability under the Qubes OS threat model. The AppArmor escape stays inside one qube, and the other items are in optional packages, the Kicksecure host live ISO, tools that Qubes doesn't use, or template builds. None crosses a boundary between qubes. The fixes are still worth having, because AppArmor confinement inside the qube is a protection that Whonix and Kicksecure promise, and `corridor` and `hardened-kernel` exist to enforce the checks that were missing.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale |
| Threat model | Outside: inside one qube, or optional and non-Qubes packages |
| Shown by | Kernel AppArmor tests, network namespaces, package builds and Debian 13 container suites. Nothing ran inside a live qube. |
| Fix | 15 patches in this repository |
| Upstream | Mailed to the Whonix and Kicksecure lead developer on 10 December 2026. `kloak` also has an open issue and pull request. |
| Workaround | None |

## What was audited

38 Whonix 18 and Kicksecure repositories were audited at their upstream `origin/HEAD` on 9 December 2026 ([manifest of the 204 repositories](../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json)), 1,262 tracked files in all. 15 have a patch and 23 are clean ([coverage ledger](../../verification/verified-patches/expansion/coverage-ledgers/e2-whonix-net-system-coverage.md)). `apparmor-profile-torbrowser` counts among the clean ones: its first-round patch was refuted and withdrawn ([Corrections](#corrections)).

## 1. `apparmor-profile-dist`: unconfined PAM helpers

`<abstractions/base.d/kicksecure>`, which `<abstractions/base>` includes, granted unconfined `rUx` execution of five bash scripts in `/usr/libexec/security-misc/`: `permission-lockdown`, `pam-abort-on-locked-password`, `pam-info`, `pam_only_if_login` and `pam_faillock_not_if_x`. GNU `bash` honours `BASH_ENV` and exported functions (`BASH_FUNC_*`) when `uid == euid`, even under `AT_SECURE=1` (`Ux`). So any confined unprivileged process could run commands unconfined inside the same qube.

The fix moves all five helpers to their own profile (`rPx -> security_misc_pam_helpers`), and reloads the caller profiles in `postinst` after `dh_apparmor` loads the helper profile. Under the helper profile, `permission-lockdown`, which the package `postinst` runs, still locks the top-level `/home/<name>` and the Qubes `/rw/home/<name>` directories from `02755` to `02750` (`capability fsetid`). It is denied (`EACCES`) access to `/home/<name>/*`, to directory listings, to plain files directly under `/home`, to `/tmp`, `/var/tmp` and `/dev/shm`, and to network sockets. Root running inside the helper profile keeps read access to `/etc/shadow` for `passwd -S` ([`apparmor-profile-dist.patch`](../../patches/verified/expansion/e2-whonix-net-system/apparmor-profile-dist.patch)).

## 2. Optional, host-live-ISO and non-Qubes packages

`corridor`, an optional Tor whitelisting gateway: the fix locks the `ip6tables` `FORWARD` chain with an idempotent `CORRIDOR_FILTER` `REJECT` chain before forwarding is enabled. A later `net.ipv6.conf.all.forwarding=1` then can't forward client IPv6 past `corridor`. It also skips the stdin `grep` of `corridor-load-ipset-logged --init` ([patch][corridor]).

`hardened-kernel`, an optional manual build script: the fix verifies `sha256sums.asc`, `linux-*.tar.sign` and `linux-hardened-*.a.patch.sig` against three bundled OpenPGP keys with separate roles, through `gpgv --output`, before `xz` and `tar` extract anything. It cleans up temporary files on any error ([patch][hardened-kernel]).

`usability-misc`: the fix adds `--curl-options=--proto --curl-options==https` to `scurl-download` (`scurlget`), so `http://` URLs and redirects from `https` to `http` are refused. It also fixes the Oracle keyring path and the `popd` in `check_hash()` of `dist-installer-cli`, and leaves the generated `dist-installer-cli-standalone` untouched ([patch][usability-misc]).

`live-config-dist`, on the host live ISO only: the fix changes the Polkit policy `com.kicksecure.install-host-calamares-wrapper` from a passwordless `yes` to `no`/`no`/`auth_admin`. It moves `fixkb-layout` out of `/dev/shm` into `/run/live-config-dist/fixkblayout` with mode `0700`, and fixes the `--device` `blkid` checks of `persistence-setup` and the `kernel_version` of `persistence-boot-sync` ([patch][live-config-dist]).

`kloak`, a Wayland daemon that Qubes doesn't use: the fix ends a startup deadlock in `applayer_config_init()` (`poll(-1)`) and its `POLLHUP` check. It rejects embedded newlines and `=` in what `find_wl_compositor` writes to `/run/kloak_wl_compositor_data`, and guards against 32-bit coordinate overflows ([patch][kloak]).

`swap-file-creator`, which is `skip-xen` by default on Qubes: the fix creates `/var/swapfile` under `umask 0077`, so it is `0600` from creation on the `fallocate` path; `btrfs filesystem mkswapfile` of Debian 13 already creates `0600`. It keeps the `HIBERNATION` `yes` or `no` setting for `calculate-swap-size` ([patch][swap-file-creator]).

`damngpl`: the fix uses the 3-argument Perl `open()` and flushes the last stanza at end of file ([patch][damngpl]).

## 3. Build, upgrade and packaging fixes

These seven fixes have no security impact demonstrated. [`qubes-template-kicksecure.patch`](../../patches/verified/expansion/e2-whonix-net-system/qubes-template-kicksecure.patch) and [`qubes-template-whonix.patch`](../../patches/verified/expansion/e2-whonix-net-system/qubes-template-whonix.patch) prefix the DKMS MOK paths in `04_install_qubes_post.sh` with `${INSTALL_DIR}` at template build time. Five more patches fix the `policy-rc.d` clean-up ([`legacy-dist.patch`](../../patches/verified/expansion/e2-whonix-net-system/legacy-dist.patch)), the lookup of read-only GPT and NVMe block devices ([`ro-mode-init.patch`](../../patches/verified/expansion/e2-whonix-net-system/ro-mode-init.patch)), the `QMLSCENE_DEVICE` fallback ([`vm-config-dist.patch`](../../patches/verified/expansion/e2-whonix-net-system/vm-config-dist.patch)), `SOURCE_DATE_EPOCH` under `nounset` ([`initializer-dist.patch`](../../patches/verified/expansion/e2-whonix-net-system/initializer-dist.patch)), and the `do_once` naming in `dist-vm-gui-all.postinst` ([`kicksecure-meta-packages.patch`](../../patches/verified/expansion/e2-whonix-net-system/kicksecure-meta-packages.patch)).

## How it was shown

The AppArmor fix was tested with the kernel's AppArmor, using `apparmor_parser` and `aa-exec` across `home.tor-browser.firefox`, `usr.bin.hexchat` and `usr.bin.systemcheck`. `corridor` was tested in three `ip netns` namespaces. The packages were built with `dpkg-buildpackage`, checked with `lintian` (0 errors, warnings or info), and an upgrade was tested with `dpkg -i`. `hardened-kernel` was checked against the real Linux `4.19.122` release files from kernel.org and `linux-hardened`, a matrix of 24 of 24 cases. `kloak` was built with GCC `-Wall -Wextra -Werror -fsanitize=address,undefined` and `-ftrapv`, and the rest ran in Debian 13 (Trixie) container suites. This is host and container evidence only, and nothing ran inside a live qube.

## Fix and upstream

The 15 patches are in [`patches/verified/expansion/e2-whonix-net-system/`](../../patches/verified/expansion/e2-whonix-net-system/README.md), with `SHA256SUMS.txt`. An OpenPGP-encrypted notice went to the Whonix and Kicksecure lead developer on 10 December 2026.

The `kloak` fix is also issue [`Whonix/kloak#59`](https://github.com/Whonix/kloak/issues/59) with pull request [`#60`](https://github.com/Whonix/kloak/pull/60), both open on 17 December 2026. Another contributor confirmed the bug on current `master` on 16 December and described a different fix in the issue.

## Corrections

The first round had a patch for `apparmor-profile-torbrowser`. It is refuted and withdrawn. Live kernel testing with `aa-exec` showed that in Linux `fs/proc/base.c`, `environ_open` calls `mm_access(task, PTRACE_MODE_READ_FSCREDS)`. That makes AppArmor mediate a `ptrace (read)` against the profile of the target task, which already denies reads of `/proc/<pid>/environ` across profiles with `EACCES`. Also, `@{pid}` expands at profile compile time to a numeric regex, which doesn't isolate sibling processes that share `home.tor-browser.firefox`.

## Code execution

A separate check asked whether any of the 15 patches touches control of the instruction pointer across a qube or Xen boundary. None does. The AppArmor helpers, `corridor`, `hardened-kernel` and `live-config-dist` work inside one qube or on the host live ISO, and `kloak` has no dynamic indirect calls.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

None of these 15 patches crosses a Qubes or Xen boundary. `apparmor-profile-dist` moves helpers in `/usr/libexec/security-misc/` inside the qube from `rUx` to `rPx -> security_misc_pam_helpers`, `corridor` locks the `ip6tables` `FORWARD` chain, `hardened-kernel` enforces `gpgv`, and `live-config-dist` is for the host live ISO only. Source-bound C `pc_guard` and `elf_cfg_check.py` testing of `kloak`, a Wayland daemon that Qubes doesn't use, covered the `find_wl_compositor` guard for newlines and `=` and the 32-bit coordinate overflow. It found `0` dynamic indirect calls and `PC_CONTROLLED = 0` before and after the fix. Verdict classes B and A2.

The records: [the proof][pc-proof], its [JSON verdict][pc-verdict], the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), and the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

Round 3 of the two reviews gave 15 of 15 PASS: [`anthropic/claude-fable-5-2`](../../verification/verified-patches/expansion/reviews/fable-5-2-e2-whonix-net-system-review.md) and [`google/gemini-4-carbon`](../../verification/verified-patches/expansion/reviews/gemini-4-carbon-e2-whonix-net-system-review.md). The [expansion ledger](../../verification/verified-patches/expansion/README.md) records the rounds. A reviewer noted that the auxiliary `Containerfile` in the audit workspace listed `wcurl` as a separate apt package, while Debian 13 ships `/usr/bin/wcurl` inside `curl`.

</details>

[corridor]: ../../patches/verified/expansion/e2-whonix-net-system/corridor.patch
[hardened-kernel]: ../../patches/verified/expansion/e2-whonix-net-system/hardened-kernel.patch
[usability-misc]: ../../patches/verified/expansion/e2-whonix-net-system/usability-misc.patch
[live-config-dist]: ../../patches/verified/expansion/e2-whonix-net-system/live-config-dist.patch
[kloak]: ../../patches/verified/expansion/e2-whonix-net-system/kloak.patch
[swap-file-creator]: ../../patches/verified/expansion/e2-whonix-net-system/swap-file-creator.patch
[damngpl]: ../../patches/verified/expansion/e2-whonix-net-system/damngpl.patch
[pc-proof]: ../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md
[pc-verdict]: ../../verification/pc-control-proofs/verdicts/lane-18-expansion-51-56.json

Models used: finding and patches not recorded, patch review by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Opus 5.5.
