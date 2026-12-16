A malicious template package, one that the user installs with `qvm-template install`, controls the file types, symlink targets and directory modes of the files it carries. `qvm-template` installs it without running its scripts, so the package shouldn't be able to read or change dom0 files. I showed on Qubes OS 4.3.2 that through symlinks it can: `qvm-template install --nogpgcheck`, run as the dom0 user, cut a 2048-byte file in that user's home directory to 512 bytes, and a second package created a template whose root volume began with a 1 MiB file from the same home directory. The package must pass signature verification against an enabled repository's key unless the user installs a local package with `--nogpgcheck`, hence `[sec:low]`.

`extract_rpm()` unpacks the package with `tar`, which recreates symlinks from the payload. The `truncate` step and `qvm-template-postprocess` then follow them.

After extraction, the package is now refused unless every entry is a regular file or a directory. It is also refused when a directory can't be listed: `tar` sets directory modes from the package, and a directory the dom0 user can't list (mode 0300) would hide a symlink from the check while `truncate` still reaches it by its path. Real templates are unaffected. The newest package of each of the 18 templates in the R4.3 `templates-itl` and `templates-community` repositories contains only regular files and directories, and every directory can be listed by its owner.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 as the dom0 user, with `qvm-template install --nogpgcheck` and test packages whose links point at scratch files in that user's home. On stock 4.3.36 and on `main`, a `root.img.part.00` linked to a 2048-byte file cut it to 512 bytes, a `root.img` linked to a 1 MiB file created a template whose root volume starts with that file, and the first link inside a template directory with mode 0300 cut the file too; with the fix, from the source tree and from 4.3.36 RPMs with the commit cherry-picked, all three packages were refused, the files unchanged and no template created. Two normal template packages, a split and an unsplit `root.img`, installed on stock and with the fix, and each new template's root volume matched the checksum of the built image. The new test fails on `main` and passes on the branch, and CI's two jobs show the same two errors on `main` and on each commit, both from `test_300_r4_no_space`, which needs a `sudo mount` the container can't do. I didn't test the Debian and Arch builds of the client; full logs, the test package build script and the template check are at PROOF_URL.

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
