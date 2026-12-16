# Facts for QubesOS/qubes-core-admin-client#546 (revision b81ae05..539765f)

Written by Claude Opus 5.5 from the final diff (final.diff), the commit messages and this lane's logs, 16 Dec 2026. Placement: V visible text, T bold "Testing and verification" fold, F plain trace fold, P proof page only, X leave out.

## The item

- PR: https://github.com/QubesOS/qubes-core-admin-client/pull/546, branch `qvm-template-regular-files`, base `main`. Kind and priority: `[sec:low]`, unchanged (a dom0 file crosses into a qube, but only through a package the user chose to install).
- Title: `qvm-template: allow only regular files and directories [sec:low]`, which is the fix commit's subject plus the tag.
- Two commits: the fix, then the test that needs it.
- No issue exists, so there is no issue line. No companion PR. Nobody asked for a change on the PR, so no reply goes with it.

## Security grounds (V, first lines, in the project's form: the attacker named by role, then what was shown)

- Attacker, named by role: a malicious template package, that is, whoever builds a template package that the user then installs with `qvm-template install`. The package must pass signature verification against an enabled template repository's key, unless the user installs a local package with `--nogpgcheck`. A compromised UpdateVM alone can't do it, because the signature is checked before extraction.
- What they control: the files in the package, including file types, symlink targets and directory modes.
- Boundary: `qvm-template` installs template packages without running their scripts, so a package shouldn't be able to read or change dom0 files. Through symlinks it can truncate a file of the dom0 user to 512 bytes, or get one copied into the root volume of the new template, where that qube can read it.
- What was shown (use the word "shown"): this was shown on Qubes OS 4.3.2. `qvm-template install --nogpgcheck`, run as the dom0 user, cut a 2048-byte file in the home directory of that user to 512 bytes. A second package created a template whose root volume began with a 1 MiB file from the same home directory. Both files were scratch files.

## Cause (V)

- `extract_rpm()` unpacks the package with `tar`, which recreates symlinks from the payload. The `truncate` step and `qvm-template-postprocess` then follow them.

## The change (V)

- After extraction, refuse the package unless every entry is a regular file or a directory.
- Also refuse it when a directory can't be listed. `tar` sets directory modes from the package, and a directory the dom0 user can't list (mode 0300) would hide a symlink from the check while `truncate` still reaches it by its path.
- Real templates are unaffected: the newest package of each of the 18 templates in the R4.3 `templates-itl` and `templates-community` repositories contains only regular files and directories, and every directory has mode `drwxrws---` or `drwxrwxr-x`, which its owner can list (P: real-templates.log).

## Verification (T: three to five sentences; F: decisive lines)

- Where: Qubes OS 4.3.2 (python3-qubesadmin 4.3.36, rpm 4.20.1, tar 1.35, Xen 4.19.6). `qvm-template install --nogpgcheck` ran as the dom0 user, with test packages whose links point at scratch files in the user's home.
- Arms: stock 4.3.36; `main` e0746d6 (without the fix) and this branch from source trees on `PYTHONPATH`; 4.3.36 RPMs built from `release4.3` with the fix commit cherry-picked (it applies cleanly); stock reinstalled at the end (`rpm -V` clean).

| test package | 4.3.36 and main | with the fix (source tree and 4.3.36 RPM) |
|---|---|---|
| `root.img.part.00` links to a 2048-byte file | file cut to 512 bytes | refused, file unchanged |
| `root.img` links to a 1 MiB file | template created, its root volume starts with the file | refused, no template created |
| the first link, inside a template directory with mode 0300 | file cut to 512 bytes | refused, file unchanged |

- Normal use: two normal template packages (a split and an unsplit `root.img`) installed on stock and with the fix, and each new template's root volume matched the checksum of the built image.
- Unit: the new test fails on `main`, fails with the fix reverted, and fails if regular files are refused. It passes on the branch, as the CI user (`gitlab-runner`) and as root, in the CI image (`qubesos-ci` with the jobs' packages, Python 3.15.2). CI's two jobs ran on `main` and on each commit. pylint passed everywhere (10.00/10, no messages). The full test job had the same 2 errors on `main` and on each commit, both from `test_300_r4_no_space`, which needs `sudo mount` of a tmpfs that the container can't do; so the change adds no failure.
- Not tested: Debian and Arch builds of the client.
- Proof page with the full run log, the test package build script, the template header check, the unit arms and the CI logs: PROOF_URL

## Decisive lines (F)

Excerpts from logs/run.log on the proof page. Before, with the stock 4.3.36 packages:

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

## Leave out (X)

- The PR's history. The check posted earlier missed the 0300 directory, and its code ran in the live run as its own arm (P only).
- How the gap was found, lab qube names, lane names, host names and boot IDs.
- The legacy path where dom0's `rpm` installs a template package directly, which runs the package's scripts as root by design.
