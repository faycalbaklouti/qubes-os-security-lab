# qvm-template follows symlinks from template packages (QubesOS/qubes-core-admin-client#546, first version)

A template package can cut a file of the dom0 user to 512 bytes, or have one copied into the root volume of the new template, when the user installs it. The attacker produces a template package that the user installs with `qvm-template`, and controls only its content. The effect lands in dom0, outside the template that the package is meant to deliver, and acts as the dom0 user who runs `qvm-template`. The precondition is the install: a package signed by an enabled template repository key, or a local RPM installed with `--nogpgcheck`. Both effects were shown on Qubes OS 4.3.2 on 12 December 2026, with test packages whose links point at scratch files. They were installed as local RPMs with `--nogpgcheck`, so no signed malicious package was tested.

The pull request is [QubesOS/qubes-core-admin-client#546](https://github.com/QubesOS/qubes-core-admin-client/pull/546), opened on 12 December 2026. This record tested commit `2d45db8`, the [attached patch](0001-qvm-template-accept-only-regular-files-from-template.patch), on upstream `main` at `9bd168a`. The first commit of the pull request, `1657a8a4`, has the same tree, `39ab247f98295af088c79b27359d6f737234e2d9`. On 16 December 2026 the pull request was rebuilt as a fix commit and a test commit. The new fix also refuses a package when a directory in it can't be listed. A later test found that the version tested here still follows a link inside a template directory with mode 0300. The [record of the current version](../QubesOS__qubes-core-admin-client__546-r3/README.md) tests both cases.

Raw logs: [the runs with 4.3.36 and with `main`](logs/f01-before.log), [the run with the fix](logs/f01-after.log) and [the normal package](logs/f01-regression.log).

## Why it happens

`qvm-template install` unpacks the template package with `tar`, which recreates symlinks from the payload. `truncate` on `root.img.part.00` and the reads in `qvm-template-postprocess` then follow them. A package with `root.img.part.00` linked to a dom0 file cuts that file to 512 bytes. A package with `root.img` linked to a dom0 file copies the file into the root volume of the new template.

## Who can do this

Whoever produces a template package that the user installs. That is a package signed by an enabled template repository key, `qubes-templates-itl`, or `qubes-templates-community` when the user enabled it, as the Whonix and Kicksecure templates require. It can also be a local RPM installed with `--nogpgcheck`. A compromised UpdateVM alone cannot do this, because the package signature is checked before extraction.

The template manager design avoids running package code in dom0: "installing a template results in arbitrary code execution, which is not ideal" (qubes-doc `developer/system/template-manager.rst`). For the same reason, template keys are kept out of the dom0 RPM keyring, because they "may be less trusted".

## Result

Two test packages carry a symlink in place of an image file. In package A, `root.img.part.00` points at a scratch file of 1984 bytes. In package B, `root.img` points at a scratch file of 1 MiB. The normal package contains a 17-part `root.img` tar, `template.conf` and app menu lists.

| Package | 4.3.36 and `main` | With the fix |
|---|---|---|
| A | exit 1, the file is cut to 512 bytes | exit 1, refused, the file is unchanged |
| B | exit 0, template created | exit 1, no qube created |
| normal | exit 0 | the same |

With package B, the first 1 MiB of the new template's root volume equals the scratch file. The fix refuses A and B with the message "not a regular file or directory". The normal package gives a root volume with the sha256 `c6156fde...` that it was built with, before and after ([`logs/f01-regression.log`](logs/f01-regression.log)).

After a lab prefix, the package, qube and scratch file names end in `-a` for A and `-b` for B.

<details><summary>4.3.36: package A cuts the scratch file to 512 bytes, and package B creates a template that holds the scratch file</summary>

From [`logs/f01-before.log`](logs/f01-before.log), lines 12 to 38. The run on `main`, lines 40 to 66, gives the same results. `[...]` marks lines left out.

```text
=== [installed 4.3.36, case A] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-a-1.0-1.noarch.rpm
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
[...]
exit status: 1
canary-a: 512 bytes, sha256 47589e5cae393d91
qube u1bver-a: not created
[...]
=== [installed 4.3.36, case B] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-b-1.0-1.noarch.rpm
[...]
exit status: 0
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
qube u1bver-b: EXISTS (TemplateVM)
  root volume: 4194304 bytes, first line: U1BVER-CANARY-B dom0 user file, must not leave dom0
  root volume first 1 MiB == dom0 file canary-b: YES
```

</details>

<details><summary>With the fix: both packages are refused as "not a regular file or directory", and the scratch file keeps its 1984 bytes</summary>

From [`logs/f01-after.log`](logs/f01-after.log), lines 12 to 30. `[...]` marks lines left out.

```text
=== [main 9bd168a + fix, case A] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-a-1.0-1.noarch.rpm
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
[...]
Installing template 'u1bver-a'...
Package '/home/user/u1bver/qubes-template-u1bver-a-1.0-1.noarch.rpm' contains 'var/lib/qubes/vm-templates/u1bver-a/root.img.part.00', which is not a regular file or directory.
ERROR: Failed to extract u1bver-a template
exit status: 1
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
qube u1bver-a: not created
[...]
=== [main 9bd168a + fix, case B] qvm-template install --nogpgcheck --skip-start qubes-template-u1bver-b-1.0-1.noarch.rpm
[...]
Installing template 'u1bver-b'...
Package '/home/user/u1bver/qubes-template-u1bver-b-1.0-1.noarch.rpm' contains 'var/lib/qubes/vm-templates/u1bver-b/root.img', which is not a regular file or directory.
ERROR: Failed to extract u1bver-b template
exit status: 1
canary-a: 1984 bytes, sha256 0515b64e3f2162fd
qube u1bver-b: not created
```

</details>

## Real template packages

The file lists of five current template packages contain only regular files and directories, so the check doesn't refuse real templates. They were checked with `rpm -qlvp` on the package headers of `debian-13-xfce`, `debian-13-minimal` and `fedora-44-xfce` from templates-itl, and of `whonix-gateway-18` and `kicksecure-18` from templates-community. That check has no log in this folder. The record of the current version publishes the same check for all 18 templates of the two repositories.

## Unit tests

In a Fedora 41 container, the new `test_012_extract_rpm_symlink` fails on `main` with `AssertionError: True != False` and passes with the fix. The `qvm_template` and `qvm_template_postprocess` suites give 144 tests with one failure and 2 skipped. `test_010_import_appmenus` also fails the same way on `main` (143 tests) in this container. pylint 4.0.4 rates the touched files 10.00/10 ([`logs/f01-unit.log`](logs/f01-unit.log)).

## How it was tested

A live Qubes OS 4.3.2 dom0 with Xen 4.19.6 and the stock client packages, `rpm -V` clean before and after. The installed `qvm_template.py` has the sha256 of git tag `v4.3.36`.

"main" is upstream `9bd168a`, and "fixed" is that commit plus the attached one. Both ran from a copy of the `qubesadmin` package through `PYTHONPATH`, so the installed package was not modified. The `qvm-template-postprocess` that `qvm-template` starts uses the same `PYTHONPATH`.

The test packages were built with `rpmbuild` ([`logs/build_rpms.sh`](logs/build_rpms.sh), [`logs/build_legit.sh`](logs/build_legit.sh)). Their symlinks point at scratch files in `/home/user/u1bver/`, so no real dom0 file was touched. Each log ends with `leftover: 0 /var/tmp/tmp* dirs, qubes: 0`, and the test files were removed afterwards.

<details><summary>Versions and the hash of the installed qvm_template.py, from the header of the first run</summary>

```text
### host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a date 2026-12-12T16:29:30Z
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
rpm-4.20.1-1.fc41.x86_64
tar-1.35-4.fc41.x86_64
86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb  /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
(v4.3.36 qvm_template.py sha256: 86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb)
xen_major              : 4
xen_minor              : 19
xen_extra              : .6
```

</details>

## Not covered

- `qvm-template-postprocess` called directly on a directory is unchanged. That is the legacy RPM `%post` path, where dom0 RPM already runs package scripts as root.
- Not tested on bare metal.

## Files

| File | What it holds |
|---|---|
| [0001-qvm-template-accept-only-regular-files-from-template.patch](0001-qvm-template-accept-only-regular-files-from-template.patch) | the tested commit, `2d45db8` |
| [logs/](logs/) | raw logs and the scripts that built the test packages and ran the test |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | the full traces as folds, and the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
