# EXP-U1b-01: `qvm-template` and `qvm-template-postprocess` follow symlinks inside extracted template packages and omit `VM_NAME_RE` validation on `RPMTAG_NAME`

`qvm-template` extracts template RPM archives in `dom0` without rejecting symlinks or special files, and then passes those paths directly to `truncate` and `qvm-template-postprocess`. A crafted template package can truncate writable `dom0` files to 512 bytes or import `dom0`-readable files into the new TemplateVM's `root` disk volume.

## Threat Model & Scope

- Component: `qubes-core-admin-client` `4.3.36-1.fc41` (`qubesadmin/tools/qvm_template.py`, `qubesadmin/tools/qvm_template_postprocess.py`)
- Boundary: Template RPM archive -> `dom0` extraction and volume import
- Attacker & configuration:
  - A compromised template repository signing key (for example `RPM-GPG-KEY-qubes-4.3-templates-community` when Community Templates are enabled, or on default installs when combined with `H08-01` where `qvm-template` trusts disabled template repositories' GPG keys on disk), or an untrusted third-party template RPM installed locally with `--nogpgcheck`.
  - Not exploitable by a compromised UpdateVM alone without a valid signature from a trusted template key.
- Severity: Medium (defense-in-depth isolation between template packages and `dom0`). Qubes OS moved template installation out of `dom0` `rpm`/`dnf` into `qvm-template` specifically so template packages cannot modify or read arbitrary `dom0` files.

## Root Cause

1. `extract_rpm()` (`qvm_template.py:840-862`) extracts `./var/lib/qubes/vm-templates/<name>/` via `rpm2archive - | tar xz -C target ...`, which preserves symbolic links (`S_IFLNK`), hard links, and special files from the RPM's CPIO archive. Immediately after `tar` exits, lines 854-860 run:
   ```python
   part_00_path = f'{target}/{PATH_PREFIX}/{name}/root.img.part.00'
   if os.path.exists(part_00_path):
       with subprocess.Popen([
           'truncate', f'--size={TAR_HEADER_BYTES}', part_00_path
       ]) as truncate:
           pass
   ```
   `os.path.exists()` and `truncate` both follow symlinks. Even when `qvm-template` runs as the non-root `dom0` desktop user (for example via `qvm-template-gui`), that user is in group `qubes`, which has write permission on `/var/lib/qubes/qubes.xml` (`0660 root:qubes`) and `/etc/qubes/policy.d/90-default.policy` (`0664 root:qubes`); under `sudo qvm-template`, `truncate` runs as `root` in `dom0`.

2. `qvm-template-postprocess` (`qvm_template_postprocess.py:73-86, 133-154, 185-207, 223-227, 328-331`) checks `os.path.exists()` and calls `open()` on `root.img`, `root.img.tar`, `root.img.part.00`, `*-whitelisted-appmenus.list`, and `template.conf` without rejecting symlinks or non-regular files. If `root.img` is a symlink to a regular file in `dom0`, `import_root_img()` reads its size and streams the `dom0` file directly into `vm.volumes['root']` (`/dev/xvda` inside the new TemplateVM).

3. `install()` (`qvm_template.py:1103-1109`) extracts `name = package_name[len('qubes-template-'):]` from `RPMTAG_NAME` without validating `name` against `VM_NAME_RE` (`check_target_name()` only validates `--name`), and `qrexec_repoquery()`'s `name_re` (`626`) accepts leading dots such as `..`. In addition, `validate_ip()` (`qvm_template_postprocess.py:274-279`) uses `ip.split('.', 3)`, accepting single-integer strings such as `'1'`.

## Verification (Before vs After)

Tested in a Fedora 41 container with the shipped `qubes-core-admin-client` `4.3.36` code, `rpmbuild`/`rpm2archive` `4.20.1`, GNU `tar` `1.35`, and `truncate` (`finding-01/poc/verify_finding_01.py`), using isolated temporary canary files inside `tempfile.TemporaryDirectory()`.

Before patch (`finding-01/poc/before.log`):
```text
=== EXP-U1b-01 defensive regression check (PRE-FIX) ===
[check 1] extract_rpm(symlink root.img.part.00): returned=True, canary_size=512 (initial=2048)
[check 2] import_root_img(symlink root.img): ALLOWED, imported=b'CANARY_TEMP_FILE_CONTENT'
[check 3] qrexec_repoquery('qubes-template-..'): ALLOWED (['..'])
[check 4] validate_ip('1')=True, validate_ip('10.137.0.2')=True
DEFENSIVE_INVARIANT_HELD=False
```

After patch (`finding-01/poc/after.log`):
```text
=== EXP-U1b-01 defensive regression check (POST-FIX) ===
[check 1] extract_rpm(symlink root.img.part.00): returned=False, canary_size=2048 (initial=2048)
[check 2] import_root_img(symlink root.img): REJECTED (Refusing non-regular file in template directory: /tmp/tmpa_jz18tr/tpldir/root.img)
[check 3] qrexec_repoquery('qubes-template-..'): REJECTED (qrexec call 'qubes.TemplateSearch' failed: unexpected data format.)
[check 4] validate_ip('1')=False, validate_ip('10.137.0.2')=True
DEFENSIVE_INVARIANT_HELD=True
```

Upstream regression suite (`work/pytest-admin-client-post.log`): `134 passed` across `qubesadmin/tests/tools/qvm_template.py` and `qubesadmin/tests/tools/qvm_template_postprocess.py`. Not tested end-to-end on a live Qubes host.

## Patch

`finding-01/patch/0001-qvm-template-reject-symlinks-special-files-and-valid.patch` validates extracted trees with `os.lstat` (rejecting symlinks, hardlinks, and non-regular files), rejects symlinks and non-regular files in `qvm_template_postprocess.py`, enforces `is_valid_template_name()` (`VM_NAME_RE`, length, reserved names, `-dm` suffix) on `RPMTAG_NAME` and `qrexec_repoquery()`, and uses `ipaddress.IPv4Address` in `validate_ip()`.
