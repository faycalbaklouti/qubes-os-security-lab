# R4.4 development templates have the R4.3 package repository enabled next to the development one

The Fedora and Debian templates have the R4.3 package repository enabled next to the development one, on the Qubes OS R4.4 development version. So they could take a Qubes package from R4.3, although the audit did not see either of them do so.

This is not a security issue. Both repositories are official Qubes repositories, each definition names its own key file, and no package was seen to come from the R4.3 one. The `bug:low` rating is provisional and follows the re-check, and the observation stays in this tracker as a note for testers. The R4.3 entries may be intended until R4.4 gets its own repository. The definitions on the main branch still name the R4.3 one, and on 14 December both package servers answered 404 for an `r4.4` directory.

## What was seen

| Template | Enabled Qubes repositories | Log |
|---|---|---|
| `fedora-44-xfce` | `qubes-vm-r4.3-current` and `qubes-devel-vm-current-testing` | [lines 124 to 155][live-fedora] |
| `debian-13-xfce` | `deb.qubes-os.org/r4.3/vm trixie main` and `deb.qubes-os.org/devel/vm trixie-testing` | [lines 156 to 170][live-debian] |

[live-fedora]: ../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/r44v_verify_live.log#L124-L155
[live-debian]: ../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/r44v_verify_live.log#L156-L170
[live-debian-active]: ../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/r44v_verify_live.log#L164-L170

The R4.3 entries come from the agent package itself. The Fedora package as downloaded from the development repository ships `qubes-r4.repo` with the R4.3 section enabled, and the Debian package ships the matching `qubes-r4.list` ([lines 70 to 138](../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/shipped_rpms_srpm_verify.log#L70-L138)). The audit first named only the Fedora template. The re-check added the Debian one, whose lines the update log of the audit also shows ([lines 10 to 15](../QubesOS__r4.4-devel__install-from-weekly-iso/bringup/template-update.log#L10-L15)).

Both templates had the development build of the agent installed, 4.4.2. The audit did not see a package come from the R4.3 repository. That could happen for a package that the development repository lacks or holds in an older version, and the audit did not test it.

## Why it happens

[source-checks.log](source-checks.log) shows two things.

- On the main branch of the agent repository, both repository definitions still name `r4.3`. Their last change is the switch to R4.3 in May 2024.
- On 14 December, both package servers answered 404 for an `r4.4` directory, and the RPM server answered 200 for `r4.3`.

The audit did not ask the maintainers whether the R4.3 entries are meant to stay enabled until R4.4 has its own repository.

## Am I affected?

Only if you run the development version. In a Fedora template:

```sh
dnf repolist
```

If both `qubes-vm-r4.3-current` and `qubes-devel-vm-current-testing` are listed, the template has both repositories enabled. In a Debian template, list the lines that turn a repository on:

```sh
grep -rE '^(deb |URIs:|Enabled:)' /etc/apt/sources.list.d/
```

The re-check log lists the active lines of the audited template ([lines 164 to 170][live-debian-active]). From them, this command would print two lines:

```text
/etc/apt/sources.list.d/qubes-devel.sources:URIs: https://deb.qubes-os.org/devel/vm
/etc/apt/sources.list.d/qubes-r4.list:deb [arch=amd64 signed-by=/usr/share/keyrings/qubes-archive-keyring-4.3.gpg ] https://deb.qubes-os.org/r4.3/vm trixie main
```

With these two files, both repositories are enabled when the output has both lines and no `Enabled: no` line from `qubes-devel.sources`. The audit did not run this command, and it did not test disabling either entry.

## What was not tested

- Which packages, if any, a development template would take from the R4.3 repository today.
- The Whonix templates.

## Files

- [source-checks.log](source-checks.log) and [source-checks.sh](source-checks.sh): the definitions on `main` and the HTTP status of the release directories.
- The logs linked above are in the [install record](../QubesOS__r4.4-devel__install-from-weekly-iso/README.md).

The live check ran in a KVM virtual machine. KSM was on at the outer host, so this run does not establish timing or memory figures, and none is claimed here.

Models used: testing by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.
