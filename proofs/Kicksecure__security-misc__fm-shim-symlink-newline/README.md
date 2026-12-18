# security-misc fm-shim: a symlink gets a newline past the path filter (kept in this tracker, not sent upstream)

fm-shim asks before it opens a folder on behalf of another program. It refuses paths that contain a newline, so that one path cannot look like two in its dialog. That check runs on the path as given, before symlinks are resolved. A plainly named symlink to a directory with a newline in its path passes, so the dialog would show one directory on two lines. With the fix the resolved path is checked too.

The impact is low. The caller is a program that already runs as the same user in the same qube, and the folder that would open is the real one. By the code, the dialog also shows its red warning for any path that has a character outside printable ASCII, which includes a newline. No user has reported this, so it is recorded here with a patch and was not sent to the maintainers.

The test called the function from the installed package in a Whonix 18 qube on Qubes OS 4.3.2, before and after the fix. The output is in [`logs/04-before.log`](logs/04-before.log) and [`logs/04-after.log`](logs/04-after.log).

## Result

`get_path_list_from_uris()` from the installed package security-misc-shared 3:54.2-1 (stable), called as `user` in a Whonix 18 qube, without and with the fix:

| Input | 3:54.2-1 | with the fix |
|---|---|---|
| URI with `%0A` in the path | rejected | rejected |
| symlink `link` into a directory with a newline, `--show-folders` | returned, and the dialog would list it as 2 lines | rejected |
| a file below that symlink, `--show-items` | returned | rejected |
| ordinary directory, ordinary symlink | returned | returned |

The newline is part of the directory name `innocent\n`, so the resolved path ends in `innocent\n/home/user/Documents`.

Before, from [`logs/04-before.log`](logs/04-before.log):

```text
direct URI with %0A (--show-folders)           -> []
symlink to that directory (--show-folders)     -> ['/tmp/user/1000/u15-fm-m9v4_h65/innocent\n/home/user/Documents']
file below the symlink (--show-items)          -> ['/tmp/user/1000/u15-fm-m9v4_h65/innocent\n/home/user/Documents']
ordinary directory                             -> ['/tmp/user/1000/u15-fm-m9v4_h65/normal']
ordinary symlink                               -> ['/tmp/user/1000/u15-fm-m9v4_h65/normal']
what the dialog lists for that one path:
    /tmp/user/1000/u15-fm-m9v4_h65/innocent
    /home/user/Documents
RESULT: newline path returned (invariant broken)
```

After, from [`logs/04-after.log`](logs/04-after.log):

```text
direct URI with %0A (--show-folders)           -> []
symlink to that directory (--show-folders)     -> []
file below the symlink (--show-items)          -> []
ordinary directory                             -> ['/tmp/user/1000/u15-fm-cx19x07j/normal']
ordinary symlink                               -> ['/tmp/user/1000/u15-fm-cx19x07j/normal']
RESULT: newline path rejected
```

## Environment

Evidence tier: a function-level test on a real Whonix 18 qube. The code under test is the module that the real package installs, `/usr/lib/python3/dist-packages/fm_shim_frontend/fm_shim_frontend.py`. The dialog itself was not opened.

- Qube: a StandaloneVM cloned from the `whonix-gateway-18` template of Qubes OS 4.3.2, after the template was updated from the Whonix and Kicksecure stable repositories on 13 December 2026. It runs Debian 13.8, Python 3.13.5 and `security-misc-shared 3:54.2-1`, without a netvm. Its boot_id was `3c461651-8b51-47b4-989d-a05bde957e6d`.
- Host: Qubes OS 4.3.2 running nested under KVM, with dom0 boot_id `07079abe-d80c-4fdd-bd81-e60d4dc8d213` and `qubes-core-dom0 4.3.53`. KSM is on at the outer host (L0), and nothing here depends on timing or memory accounting.
- Before: the module as shipped in 3:54.2-1, sha256 `5f5d7fa5a2008484...`. The package installed at that moment was `3:54.2-1+expu15f02`, the test build for another finding. It differs from the official 3:54.2-1 only in `pam_only_if_su` and the changelog ([`package-build/build02.out`](package-build/build02.out)).
- After: `security-misc-shared_54.2-1+expu15f04_all.deb`, sha256 `a374d343d64c59a4...`. It was built with `dpkg-buildpackage` from tag `54.2-1` plus the patch, then installed. It differs from a rebuild of the tag only in `fm_shim_frontend.py` and the changelog, and that rebuild has the same files as the official package.

In a qube of the Whonix-Workstation template of Qubes OS 4.3.2, which was not updated, the shipped package 3:53.0-1 has the same order of checks. It runs the newline test, then `resolve()`, and no second test ([`logs/shipped-template-check.log`](logs/shipped-template-check.log)). That package was not run through the before/after test.

## Commands

```text
# dom0
qvm-run -p -u user u15-kick 'bash /run/u15/t04.sh'                 # before
qvm-run -p -u root u15-kick 'dpkg -i /root/u15/debs/security-misc-shared_54.2-1+expu15f04_all.deb'
qvm-run -p -u user u15-kick 'bash /run/u15/t04.sh'                 # after
```

[`scripts/t04.py`](scripts/t04.py) builds the directory and the symlinks in a temporary directory and calls the function directly.

## Patch

[The patch](patch/0001-fm_shim_frontend-reject-newlines-in-the-resolved-path-too.patch) is based on Kicksecure/security-misc `3e4f1dae` and applies to tag `54.2-1`. It adds the second check after `Path.resolve()`. It also adds one regression test next to the existing ones in `ci/tests/fm_shim_frontend/test_property.py`.

The test file was run the way the upstream workflow `local-python-lint.yml` runs it, in a Debian 13 container on master `3e4f1dae`. The output is in [`package-build/unit04.out`](package-build/unit04.out):

| Tree | Result |
|---|---|
| master | 15 passed |
| master + the new test only | 1 failed, 15 passed |
| master + the patch | 16 passed |

The test that failed without the patch is `test_symlink_to_newline_dir_rejected`.

## Not covered

- The dialog was not rendered, so there is no screenshot of the two-line entry or of the red warning.
- The pytest run above is a container run, not a run inside the qube.
- On the qube the stable package (54.2-1) was tested. Master (`3e4f1dae`, 54.3-1) was covered by the pytest run only.

## Files

- [`logs/`](logs/): the before and after runs, and the check of the shipped package.
- [`scripts/`](scripts/): the test that ran in the qube.
- [`package-build/`](package-build/): the package builds, their checksums and the pytest run.
- [`patch/`](patch/): the patch.

Models used: tests by Claude Fable 5.2, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
