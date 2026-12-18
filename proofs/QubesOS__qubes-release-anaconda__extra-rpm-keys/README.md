# Fresh R4.3 installs trust the devel and community-templates signing keys in dom0 (fixed another way)

A Qubes OS 4.3.2 dom0 installed from the ISO has five keys in its RPM database, but its repository files name only three of them. The installer's `50-qubes.ks` runs `rpm --import /etc/pki/rpm-gpg/*`, which imports every key file that `qubes-release` ships. For the weekly devel ISOs (qubes-issues#10973), `qubes-release` started shipping `RPM-GPG-KEY-qubes-devel-primary`. Since then the import also takes the "Qubes OS Devel Host Packages Signing Key" `1cbe626c` and the "Qubes OS Release 4.3 Community Templates Signing Key" `b8d0b898`. dom0 accepts any update package signed by a key in that database. So the UpdateVM can hand dom0 a development build from `yum.qubes-os.org/devel/` during a normal update. This is the same problem as qubes-issues#8632, which `qubes-release` fixed for the scriptlet but not for the installer.

The attacker is a compromised UpdateVM. It can't sign anything: it can only pick among builds that Qubes signed with the devel key. No full devel upgrade of dom0 was run.

This record tested two patches: a `qubes-release` update that removes the two keys, and an installer change that imports only the keys dom0 uses. They went upstream as [QubesOS/qubes-qubes-release#38](https://github.com/QubesOS/qubes-qubes-release/pull/38) and [QubesOS/qubes-anaconda#42](https://github.com/QubesOS/qubes-anaconda/pull/42), for [QubesOS/qubes-issues#11404](https://github.com/QubesOS/qubes-issues/issues/11404). On 16 December 2026 marmarek closed both pull requests as obsoleted by [QubesOS/qubes-core-admin-linux#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254), and closed the issue as completed. In [his words](https://github.com/QubesOS/qubes-issues/issues/11404#issuecomment-7770142389): "Now keys imported into dom0's rpmdb don't matter for updates verification, only keys from _enabled_ repositories are used."

#254 was merged into `main` on 15 December, and [its record](../QubesOS__qubes-core-admin-linux__254-keyring/README.md) tests it. On 18 December the `release4.3` branch of qubes-core-admin-linux was still at version 4.3.26, without it. The [Am I affected?](#am-i-affected) check below still applies to a 4.3.2 system without that change.

## Result

| Check | Result |
|---|---|
| Keys after a real ISO install, read-only, on a bare-metal Qubes OS 4.3.2 dom0 | 5 keys. `b8d0b898`, `1cbe626c` and `9baef944` were imported at 10:06:20, during the `%post` scripts of the installer. |
| Before: the UpdateVM sends `qubes-rpm-oxide-0.2.9-1.1.fc41` from the devel repository, with stock `qubes-release-4.3-6` | `qubes-dom0-update --downloadonly` exits 0, and the package is accepted into the update repository of dom0 |
| After: the patched `qubes-release-4.3-6.1` is installed and its own `%posttrans` unit started, on the same dom0 | keys left: `e99d6ad1`, `7f3fada4` and `9baef944`. The same devel build is refused (`Error canonicalizing ...`), exit 1. |
| Regression: the UpdateVM sends the normal R4.3 build `qubes-rpm-oxide-0.2.9-1.fc41`, patched | exit 0, received |
| Opt-in: a dummy package named `qubes-repo-devel` is installed, patched | `1cbe626c` is kept |
| The patched `%post` body of `50-qubes.ks`, in a Fedora 41 container with `qubes-release` installed (4.3 and main/devel) | 4.3 imports only `e99d6ad1`, `7f3fada4` and `9baef944`, and devel imports `e99d6ad1` and `1cbe626c`. exit 0 |

The first row ran on bare metal, the last in a container. The four rows between them ran in the live dom0 of a Qubes OS 4.3.2 test system in KVM, and [the live log](live-e2e-qubes-release.log) has them.

## How it was tested

The UpdateVM part uses the real sys-firewall and the real `qubes.ReceiveUpdates` path. To play a compromised UpdateVM, the test bind-mounts a two-line script over `qubes-download-dom0-updates.sh` in sys-firewall, and the script sends a chosen RPM. Both RPMs were downloaded from `yum.qubes-os.org` in that run.

The test dom0 was installed with a different procedure. So before the run, its key set was brought to the fresh-install state with the same command the installer runs, `rpm --import /etc/pki/rpm-gpg/*`. The bare-metal log shows that this state comes from a real ISO install.

The test system runs Qubes OS 4.3.2 with `qubes-release-4.3-6`, `qubes-core-dom0-linux-4.3.26`, `rpm-4.20.1` and `dnf5-5.2.17`. Its dom0 runs in KVM, with KSM on in the host, and nothing here depends on timing or memory. The patched RPM was built from `release4.3` plus `qubes-release.patch` in a Fedora 41 container ([build.log](build.log)). The sha256 of `qubes-release-4.3-6.1.fc41.noarch.rpm` is `617310ad...277751`, the same file that was installed in dom0.

The first attempt of this run couldn't start the transient `%posttrans` unit by hand, because the helper stopped its timer first, which unloads the unit. That attempt changed no keys, and the live log above is the rerun.

## Not covered

- A full Anaconda ISO install with the patched `50-qubes.ks`. Its `%post` body was run in a container root with `qubes-release` installed.
- A devel ISO.
- The real `qubes-repo-devel` package. A dummy with that name was used, which is all the `rpm -q` check looks at.

## Files

| File | What it holds |
|---|---|
| [live-e2e-qubes-release.log](live-e2e-qubes-release.log) | the before, after, regression and opt-in runs in the live dom0 |
| [baremetal-install-keys.log](baremetal-install-keys.log) | the keyring and installer logs of a bare-metal R4.3.2 install |
| [ks-test.log](ks-test.log) | the stock and patched `50-qubes.ks` bodies on 4.3 and devel `qubes-release` |
| [build.log](build.log) | the patched `qubes-release` builds for `release4.3` and `main`, with their `%posttrans` scripts |
| [qubes-release.patch](qubes-release.patch), [qubes-anaconda-50-qubes-ks.patch](qubes-anaconda-50-qubes-ks.patch) | the changes |
| [e2e-release.sh](e2e-release.sh), [ks-test.sh](ks-test.sh), [build.sh](build.sh) | the scripts that produced the logs |
| [earlier-run-live-e2e.log](earlier-run-live-e2e.log) | an earlier live run of a previous version of the patches, with the same before and after result. The current patches differ only in shell style; the scripts above show what changed. |
| [devel-install-2026-12-14/](devel-install-2026-12-14/README.md) | the reverse case, seen on 14 December: an R4.4 development install trusts the R4.3 keys |

## Am I affected?

```
rpm -qa gpg-pubkey --qf '%{VERSION}  %{SUMMARY}\n'
```

If `1cbe626c` is listed and you did not install `qubes-repo-devel` on purpose, or `b8d0b898` is listed, you can remove them in dom0. `qvm-template` doesn't use the RPM database of dom0 for template keys.

```
sudo rpm -e gpg-pubkey-1cbe626c-6942a63f
sudo rpm -e gpg-pubkey-b8d0b898-663c8aa7
```

<!-- models: QubesOS/qubes-issues#11404 -->
## Models used for each step of QubesOS/qubes-issues#11404

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 |
| verification | Claude Opus 5.5, Gemini 4 Carbon |
| review | Claude Opus 5.5 |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits and reader test by GPT 6.3 Astra (council), restorations and answers to the cuts by Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-issues#11404 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
