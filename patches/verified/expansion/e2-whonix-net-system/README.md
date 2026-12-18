# Whonix 18 and Kicksecure: an AppArmor escape through PAM helpers, and 14 more gateway, build and system fixes (15 patches across 38 repositories)

The main fix closes an AppArmor escape: five PAM helper scripts ran unconfined inside Whonix or Kicksecure qubes. Seven patches fix tools that are mostly optional or unused on Qubes. The last seven fix build, upgrade and packaging bugs with no security impact demonstrated.

All 15 sit outside the Qubes security bulletin bar, in [advisory 52](../../../../advisories/02-outside-threat-model-worth-fixing/52-MEDIUM-whonix-kicksecure-apparmor-pam-helpers-corridor-hardened-kernel-kloak-and-live-config.md) (`0` QSBs). Tests ran on the host and in containers, not in a live Qubes VM.

## The patches

| Patch | What it fixes |
|---|---|
| [apparmor-profile-dist.patch](apparmor-profile-dist.patch) | Five PAM helper scripts run unconfined (`rUx`), so any confined process in the qube can run commands outside its AppArmor profile |

Other tools:

| Patch | What it fixes |
|---|---|
| [corridor.patch](corridor.patch) | The optional `corridor` gateway can forward IPv6 past its filter if forwarding is turned on later |
| [hardened-kernel.patch](hardened-kernel.patch) | The optional manual kernel build script extracts downloads before verifying them |
| [usability-misc.patch](usability-misc.patch) | `scurl-download` accepts `http://` URLs and redirects from `https` to `http`; also two smaller fixes in `dist-installer-cli` |
| [live-config-dist.patch](live-config-dist.patch) | On the host live ISO only: any user can start the installer without a password, and a helper lives in `/dev/shm` |
| [kloak.patch](kloak.patch) | The Wayland input anonymizer, unused on Qubes, can hang at startup and writes extra entries for Wayland paths containing newlines |
| [swap-file-creator.patch](swap-file-creator.patch) | New swap files are briefly world-readable (skipped on Xen by default) |
| [damngpl.patch](damngpl.patch) | A Perl tool opens its input with the two-argument `open()` |

Build, upgrade and packaging, no security impact demonstrated:

| Patch | What it fixes |
|---|---|
| [qubes-template-kicksecure.patch](qubes-template-kicksecure.patch) | The template build writes DKMS MOK files outside the image |
| [qubes-template-whonix.patch](qubes-template-whonix.patch) | The same, for the Whonix templates |
| [legacy-dist.patch](legacy-dist.patch) | A release upgrade can leave a `policy-rc.d` override behind |
| [ro-mode-init.patch](ro-mode-init.patch) | Read-only mode finds the wrong device on GPT and NVMe partitions |
| [vm-config-dist.patch](vm-config-dist.patch) | The software-rendering fallback reverses the condition |
| [initializer-dist.patch](initializer-dist.patch) | The SBOM build step fails when `SOURCE_DATE_EPOCH` is unset |
| [kicksecure-meta-packages.patch](kicksecure-meta-packages.patch) | A typo in a marker file name makes a one-time step run again |

## Where they were sent

All 15 went to the Whonix and Kicksecure lead developer in an OpenPGP-encrypted mail on 10 December 2026.

The `kloak` newline check also went to GitHub as issue [Whonix/kloak#59](https://github.com/Whonix/kloak/issues/59) with pull request [#60](https://github.com/Whonix/kloak/pull/60). Both were open on 18 December 2026. Another contributor confirmed the bug on current `master` on 16 December and described a different fix in the issue. Advisory 52 keeps the current state.

## How they were tested

Each file applies with `git am --whitespace=error` onto the upstream `origin/HEAD` of 9 December 2026, as recorded in the [manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json). Each test failed before (`rc=1`) and passed after (`rc=0`) the patch. The tests ran with AppArmor in the Linux kernel through `aa-exec`, in three `ip netns` namespaces, with `dpkg-buildpackage` and `lintian`, and in Debian 13 (Trixie) containers.

Two reviews from different model families passed all 15 in round 3 (`15/15 PASS`).

<details>
<summary>Review records</summary>

[`anthropic/claude-fable-5-2`](../../../../verification/verified-patches/expansion/reviews/fable-5-2-e2-whonix-net-system-review.md) and [`google/gemini-4-carbon`](../../../../verification/verified-patches/expansion/reviews/gemini-4-carbon-e2-whonix-net-system-review.md).

</details>

The audit found the other 23 of 38 repositories `CLEAN`. The [coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e2-whonix-net-system-coverage.md) lists them, with the round-1 refutation and withdrawal of `apparmor-profile-torbrowser.patch`.

<details>
<summary>Base commit, scope and changes per patch</summary>

### `apparmor-profile-dist.patch`

`Kicksecure/apparmor-profile-dist` at `f37b366626b0`. Scope: AppArmor confinement inside the VM (`<abstractions/base.d/kicksecure>`).

Replaces `rUx` on 5 bash scripts in `/usr/libexec/security-misc/` with `rPx -> security_misc_pam_helpers`, with a caller reload in `postinst`. `permission-lockdown` still locks `/home/<user>` and `/rw/home/<user>` (`02755 -> 02750`) through `capability fsetid`, while `/home/<user>/*`, `opendir`, plain files directly under `/home`, `/tmp`, `/dev/shm` and the network stay `EACCES`. Root inside the helper profile keeps read access to `/etc/shadow` for `passwd -S`.

### `live-config-dist.patch`

`Kicksecure/live-config-dist` at `c5c5fac9be14`. Scope: the host live ISO only, not installed in Qubes dom0 or VMs.

Tightens the Polkit policy of `install-host-calamares-wrapper` (`yes -> auth_admin`), moves `fixkb-layout` from `/dev/shm` to `0700` `/run/live-config-dist/fixkblayout`, and fixes the `--device` `blkid` guard of `persistence-setup` and `kernel_version` in `persistence-boot-sync`.

### `hardened-kernel.patch`

`Kicksecure/hardened-kernel` at `f80c55d1e21e`. Scope: an optional manual kernel build script, not in Qubes templates.

Enforces OpenPGP verification with 3 roles (`gpgv` `--output` against the bundled autosigner, Greg KH and Levente Polyak keys) and SHA-256 verification before `xz` / `tar` extraction, with `errexit`-safe cleanup of temporary files (`24/24` real-artifact matrix; `19` altered inputs rejected with `tmp-left=0`).

### `corridor.patch`

`Whonix/corridor` at `a2b49656def8`. Scope: an optional Tor whitelisting gateway, not the default in Qubes or `sys-whonix`.

Installs idempotent `ip6tables` `CORRIDOR_FILTER` `FORWARD` `REJECT` rules before forwarding is enabled, which blocks IPv6 leaks if `net.ipv6.conf.all.forwarding=1` is enabled later, and skips the stdin `grep` on `corridor-load-ipset-logged --init`.

### `kloak.patch`

`Whonix/kloak` at `bf7ab3569424`. Scope: a Wayland input anonymizer unused on Qubes.

Fixes the `poll(-1)` startup deadlock of `applayer_config_init()` and its `POLLHUP` check, rejects embedded newlines and `=` in `find_wl_compositor` for `/run/kloak_wl_compositor_data`, and guards 32-bit signed coordinate arithmetic (`-fsanitize=address,undefined` and `-ftrapv` clean).

### `usability-misc.patch`

`Kicksecure/usability-misc` at `a0b49c8aba95`. Scope: `scurl-download` (`scurlget`) and `dist-installer-cli`.

Adds `--curl-options=--proto --curl-options==https` to `scurl-download`, which blocks `http://` and `https -> http` downgrade redirects. Fixes the Oracle keyring path and `popd` in `check_hash()`. The autogenerated `dist-installer-cli-standalone` is unchanged.

### `swap-file-creator.patch`

`Kicksecure/swap-file-creator` at `ee8159e15a69`. Scope: swap file creation outside Xen and Qubes (`skip-xen` by default).

Wraps swap file creation in `( umask 0077 && ... )`, which closes the `0644` window on the `fallocate` path (on Debian 13, `btrfs filesystem mkswapfile` already creates `0600`), and keeps `HIBERNATION` `yes` / `no` in line with `calculate-swap-size`.

### `damngpl.patch`

`Kicksecure/damngpl` at `be23ff456289`. Scope: a Perl command-line tool, hardening only (the in-tree callers pass a literal path).

Uses the three-argument `open(my $fh, '<', $file)` and `if (@ARGV)`, flushes the final stanza at EOF, and validates the package and version syntax.

### `qubes-template-kicksecure.patch`

`Kicksecure/qubes-template-kicksecure` at `fe18de50024a`. Scope: build time only, no security impact demonstrated.

Prefixes the DKMS MOK paths in `kicksecure/04_install_qubes_post.sh` with `${INSTALL_DIR}`.

### `qubes-template-whonix.patch`

`Whonix/qubes-template-whonix` at `8f1826200a56`. Scope: build time only, no security impact demonstrated.

Prefixes the DKMS MOK paths in `whonix-gateway/04_install_qubes_post.sh`, which `whonix-workstation` shares, with `${INSTALL_DIR}`.

### `legacy-dist.patch`

`Kicksecure/legacy-dist` at `0b4ae9e679d2`. Scope: upgrade reliability, no security impact demonstrated.

Adds an `EXIT` trap that removes the `/usr/sbin/policy-rc.d` override, and fixes the option and guard control flow of `release-upgrade`.

### `ro-mode-init.patch`

`Kicksecure/ro-mode-init` at `08c4db247926`. Scope: boot reliability, no security impact demonstrated.

Resolves `UUID=`, `PARTUUID=` and `/dev/*` GPT and NVMe partitions through `/sys/class/block/<dev>/ro` instead of `sed 's/1//'`.

### `vm-config-dist.patch`

`Kicksecure/vm-config-dist` at `2e7ac8f4422b`. Scope: reliability of the GUI fallback, no security impact demonstrated.

Fixes the inverted `[ -z "${QMLSCENE_DEVICE}" ]` check in `20_software_rendering_in_vms.sh` and guards `sh -u`.

### `initializer-dist.patch`

`Kicksecure/initializer-dist` at `c79c9b03db52`. Scope: reliability of the SBOM build, no security impact demonstrated.

Uses `${SOURCE_DATE_EPOCH:-}` under `set -o nounset` in `76_sbom`.

### `kicksecure-meta-packages.patch`

`Kicksecure/kicksecure-meta-packages` at `546cf8949d96`. Scope: packaging reliability, no security impact demonstrated.

Corrects the `do_once` marker filename in `debian/dist-vm-gui-all.postinst`.

</details>

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
