# The same key import on an R4.4 development install: dom0 trusts the R4.3 keys (14 December 2026)

On a Qubes OS R4.4 development install, a compromised UpdateVM can hand dom0 a package signed with the R4.3 release key or the R4.3 unstable key, and a download-only update in dom0 accepts it. The attacker controls which signed package is sent, and cannot sign one. In the run, a stand-in UpdateVM sent one package of each kind in two download-only updates. Each update kept its package in dom0's update directory, and nothing was installed. The precondition is the development version, which has no security support.

This is the reverse of the [parent record](../README.md). There, a 4.3 install trusts the development key. Here, a development install trusts the R4.3 keys. It is a known finding seen again, and nothing new went upstream: the open issue and its three pull requests cover both directions. It carries their tag, `sec:mid`.

## What was shown

| Check | Result | Log |
|---|---|---|
| Keys in dom0's RPM database | Six keys: the devel host key, the R4.3 release key, the R4.3 unstable key, both community-templates keys and the Fedora 41 key. | [lines 37 to 42][keys-in-dom0] |
| Keys the enabled repository names | The one enabled Qubes repository names a single key, the primary key of its own release. | [lines 52 to 68][repo-keys] |
| What dom0 accepts | A stand-in UpdateVM sent an R4.3-signed package, then an R4.3-unstable-signed one. The download-only update exited 0 both times and kept the package. | [254/run.log][run-254] |

[keys-in-dom0]: ../../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/r44v_verify_live.log#L37-L42
[repo-keys]: ../../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/r44v_verify_live.log#L52-L68
[run-254]: ../../QubesOS__r4.4-devel__open-pr-regression-set/254/run.log

## How the keys get in

1. The installer imports every key file that the release package ships. One line of its kickstart does that, as the parent record shows: `rpm --import /etc/pki/rpm-gpg/*`. The release package of the development version still ships the three R4.3 key files ([lines 36 to 49](../../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/shipped_rpms_srpm_verify.log#L36-L49)).
2. Each update of the release package schedules an import of the R4.3 release and unstable keys, five minutes later ([lines 69 to 88](../../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/r44v_verify_live.log#L69-L88)).

## Fix state

Nothing was sent for this record. The open items are:

- [qubes-issues#11404](https://github.com/QubesOS/qubes-issues/issues/11404), the report for 4.3.
- [qubes-anaconda#42](https://github.com/QubesOS/qubes-anaconda/pull/42), which makes the installer import only the keys of its own release.
- [qubes-qubes-release#38](https://github.com/QubesOS/qubes-qubes-release/pull/38), which makes the release package ship and import only the keys of its own release.
- [qubes-core-admin-linux#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254), which makes dom0 verify an update against the keys of the enabled repositories only.

All four were still open on 15 December at 13:08 UTC. The release package and the update check were tested with their changes on a running Qubes OS 4.3.2 system ([parent record](../README.md), [record of #254](../../QubesOS__qubes-core-admin-linux__254-keyring/README.md)). The installer test, in the parent record, ran only the `%post` part of the kickstart in a Fedora container, without a full install. None of these changes was run on a development install.

## Am I affected?

Only if you run the development version. In dom0:

```sh
rpm -qa gpg-pubkey --qf '%{VERSION}  %{SUMMARY}\n'
```

If the list has `7f3fada4` or `9baef944`, dom0 trusts the R4.3 keys. There is no lasting workaround yet: each update of the release package schedules the import of the two keys again.

## What was not tested

- Installing the accepted packages. The run stops after the download.
- The three fixes on a development install.

## Setup

Qubes release 4.4.1 (Rdevel) with `qubes-release-4.4-0.1.9`, as the [install record](../../QubesOS__r4.4-devel__install-from-weekly-iso/README.md) describes. The system ran in a KVM virtual machine. KSM was on at the outer host, so this run does not establish timing or memory figures, and none is claimed here. This folder holds no log of its own. The links above point into the install record and the [regression record](../../QubesOS__r4.4-devel__open-pr-regression-set/README.md).

Models used: testing by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.
