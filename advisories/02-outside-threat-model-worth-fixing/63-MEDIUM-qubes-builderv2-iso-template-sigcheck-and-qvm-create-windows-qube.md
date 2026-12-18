# The Qubes ISO builder didn't verify cached template RPMs, and `qvm-create-windows-qube` installs an unverified script into dom0

The Qubes ISO builder downloaded the templates it bundles into an ISO without checking their RPM signatures, and the installer then installs them with `--nogpgcheck`. The installer of `qvm-create-windows-qube` checks the signature of the first commit of its repository, from 2019, and then copies whatever the current tip contains into `/usr/bin` of dom0. The ISO builder is fixed upstream since 16 December 2026. If you use `qvm-create-windows-qube`, [verify the tip before installing](#workarounds).

Both are supply-chain bugs in tools that build or install Qubes software, not in an installed system. For the ISO builder, the attacker is someone who can tamper with the download of the builder, for example on its plain-HTTP fetch or through a compromised mirror. That person could get an unsigned template into a genuinely Qubes-signed ISO, which every system installed from it then trusts. It needs an ISO build with `cache.templates` set, as in the official `R4.3/qubes-os-r4.3-iso-online-testing.yml`. For `qvm-create-windows-qube`, the attacker is someone with write access to the GitHub repository but without a maintainer key, and the user sees a genuine "Good signature" while their code lands in dom0. Both were shown with the real code in containers and harnesses; no ISO was built end to end and nothing ran in a live dom0. This belongs here because installed Qubes OS 4.3.2 systems aren't directly affected: `qvm-template` already enforces signatures.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale. The Qubes maintainers labelled the ISO builder issue `security` and `P: major`. |
| Affected | `QubesOS/qubes-builderv2` `12fc331b`, and `QubesOS/qvm-create-windows-qube` `3da35c5` (also the identical `arkenoi` fork `12900c8`), both upstream `HEAD` on 12 December 2026 |
| Shown by | The real `make iso-templates-cache` target in Fedora 41 and 44 containers, and a harness with the real `install.sh`, `git` and `gpg` |
| Fix | ISO builder: fixed upstream by [`qubes-builderv2#275`][pr275]. This repository has the revised patches [`01`][p01] and [`02`][p02] in [`final-completion-20261212`](../../patches/verified/final-completion-20261212/README.md). |
| Upstream | [#11391][i11391] closed by the merge of #275 on 16 December 2026. [#11392][i11392] (`P: default`) with [`qvm-create-windows-qube#102`][pr102], open with no review on 17 December 2026. |
| Workaround | Check the signed tip of `qvm-create-windows-qube` before installing ([details](#workarounds)) |

## Am I affected?

The ISO builder affects only people who build Qubes ISOs with a non-empty `cache.templates` list in their builder configuration. Installed systems aren't affected, because `qvm-template` on an installed system already enforces signatures. Nothing on an installed system shows whether its ISO was built from a tampered cache.

For `qvm-create-windows-qube`, run this in dom0:

```sh
ls -l /usr/bin/qvm-create-windows-qube 2>/dev/null           # installed at all?
qvm-prefs windows-mgmt netvm 2>/dev/null                      # should print nothing
ls /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy 2>/dev/null   # leftover Filecopy rules
```

## Workarounds

Before running `install.sh`, check the tip yourself inside `windows-mgmt`, after importing the maintainer keys and checking their fingerprints out of band:

```sh
git -C qvm-create-windows-qube verify-commit HEAD && git -C qvm-create-windows-qube log -1 --format='%GF %s'
```

If the commit isn't signed by a fingerprint you checked, don't install it. Then, in dom0, remove any leftover rule and the net qube:

```sh
sudo rm -f /etc/qubes/policy.d/25-qvm-create-windows-qube-*.policy
qvm-prefs windows-mgmt netvm ''
```

Repeat all three checks. The last two should print nothing. These commands weren't run on the lab dom0.

ISO builders on a `qubes-builderv2` from before the merge of #275 can update the builder, or add the two-line `rpmkeys --checksig` call from `01` to their local `Makefile`.

## Findings, most important first

| Item | What breaks, the rating and the patch |
|---|---|
| 1. `qubes-builderv2` `iso-templates-cache` | `dnf-3 download` ignores `gpgcheck=1`, and so does `dnf5 download`. The unverified RPMs go into the `gpgcheck=0` `[qubes-host]` repository, which wins over the signed template repository even at the same version. They end up on the signed ISO and are installed on first boot with `qvm-template install --nogpgcheck`. The CI of the ISO builder tests that unsigned packages abort the build, but CI never sets `cache.templates`. MEDIUM. Patch `01` (v2). |
| 2. `qvm-create-windows-qube` `install.sh` | `git verify-commit $(git rev-list --max-parents=0 HEAD)` checks the root commit of 2019. An unsigned, tampered tip is installed as `/usr/bin/qvm-create-windows-qube` in dom0, and the user sees a genuine "Good signature" from the key of the original author. It needs write access to the GitHub repository without a maintainer key. MEDIUM, hardening. Patch `02` (v2). |
| 3. The same `install.sh` | If `install.sh` stops early, for example because `git` is missing in a minimal template or after Ctrl-C, `windows-mgmt` keeps its net qube. LOW. Patch `02`. |
| 4. The main script of `qvm-create-windows-qube` | An early exit leaves the temporary `qubes.Filecopy` allow rule from `windows-mgmt` to the new Windows qube. `windows-mgmt` already builds the install media of that qube, so the rule gives it no new power. LOW, policy hygiene. Patch `02`. |
| 5. `openqa-tests-qubesos`, `qubes-infrastructure-mirrors` | A comment-parsing bug and a crash on HTTP redirects in the CI and mirror monitoring of Qubes itself. No security impact, tracker only. Patches `03` and `04`. |

### The ISO builder fix

The results of `make iso-templates-cache` were the same on Fedora 41 with `rpm` 4.20.1 and on Fedora 44 with `rpm` 6.0.2:

| RPM served for a template | Result |
|---|---|
| Unsigned, valid digest | Accepted before, rejected by the first patch and by v2 |
| Tampered payload | Accepted before, rejected by the first patch and by v2 |
| Signed with an unknown key | Accepted before, rejected by the first patch and by v2 |
| Fedora-signed RPM renamed as a template in `primary.xml` | Accepted before and by the first patch, rejected by v2 |
| Real signed Qubes 4.3 ITL and community templates | Accepted before, by the first patch and by v2 |

The first patch imported every `gpgkey=` from the kickstart repositories, including the disabled Fedora ones, which is why a Fedora-signed RPM passed. v2 skips those two sections and calls `rpmkeys` with the same flags as `qvm-template`.

Upstream fixed the issue with Frédéric Pierret's own pull request [`qubes-builderv2#275`][pr275], merged on 16 December 2026, which closed [#11391][i11391]. This audit's [`qubes-builderv2#273`](https://github.com/QubesOS/qubes-builderv2/pull/273) was closed in its favour.

### The `qvm-create-windows-qube` fix

The v2 of `02` differs from the first patch in two places. An `EXIT` trap that acted only on a non-zero `$?` did nothing after Ctrl-C, because bash reports `$?` as 0 there. And arming the trap before `qvm-create` also reset the net qube of an existing `windows-mgmt` that the script never created. v2 arms an unconditional trap only after `qvm-create` succeeds.

The trade-off: verifying `HEAD` fails closed when a tip is signed by a key that isn't in `maintainers.asc`. That is true for the current tip `3da35c5`, whose signer's key was added in the same commit, and it would have failed for most upstream tips between May 2024 and 11 December 2026. The keyring also comes from the clone being checked, so an attacker who controls the repository can add a key. After the fix the printed fingerprint is the attacker's, and the out-of-band fingerprint check of the README catches it. Before the fix that check couldn't catch anything.

The fix is [`qvm-create-windows-qube#102`][pr102] for [#11392][i11392], open with no review on 17 December 2026. [Advisory 53](53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md) has earlier download and error-code fixes for the same tool.

## How it was shown

The ISO builder ran the real `make iso-templates-cache` target in Fedora 41 and Fedora 44 containers, with unsigned, tampered, wrong-key and Fedora-signed RPMs, and with two real signed Qubes 4.3 template RPMs. `qvm-create-windows-qube` ran in a harness with the real `install.sh` and main script, with real `git` and `gpg` against the real upstream history, and with stand-ins for the `qvm-*` commands.

Not tested: an ISO built end to end or installed from a poisoned cache, a run of `install.sh` or the main script in a live dom0, and a real Windows install. Switching `conf/iso-online*.ks` in `qubes-qubes-release` from `http://` to `https://yum.qubes-os.org` is worthwhile defence in depth, but was left out of these patches.

## Corrections

| Claim | Outcome |
|---|---|
| `openqa-tests-qubesos` comment validation is a security issue | Refuted. Only allow-listed members of the Qubes organisation can trigger runs. Kept as a tracker-only fix. |
| The redirect crash of `qubes-infrastructure-mirrors` matters to users | Refuted. It only affects the internal monitoring of mirror delays. Tracker only. |
| Switching the builder from `dnf-3` to `dnf5` would fix the signature gap | Refuted. `dnf5 download` also accepts unsigned RPMs on Fedora 41 and 44. |
| The `arkenoi` fork of `qvm-create-windows-qube` needs its own fix | Not needed. Its `install.sh` clones the `ElliotKillick` URL, which redirects to `QubesOS`, so it never installs the code of the fork. |

[i11391]: https://github.com/QubesOS/qubes-issues/issues/11391
[i11392]: https://github.com/QubesOS/qubes-issues/issues/11392
[pr275]: https://github.com/QubesOS/qubes-builderv2/pull/275
[pr102]: https://github.com/QubesOS/qvm-create-windows-qube/pull/102
[p01]: ../../patches/verified/final-completion-20261212/01-qubes-builderv2-installer-template-sigcheck-v2.diff
[p02]: ../../patches/verified/final-completion-20261212/02-qvm-create-windows-qube-install-verify-and-cleanup-v2.diff

Models used: finding, patches and their review not recorded on this page, text by Claude Opus 5.5.
