# qvm-template follows symlinks from template packages

Status: confirmed end to end on Qubes OS 4.3.2, fix ready (planned PR on QubesOS/qubes-core-admin-client, not posted yet).

`qvm-template install` unpacks the template package with `tar`, which recreates symlinks from the
payload. `truncate` on `root.img.part.00` and the reads in `qvm-template-postprocess` then follow
them. A package with `root.img.part.00 -> <dom0 file>` cuts that file to 512 bytes; a package with
`root.img -> <dom0 file>` copies the file into the new template's root volume. Both act as the
dom0 user who runs `qvm-template`.

Who can do this: whoever produces a template package the user installs, i.e. a package signed by an
enabled template repository key (`qubes-templates-itl`, or `qubes-templates-community` when the user
enabled it, as the Whonix and Kicksecure templates require) or a local RPM installed with
`--nogpgcheck`. A compromised UpdateVM alone cannot, because the package signature is checked
before extraction. The template manager design avoids running package code in dom0
("installing a template results in arbitrary code execution, which is not ideal",
qubes-doc `developer/system/template-manager.rst`), and template keys are kept out of the dom0
RPM keyring because they "may be less trusted".

## Environment

- Live Qubes OS 4.3.2 dom0, boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, Xen 4.19.6,
  `qubes-core-admin-client`/`python3-qubesadmin` 4.3.36-1.fc41 (stock, `rpm -V` clean before and after;
  installed `qvm_template.py` sha256 equals git tag v4.3.36), `rpm-4.20.1-1.fc41`, `tar-1.35-4.fc41`.
- "main" is upstream `9bd168a`; "fixed" is `9bd168a` + the attached commit. Both were run from a
  copy of the `qubesadmin` package with `PYTHONPATH` (the installed package was not modified);
  `qvm-template-postprocess` started by `qvm-template` uses the same `PYTHONPATH`.
- Test packages were built with `rpmbuild` (`logs/build_rpms.sh`, `logs/build_legit.sh`). The
  symlinks point at scratch files in `/home/user/u1bver/`; no real dom0 file was touched.
  Test qubes, files and logs were removed afterwards.

## Result

| Package | 4.3.36 and main | With the fix |
|---|---|---|
| `root.img.part.00 -> ~/u1bver/canary-a` (1984 bytes) | exit 1, canary cut to 512 bytes | exit 1, "not a regular file or directory", canary unchanged |
| `root.img -> ~/u1bver/canary-b` (1 MiB) | exit 0, TemplateVM created, first 1 MiB of its root volume equals the canary | exit 1, no qube created |
| normal package (split `root.img` tar in 17 parts, `template.conf`, app menu lists) | exit 0, root volume sha256 `c6156fde...` as built | same |

Compatibility: the file lists of the current `debian-13-xfce`, `debian-13-minimal`,
`fedora-44-xfce` (templates-itl) and `whonix-gateway-18`, `kicksecure-18` (templates-community)
packages contain only regular files and directories (`rpm -qlvp` on their headers), so the check
does not affect real templates.

Unit tests (Fedora 41 container): the new `test_012_extract_rpm_symlink` fails on main
(`AssertionError: True != False`) and passes with the fix; the `qvm_template` and
`qvm_template_postprocess` suites give 144 tests with one failure, `test_010_import_appmenus`,
which fails the same way on main (143 tests) in this container. pylint 4.0.4: 10.00/10.

Not covered: `qvm-template-postprocess` called directly on a directory (the legacy RPM `%post`
path, where dom0 RPM already runs package scripts as root) is unchanged. Not tested on bare metal.

## Files

- `0001-qvm-template-accept-only-regular-files-from-template.patch`
- `traces.md` (full traces), `logs/` (raw logs and scripts)
