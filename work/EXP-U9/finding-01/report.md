# Finding 01: the installer makes dom0 trust the devel and community-templates keys for its own packages

Severity: LOW to MEDIUM (hardening of the dom0 update trust chain; no key compromise demonstrated).
Default configuration: yes, every system installed from the official R4.3.2 ISO.

## What is wrong

The last step of the Qubes OS installer runs `rpm --import /etc/pki/rpm-gpg/*`
(`qubes-anaconda`, `50-qubes.ks`, shipped as
`/usr/share/anaconda/post-scripts/50-qubes.ks` in `anaconda-core-41.35-3.fc41`).
The glob imports every key file that `qubes-release` ships, so the dom0 RPM
keyring of a fresh install holds five keys:

| Key | Imported by | Used by a dom0 repository |
|---|---|---|
| Fedora 41 | anaconda (`default_rpm_gpg_keys` in `qubesos.conf`) | yes |
| Qubes OS Release 4.3 Signing Key | anaconda (same list) | yes |
| Qubes OS Release 4.3 Unstable Signing Key | the glob (also in the `qubes-release` `%posttrans` list) | yes, `qubes-dom0-unstable` (disabled by default) |
| Qubes OS Release 4.3 Community Templates Signing Key | the glob only | no |
| Qubes OS Devel Host Packages Signing Key | the glob only | no |

`qubes-release`'s own `%posttrans` imports only the first three. Nothing in dom0
needs the last two in the system keyring: `qvm-template` checks templates against
its own keyring built from `/etc/qubes/repo-templates/keys/`
(`qvm_template.py`, `verify_rpm()`), and no file in `/etc/yum.repos.d` refers to
the devel key on R4.3.

RPM and dnf do not bind a key to a repository. A package is accepted if any key in
the keyring verifies it. dom0's update receiver
(`/usr/libexec/qubes/qubes-receive-updates`) and dnf's `gpgcheck=1` on the
`qubes-dom0-cached` repository therefore accept packages signed with the devel key
or the community templates key as dom0 updates.

## Who can use it

The UpdateVM (`sys-firewall`, `sys-net` or `sys-whonix`) is outside the TCB. dom0
relies on package signatures alone. `qubes.ReceiveUpdates` is allowed from the
UpdateVM at any time (`90-default-linux.policy`).

1. Without any key compromise, a compromised UpdateVM (or a mirror, since the
   UpdateVM applies the same key set) can answer a normal dom0 update with packages
   from the public devel repository (`yum.qubes-os.org/rdevel/current-testing/host/fc41`,
   4458 files on 12 Dec, for example `xen-hypervisor-4.22.0`, `qubes-core-dom0-linux-4.4.1`,
   `qubes-release-4.4`). They carry higher versions than the R4.3 packages, so the
   next `dnf upgrade` in dom0 moves a stable system onto unreleased development
   builds. The same was already possible with `unstable` packages, by the
   maintainers' choice; the devel key widens it to a whole development release.
2. The community templates key and the devel key become dom0 code-signing keys. If
   either is ever stolen, the thief can sign a dom0 package that every R4.3 install
   accepts. The separate keys exist so that this is not the case.

No dom0 code execution was demonstrated. Doing so needs one of the private keys or
a harmful package among the genuine devel builds; neither was looked for.

## Evidence

| Tier | What was shown | File |
|---|---|---|
| Live, three installs from the official ISO (nested lab, two bare-metal hosts) | all three keyrings hold the five keys; anaconda's log shows it imported two, the other three appear at the second the `%post` scripts ran | `poc/keyring-origin.log` |
| Live bare metal (`perf3bm`), read-only | the receiver's two checks (`rpmcanon`, `rpmkeys -K`) pass for two devel-signed packages with the installed keyring and fail with the three-key keyring | `poc/f1-check.log` |
| Live nested lab, end to end | the real UpdateVM calls `qubes.ReceiveUpdates`; dom0 refuses an unsigned copy and a copy signed with an unknown key, accepts the devel-signed package into `/var/lib/qubes/updates/rpm`, and `dnf upgrade` then offers it. Nothing was installed and the cache was emptied again | `poc/f1-e2e.log` |
| Container (Fedora 41, same `rpm` 4.20.1 and `dnf5` 5.2.17) | `dnf install` from a `qubes-dom0-cached` repository installs the devel-signed package with the installer's keyring and refuses it with the three-key keyring | `poc/f1-dnf-container.log` |
| KVM, official ISO, full unattended install, stock and patched | see "Fix" | `poc/install-stock.log`, `poc/install-patched.log` |

KSM was on in the nested lab and on the KVM host; it does not affect these results.

## Am I affected

```
rpm -q gpg-pubkey --qf '%{VERSION}-%{RELEASE}  %{SUMMARY}\n'
```

Affected if the list contains `b8d0b898-663c8aa7` (Community Templates) or
`1cbe626c-6942a63f` (Devel Host Packages).

## Workaround

```
sudo rpm -e gpg-pubkey-b8d0b898-663c8aa7 gpg-pubkey-1cbe626c-6942a63f
```

`qvm-template` keeps working for community templates because it does not use this
keyring. A user who switched dom0 to the devel repositories on purpose must keep
the devel key.

## Fix

`patch/0001-post-scripts-import-only-the-dom0-package-keys.patch` (for
`QubesOS/qubes-anaconda`): `50-qubes.ks` imports the same three keys as the
`qubes-release` `%posttrans` instead of the glob. One file, no behaviour change
for the stable, testing and unstable repositories.

Before and after, same harness: a full unattended install of the official ISO in
KVM (Xen booted, encrypted default layout, `@^qubes-xfce`), with the patched
`50-qubes.ks` laid over the installer through `inst.updates` and one extra
post-script that prints the keyring of the installed system at the very end.

| Run | Keys in the new system's RPM keyring |
|---|---|
| stock (`poc/install-stock.log`) | Fedora 41, Release 4.3, Community Templates, Unstable, Devel |
| patched (`poc/install-patched.log`) | Fedora 41, Release 4.3, Unstable |

Both installations ran to the end (1354 packages, boot loader, post scripts, power
off). Not run: the first boot and initial setup of the patched installation, and
a dom0 update on it. The container test above shows what the three-key keyring
does with a devel-signed package.

Not covered by the patch: systems that are already installed keep the two keys.
Whether `qubes-release` should remove them in `%posttrans` (it already removes old
keys there) is the maintainers' call, because it would also remove a devel key that
a tester imported on purpose.

A second option for maintainers: stop shipping the two key files in
`/etc/pki/rpm-gpg` on release branches. `qubes-dom0-update` also sends every
`RPM-GPG-KEY-*` file to the UpdateVM.

## Duplicate check

Not in the tracker (advisories 01 to 65, `docs/`, `verification/`, other EXP lanes).
No upstream issue or pull request found for `50-qubes.ks`, "rpm --import", or the
devel key in the dom0 keyring (GitHub search, 12 Dec 2026). `qubes-issues#10973`
introduced the devel key for weekly devel ISOs and does not discuss the keyring.
Advisory 63 and `qubes-issues#11391` are about the ISO builder not checking
template signatures, a different component.
