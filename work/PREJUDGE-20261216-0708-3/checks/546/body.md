A malicious template package installed with `qvm-template install` controls its file types, symlink targets and directory modes. `qvm-template` installs it without running its scripts, so the package shouldn't be able to read or change dom0 files. On Qubes OS 4.3.2, I showed that symlinks let one package truncate a 2048-byte file in the dom0 user's home to 512 bytes and another copy a 1 MiB file from there to the start of the new template's root volume. The signature must verify against an enabled repository's key unless the user installs a local package with `--nogpgcheck`, hence `[sec:low]`.

In `extract_rpm()`, `tar` recreates the package's symlinks. `truncate` and `qvm-template-postprocess` then follow them.

After extraction, reject packages containing anything other than regular files and directories, or any directory that can't be listed: `tar` restores directory modes from the package. Mode 0300 hides a symlink from the dom0 user's directory listing but still lets `truncate` reach it by path.  The latest packages for all 18 R4.3 templates in `templates-itl` and `templates-community` contain only regular files and directories their owners can list.

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2, I ran `qvm-template install --nogpgcheck` as the dom0 user with packages linking to scratch files in that user's home. On stock 4.3.36 and `main`, a `root.img.part.00` symlink cut a 2048-byte file to 512 bytes, even inside a mode 0300 template directory. A `root.img` symlink copied a 1 MiB file to the start of the template's root volume. Both the patched source tree and 4.3.36 RPMs with the fix cherry-picked rejected all three packages without changing the files or creating a template. Normal packages with split and unsplit `root.img` installed on stock and with the fix. Each root volume's checksum matched the built image's. The new test fails on `main` and passes on the branch. Across both CI jobs, `main` and each commit show the same two errors from `test_300_r4_no_space`: the container can't run the required `sudo mount`. I didn't test the Debian and Arch builds of the client; full logs, the test package build script and the template check are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin-client__546-r3/README.md.

</details>

<details><summary>Decisive lines</summary>

Before, with the stock 4.3.36 packages:

```
=== [installed 4.3.36] link-part00
before canary-a: 2048 bytes, sha256 b070b0d8e659899a
$ runuser -u user -- env T546_INSTALLED=1 qvm-template install --nogpgcheck --skip-start /home/user/t546/rpms/qubes-template-t546-link-part00-1.0-1.noarch.rpm
after canary-a: 512 bytes, sha256 5c7e5ea23ab7f4c1
=== [installed 4.3.36] link-rootimg
qube t546-link-rootimg: EXISTS (TemplateVM)
  root volume first 1 MiB == dom0 file canary-b: YES
```

After, with the 4.3.36 RPMs built with the fix:

```
=== [installed 4.3.36-1.t546] hidden-dir
before canary-c: 2048 bytes, sha256 5eb6c71d4d8b2447
Failed to check the files of package '/home/user/t546/rpms/qubes-template-t546-hidden-dir-1.0-1.noarch.rpm': [Errno 13] Permission denied: '/var/tmp/tmph736_93c/var/lib/qubes/vm-templates/t546-hidden-dir'
ERROR: Failed to extract t546-hidden-dir template
after canary-c: 2048 bytes, sha256 5eb6c71d4d8b2447
```

Normal package with the fix:

```
=== [installed 4.3.36-1.t546] normal-split
qube t546-normal-split: EXISTS (TemplateVM)
  root volume sha256 (16 MiB) c86df7c8f2321d6594a89789fc0f75c5ee24e8f893938f73284fb62f78b24bd0
  built root.img sha256       c86df7c8f2321d6594a89789fc0f75c5ee24e8f893938f73284fb62f78b24bd0
```

</details>

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand.
