# Three small fixes for Anti Evil Maid and the dom0 update tools

These are three reliability fixes in two Qubes OS repositories. The patch series are in `patches/`. `verify.sh` rebuilds every tree from them and checks each fix before and after. None of the fixes shows a security impact, so we do not claim one.

| Repository | Base | Head | Tree |
|---|---|---|---|
| `QubesOS/qubes-antievilmaid` | `c085d776c499618cffbb4de062a43c39dd85920d` | `c43b84f3072f07f1c65cef4bfee559bd05e75b5a` | `ab48736d88539da7cca7c642b2842e615f573a1f` |
| `QubesOS/qubes-core-admin-linux` | `1405ac16d3270b9dc404c3c68374df01b3c9e84e` | `1f0658c86a7018c3760c58ef824c286c3ff39d2e` | `9a5d36335be270a49a8961cf7a206996c2a9151d` |

## What each fix changes

**qubes-antievilmaid**

- The early-boot encryption check read the logical volumes from the kernel command line with a dracut helper that returns only one of them. On an installation with separate root and swap volumes, the check skipped every volume but one. It now uses the helper that returns all of them, as the dracut modules do.

**qubes-core-admin-linux**

- The updater compared the required and the installed package version as strings. Version 4.7.0 counted as newer than 4.14.2, and 4.14.2 as older than 4.9.0. It now compares the numbers of the version. The tests are a separate commit.
- `qfile-dom0-unpacker` is setuid root. It ignored a failure of `initgroups()` and went on with the supplementary groups of its caller. It now stops, as it does when `setgid()` or `setfsuid()` fail.

## How it was checked

| Evidence | What ran | What it shows |
|---|---|---|
| Three arms per fix | The check fails on the base, passes with the fix, and fails again with the fix reverted | The check exercises the fixed lines |
| Upstream test suite | `vmupdate/tests` of `qubes-core-admin-linux` on the base and the patched tree | 45 tests pass on the base and 49 on the patched tree, so only the four new tests were added |
| Lint and build | The `shellcheck` commands of the AEM CI, `black -l80` and `pylint` on `vmupdate`, a `-Wall -Wextra -Werror` compile of the unpacker | All exit 0 |
| Shell harness | `harnesses/aem_check_mount_devs.sh` runs the real script against a fake dracut library and a fake sysfs | The unencrypted volume is rejected |
| C harness | `harnesses/unpacker_creds.sh` compiles the real `prepare_creds_return_uid()` with mocked `getpwnam()`, `getpwuid()`, `setgid()`, `initgroups()` and `setfsuid()` | A failing `initgroups()` stops the program, and known users still work. No credentials of the host change |

Everything ran on plain Linux with Python 3.12.3. The AEM repository has no test suite, so its check lives only in `harnesses/`.

## Not tested

- No TPM, TXT, Xen or dom0 was involved. The AEM script ran against stubs, so a boot with a real TPM and an initramfs is still open.
- The dracut library is a stub. Its one-value helper returns the last value and its all-values helper returns every value, as the dracut tools do. We did not rebuild an initramfs.
- The unpacker was never run as root and never unpacked a file. Only its credential function ran, against mocks.
- The version check is exercised through `install_requirements()` with a mocked `run_cmd()`. No RedHat-family template was updated.

To check it yourself, run this with clones of the two repositories in one directory:

```sh
REPOS_DIR=<directory> bash verify.sh
```

The script exits 2 on a setup error, including a missing `REPOS_DIR`, and otherwise ends with `ALL CHECKS PASSED`. It clones two unpatched dependencies from GitHub when they are missing. `verification.log` is the log of the run behind these results.

## Left out

We dropped candidates that earlier published fixes already cover, that did not hold up, or that change intended behavior. The claim that a compromised update qube can inject terminal escapes through `qvm-run` is wrong for stderr, because the Admin API adds `-T` whenever stderr is a terminal. The hidden OEM kickstart entry of the installer media is deliberate.

Several groups need more than a small patch. The PVGRUB2 and Anaconda findings sit in downstream `.patch` files that we could only verify by building GRUB and the installer. The `qubes-fwupd` findings sit in a patch stack and need a build of fwupd to test. The `setenforce 0` in the Fedora update plugin needs a design decision about when to restore it. The Anti Evil Maid findings about sealed-blob substitution, file modes and the `seal` exit trap need TPM hardware to test.

<details><summary>Commits</summary>

`QubesOS/qubes-antievilmaid`

- `c43b84f3072f07f1c65cef4bfee559bd05e75b5a` Check every rd.lvm.lv volume in check-mount-devs

`QubesOS/qubes-core-admin-linux`

- `9c70ac5a28a6cc571a84ef1d4e7e164466bc3ba7` vmupdate: compare required package versions as numbers
- `2bf31003c1dba17f683d9d0f57e2bfb46caf73d0` vmupdate: cover the version check of install_requirements()
- `1f0658c86a7018c3760c58ef824c286c3ff39d2e` dom0-updates: check initgroups() in qfile-dom0-unpacker

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the candidate bugs | Gemini 4 Neon |
| Checking them against the source, and writing the patches, tests, harnesses and this text | Claude Sonnet 5.5 |
| Reviewing the series and the checks, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, tests, harnesses and this text, and Gemini 4 Neon found the candidates and reviewed them in two rounds, with no step checked by hand.
