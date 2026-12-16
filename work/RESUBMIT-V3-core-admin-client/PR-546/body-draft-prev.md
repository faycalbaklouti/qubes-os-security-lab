A malicious template package, installed with `qvm-template install`, can truncate a file of the dom0 user to 512 bytes, or get it copied into the root volume of the new template, where that qube can read it. `qvm-template` installs template packages without running their scripts, so a package shouldn't be able to read or change dom0 files. This was shown on Qubes OS 4.3.2: a package installed with `--nogpgcheck` as the dom0 user cut a 2048-byte file in that user's home directory to 512 bytes, and a second package created a template whose root volume began with a 1 MiB file from the same directory.

`extract_rpm()` unpacks the package with `tar`, which recreates symlinks from the payload. The `truncate` step and `qvm-template-postprocess` then follow them.

After extraction, this change refuses the package unless every entry is a regular file or a directory. It also refuses the package when a directory can't be listed. `tar` sets directory modes from the package, and a directory with mode 0300 would hide a symlink from the check while `truncate` still reaches it by its path. Real templates are unaffected: the newest package of each of the 18 templates in the R4.3 `templates-itl` and `templates-community` repositories contains only regular files and directories, and every directory can be listed by its owner.

The package has to pass signature verification against an enabled repository's key, unless the user installs a local package with `--nogpgcheck`, so I kept it at `[sec:low]`.

<details><summary><strong>Testing and verification</strong></summary>

I ran three test packages on Qubes OS 4.3.2 as the dom0 user: `root.img.part.00` linked to a 2048-byte file, `root.img` linked to a 1 MiB file, and the first link inside a template directory with mode 0300. On stock 4.3.36 and on `main`, the first and third cut the dom0 file to 512 bytes and the second created a template whose root volume starts with the dom0 file; with the fix, from the source tree and from 4.3.36 RPMs with the commit cherry-picked, all three are refused and the files are unchanged. Two normal template packages, a split and an unsplit `root.img`, installed on stock and with the fix, and each new template's root volume matched the checksum of the built image. The new unit test fails on `main` and with the fix reverted, and passes on the branch in the CI image; pylint and the full test job give the same 2 errors on `main` and on each commit, because `test_300_r4_no_space` needs `sudo mount` in the container. I didn't test the Debian and Arch builds of the client; the full run log, the test package build script, the template check and the CI logs are at PROOF_URL.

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
