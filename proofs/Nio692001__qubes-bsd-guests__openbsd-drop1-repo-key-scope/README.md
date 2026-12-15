# OpenBSD template, tester drop 1: the repository file is enabled by default, and dom0 accepts its key for any template name

With one extra repository shaped like the project's, dom0 offered a dummy package as the upgrade of an installed official template and accepted its download. The client code in dom0 applies the same rule to every template name. So while the project's repository file and key are in dom0, a package signed with that key can be offered as an upgrade of any installed template. `qvm-template` treats every extra repository this way, and it has no rule such as "this repository may only provide `openbsd-8`".

Nothing suggests misuse, and this is not a flaw in the template. A tester gives this trust without being told, so it is tagged `[bug:low]` as hardening of a default.

## Setup

| | |
|---|---|
| Repository file | [The repository file](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/dom0/qubes-bsd-guests.repo) of the project, which ships with `enabled=1` and `gpgcheck=1` |
| dom0 | Qubes OS 4.3.2 in a KVM virtual machine, `qubes-core-admin-client-4.3.36` |
| Test package | A dummy package named `qubes-template-fedora-44-xfce`, version 99.0, with one text file inside, signed with a throwaway key that expires after two days |
| Installed template | `fedora-44-xfce` 4.3.0, which the test did not change |

KSM was on at the KVM host, which does not matter here because the test measures no time and no memory.

## What the code does

Read in dom0's `qvm_template.py` as installed by `qubes-core-admin-client-4.3.36`:

- It reads every `*.repo` file in `/etc/qubes/repo-templates/`.
- It asks the update qube which repositories offer a package for a template name, and keeps the highest version (`filter_version`).
- It checks the downloaded package with the key of the repository that the update qube names (`download`).
- It collects those keys from every repository section, enabled or not (`get_keys_for_repos`).

## How to reproduce

The listing and download checks of the first run, from [its script](scripts/first-run-repo-scope.sh), with the test repository already prepared. They run in `/root/audit`, which holds the throwaway repository file. The script makes the two empty directories for the download and for the key database there before it uses them. A throwaway qube `test-update` holds the repository and is the update qube for these commands only:

```sh
cd /root/audit
mkdir dl chkdb
qvm-template --updatevm test-update --repo-files /root/audit/test-thirdparty.repo list --upgrades
qvm-template --updatevm test-update --repo-files /root/audit/test-thirdparty.repo download --downloaddir /root/audit/dl fedora-44-xfce
rpmkeys --dbpath=/root/audit/chkdb --import /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-primary
rpmkeys --dbpath=/root/audit/chkdb --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig dl/qubes-template-fedora-44-xfce-0:99.0-1.rpm
```

The throwaway repository file has the shape of the project's file: one enabled section with signature checking on and its own key. Nothing is installed at any point. The dummy package and its key were built beforehand on another host with the usual RPM tools, and those commands were not kept.

## Observation

From [first-run-17-repo-scope.log](logs/first-run-17-repo-scope.log):

```text
$ qvm-template --updatevm test-update --repo-files /root/audit/test-thirdparty.repo list --upgrades
Available Upgrades
fedora-44-xfce  0:99.0-1  test-thirdparty
[rc=0]
$ qvm-template --updatevm test-update list --upgrades
Available Upgrades
whonix-gateway-18      0:4.3.0-202611100908  qubes-templates-community
whonix-workstation-18  0:4.3.0-202611111934  qubes-templates-community
[rc=0]
```

```text
$ rpmkeys --dbpath=/root/audit/chkdb --define _pkgverify_level all --define _pkgverify_flags 0x0 --checksig dl/qubes-template-fedora-44-xfce-0:99.0-1.rpm
dl/qubes-template-fedora-44-xfce-0:99.0-1.rpm: digests SIGNATURES NOT OK
[rc=1]
```

dom0 offered the dummy package as the upgrade of the installed official template, and the download ended with exit code 0. `qvm-template` verifies a download with the key of its repository before it returns, so dom0 accepted the throwaway key for that template name. The last command checks the downloaded file against the official Qubes key, and that check fails. Afterwards the installed template still had version 4.3.0 and its old release number.

The downloaded file has 2,408 bytes, and the package in the repository has 6,448. dom0 writes a download through `rpmcanon`, which rewrites the package, so the two files are not expected to be identical. That explanation comes from the code. The audit did not compare the two files.

## Limits of this test

The second listing above shows one thing the test did not cover. `--repo-files` replaces dom0's default list of repository files for that command. With the option, the stock repositories were not consulted. Without it, the listing shows their Whonix upgrades and no dummy package.

So the run shows what one enabled extra repository can offer for an official template name. It does not show an extra file sitting beside the stock file in `/etc/qubes/repo-templates/`. For that case the claim rests on the code, where the highest version wins across all repositories that the update qube reports.

The second run tried to repeat the test on bare metal and could not. Its Linux qube had no `rpmbuild`, so its build step failed, no dummy package existed, and both `qvm-template` commands failed. The upgrade itself was never run in either run.

## What would help

Ship the file with `enabled=0` and give testers the commands with the repository named:

```sh
qvm-template --enablerepo=qubes-bsd-guests install openbsd-8
qvm-template --enablerepo=qubes-bsd-guests upgrade openbsd-8
```

Then dom0 asks the repository only when the tester says so. This was not tried. It also does not take the key out of dom0's trust, because the key lookup ignores `enabled`. That part is Qubes behavior and is already recorded in [advisory 25](../../advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md).

A tester who wants the key gone between installs can remove the two files again after the install. The first run did that and went on using the installed template. One sentence in the guide would tell testers what they agree to: while these two files are in dom0, this key can sign any template. The project's [`docs/keys.md`](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/docs/keys.md) says the same key also signs its Redox releases.

## Tester drop 2

At drop 2 the repository file in the source and on the project's site still has `enabled=1` and `gpgcheck=1` ([drop 2 source check](../Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/logs/drop2-03-source-check.log)).

## Files

- [logs/first-run-17-repo-scope.log](logs/first-run-17-repo-scope.log): the listing, the download and the check against the official key.
- [scripts/first-run-repo-scope.sh](scripts/first-run-repo-scope.sh): the dom0 script behind it. It is kept as it ran on a throwaway test system. Don't run it on a system you use: it creates and removes a qube with a fixed name.
- Test 5 of `second-run-bare-metal.sh` in the [folder of checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md): the second run's attempt at the same build, which failed for lack of `rpmbuild`.
- [first-run-10-install.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-install-timeout/logs/first-run-10-install.log): the repository file as downloaded, and the key ring and package repositories of dom0 unchanged after the install.

Qube names in the log are role names. [How the logs were prepared](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md#how-the-logs-were-prepared) lists every change.

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
