# Whonix 18 and Kicksecure: an AppArmor escape through PAM helpers, and 14 more gateway, build and system fixes (15 patches across 38 repositories)

The main fix confines five PAM helper scripts in Whonix or Kicksecure qubes. Seven patches fix tools mostly optional or unused on Qubes. The last seven fix build, upgrade and packaging bugs with no security impact demonstrated.

None of the 15 qualifies for a Qubes security bulletin. See [advisory 52](../../../../advisories/02-outside-threat-model-worth-fixing/52-MEDIUM-whonix-kicksecure-apparmor-pam-helpers-corridor-hardened-kernel-kloak-and-live-config.md) (`0` QSBs). Tests ran on the host and in containers, not in a live Qubes VM.

## The patches

| Patch | What it fixes |
|---|---|
| [apparmor-profile-dist.patch](apparmor-profile-dist.patch) | Five PAM helper scripts run unconfined (`rUx`), so any confined process in the qube can run commands outside its AppArmor profile |

Other tools:

| Patch | What it fixes |
|---|---|
| [corridor.patch](corridor.patch) | The optional `corridor` gateway can bypass its IPv6 filter if forwarding is enabled later |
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

The Whonix and Kicksecure lead developer received all 15 by OpenPGP-encrypted mail on 10 December 2026.

The `kloak` newline check also went to GitHub as issue [Whonix/kloak#59](https://github.com/Whonix/kloak/issues/59) with pull request [#60](https://github.com/Whonix/kloak/pull/60). Both were open on 18 December 2026. On 16 December another contributor confirmed the bug on current `master` and proposed a different fix in the issue. Advisory 52 keeps the current state.

## How they were tested

Each file applies with `git am --whitespace=error` onto the upstream `origin/HEAD` of 9 December 2026, as recorded in the [manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json). Each test failed before (`rc=1`) and passed after (`rc=0`) the patch. The tests ran with AppArmor in the Linux kernel through `aa-exec`, in three `ip netns` namespaces, with `dpkg-buildpackage` and `lintian`, and in Debian 13 (Trixie) containers.

Two model families each reported `15/15 PASS` in round 3.

[collapsed: Review records]

The other 23 of 38 repositories audited `CLEAN`. The [coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e2-whonix-net-system-coverage.md) lists them, with the round-1 refutation and withdrawal of `apparmor-profile-torbrowser.patch`.

[collapsed: Base commit, scope and changes per patch]

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
