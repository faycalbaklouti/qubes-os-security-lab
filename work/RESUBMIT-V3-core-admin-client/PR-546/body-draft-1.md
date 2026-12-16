Whoever builds a template package that the user installs with `qvm-template install` controls the files in it, including symlink targets and directory modes. `qvm-template` installs the package without running its scripts, so it shouldn't be able to read or change dom0 files, but through symlinks it can. On Qubes OS 4.3.2, installing such a package as the dom0 user cut a 2048-byte file in the user's home to 512 bytes, and created a template whose root volume began with a 1 MiB file from the user's home. The package has to pass signature verification against an enabled template repository's key, unless the user installs a local package with `--nogpgcheck`.

`extract_rpm()` unpacks the package with `tar`, which recreates symlinks from the payload. The `truncate` step and `qvm-template-postprocess` then follow them.

Template packages built by qubes-builder contain only regular files and directories. Refuse anything else after extraction, and also a directory that can't be listed. `tar` sets directory modes from the package, and a directory the dom0 user can't list (mode 0300) would hide a symlink from the check while `truncate` still reaches it by its path. I checked the newest package of each of the 18 templates in the R4.3 `templates-itl` and `templates-community` repositories: they contain only regular files and directories, and every directory can be listed by its owner.

<details><summary><strong>Testing and verification</strong></summary>

I ran `qvm-template install --nogpgcheck` as the dom0 user on Qubes OS 4.3.2 (python3-qubesadmin 4.3.36), with test packages whose links point at scratch files in the user's home. With stock 4.3.36 and `main`, a link in place of `root.img.part.00` cut its target to 512 bytes, a link in place of `root.img` created a template whose root volume starts with the target, and the first link inside a template directory with mode 0300 cut its target as well. With the fix, from a source tree and from 4.3.36 RPMs with the fix commit cherry-picked, all three packages are refused, the files are unchanged and no template is created, while two normal packages (a split and an unsplit `root.img`) install and each new template's root volume matches the checksum of the built image. The new unit test fails on `main` and passes on the branch, and CI's pylint and test job show the same 2 errors on `main` and on each commit, from `test_300_r4_no_space` needing `sudo mount` in the container. I didn't test the Debian and Arch builds of the client; the full run log, the test package build script, the template check and the CI logs are at PROOF_URL.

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

A normal package with the fix:

```
=== [installed 4.3.36-1.t546] normal-split
qube t546-normal-split: EXISTS (TemplateVM)
  root volume sha256 (16 MiB) c86df7c8f2321d6594a89789fc0f75c5ee24e8f893938f73284fb62f78b24bd0
  built root.img sha256       c86df7c8f2321d6594a89789fc0f75c5ee24e8f893938f73284fb62f78b24bd0
```

</details>
