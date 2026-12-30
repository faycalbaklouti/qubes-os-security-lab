# Defensive fixes for seven Qubes OS components

This directory has 23 fixes in seven repositories, one patch file per commit. The repositories have no tests for these parts, so the directory `harnesses/` has programs that run the real code against stand-ins for the kernel, qrexec, sysfs and the TPM tools. For every repository the checks fail on the base commit and pass with the fixes. Nothing here has been sent upstream, and nothing ran on a Qubes OS installation.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| QubesOS/qubes-fwupd | Debian and Whonix UpdateVMs crash while refreshing LVFS metadata when the `.jcat` file has two `.p7b` entries of the same name, because the Debian package lacks the patch that the RPM has | Add the patch to `debian/patches/series` |
| QubesOS/qubes-fwupd | A compromised UpdateVM can send unlimited data into dom0, and the `.p7b` signature may have text or a second PEM block around it. `filecmp.cmp` compares only size and time stamp | Limit each copy with `prlimit`, hash in chunks, accept only one PEM block as signature, compare contents |
| QubesOS/qubes-fwupd | `qubes-fwupdmgr update` fails when its output is piped or logged, because `qvm-run` rejects the color options without the escape filter | Run the download through `run_in_tty()` like the metadata download |
| QubesOS/qubes-fwupd | `_get_dom0_updates()` leaks a pty descriptor per call, fails when `fwupdmgr` says there is nothing to do (status 2), and hides read errors | Close the descriptor, accept status 2, raise other errors |
| QubesOS/qubes-dummy-psu | `/dev/dummy_psu` is writable by everyone | Create it with mode 0600 |
| QubesOS/qubes-dummy-psu | A reader can call the property callback before the PSU is stored (NULL dereference), and parallel ioctls write past the arrays | Store the object before registering, lock the ioctls, refuse changes after registering |
| QubesOS/qubes-dummy-psu | Strings from user space are not terminated, the update loop reads one entry too far, a failed `kzalloc()` is tested with `IS_ERR()`, an unknown type becomes -1 | Terminate, bound, check for NULL, require the enum prefix, use the unknown type |
| QubesOS/qubes-dummy-psu | `qubes-psu-client` runs the qube name through `/bin/sh` | Check the name, use `fork()` and `execv()` |
| QubesOS/qubes-dummy-psu | The client crashes on JSON without `NAME` or `TYPE`, leaks every parsed object, and `IOCTL_PSU_ADD_PSP` reads past the key string | Check every value, release each object, copy the key into a zeroed buffer |
| QubesOS/qubes-dummy-psu | The client closes standard input at exit, and its signal handler calls `fprintf()` | Close only descriptors above 0, use `sig_atomic_t`, print nothing in the handler |
| QubesOS/qubes-dummy-backlight | `qubes.SetBrightness` fails for 08 and 09 and sets 8 percent for 010, because bash reads leading zeros as octal | Compute with base 10 |
| QubesOS/qubes-dummy-backlight | `qubes.SetBrightness` cannot set the brightness when `/sys/class/backlight` has more than one device | Set each device by its own maximum |
| QubesOS/qubes-linux-kernel | `kexec_file_load()` stays enabled, because `config-qubes` disables only `CONFIG_KEXEC` | Add `# CONFIG_KEXEC_FILE is not set` |
| QubesOS/qubes-linux-kernel | `xen-pciback-pm-suspend.patch` dereferences the driver data before it checks it | Check it, with the same hunk lengths |
| QubesOS/qubes-linux-kernel | `mod-sign.sh` signs with sha256 while the kernel uses sha512, ignores a failing `sign-file`, and checks one random module | Read the hash from `.config`, stop at the first error, check every module |
| QubesOS/qubes-linux-kernel | `kernel.spec.in` appends `config-rust` to the source file `config-qubes` on every build | Append to a copy |
| v4l2loopback (a submodule of qubes-linux-kernel) | The control ioctl tests `copy_from_user()` with `< 0`, so a bad pointer creates or queries a device | Return `-EFAULT` |
| QubesOS/qubes-vmm-xen-guest | `grep -q [^0-]` in the transformed `xen-version` script is a glob in dash, so files called `0` or `^` change the result | Quote the regex |
| QubesOS/qubes-trousers-changer | `tpm2_id` leaves its TPM session and a temporary file behind when a command fails | Flush and remove them from an `EXIT` trap |
| QubesOS/qubes-trousers-changer | An empty TPM ID makes `/var/lib/tpm` a link to `tpms/` itself | Accept only a whole output of 40 hex digits or `unknown` |
| QubesOS/qubes-trousers-changer | A failed identification leaves `/var/lib/tpm.migrating`, and the data stays there | Put the directory back and fail |
| QubesOS/qubes-trousers-changer | `xxd` and `killall` are used but not required | Require the two files |

## Where the files live

Three directories of qubes-linux-kernel are git submodules, so a patch to qubes-linux-kernel cannot change their files. The patches go to the repositories that hold them: QubesOS/qubes-dummy-psu, QubesOS/qubes-dummy-backlight and v4l2loopback/v4l2loopback (tag v0.15.4). The maintainer of qubes-linux-kernel then updates the submodule commits. The two Qubes submodule repositories have the files that the fixes change in the same state as the commits that qubes-linux-kernel records.

## Left out on purpose

- **qubes-pykickstart, `bcl.asc`.** The upstream signing key of Brian C. Lane expired on 2026-10-11. Only the owner of the key can extend it, and the repository must not carry a different key without the maintainers deciding that. So there is no patch.
- **`trousers_changer_identify` without `tpm_version_major`.** The claim was that the script stops when the version file is missing. It does not stop, because the `cat` runs inside the condition of an `if`. Bash then ignores `set -e` and treats the test as false. The check passes on the base commit, so nothing changes.
- **Release field of trousers-changer.** Using `@REL@` needs a `rel` file, which the build tool demands, and the maintainers own that file. The hard-coded `Release: 1` stays.
- **Unsigned modules in the initramfs of kernel.spec.in.** The initramfs is built before the signing step. Moving one of them changes the build order, which needs a real kernel build to check.
- **Locking the property reads in dummy_psu.** The power supply core reads the properties from inside `power_supply_register()` while the ioctl holds the lock, so taking the same lock there would deadlock. The reads stay unlocked. Their data is an array in the object, which exists until `power_supply_unregister()` returns.
- **qubes-fwupd, tests inside the patches.** qubes-fwupd patches the upstream tests in the same patch when behaviour changes. These patches do not, because the checks in `harnesses/fwupd_harness.py` run the same code with a real `openssl` and need no Qubes OS.

## Things to know before sending

- **Size limits in qubes-fwupd.** The limits are 64 MiB for metadata, 64 KiB for a signature and 1 GiB for a firmware archive. They are guesses with room to spare, and the maintainers may want other numbers. Real LVFS signatures were not tried, only PEM files made by `openssl cms`.
- **Open pull requests.** The fwupd patches are three new files, numbered 13 to 15. Their `Patch` lines come at the end of the list in `fwupd.spec.in`, and they apply on the existing patches 1 to 12. A pull request that adds a patch 13 needs its numbers shifted.
- **Build.** None of the packages was built with rpmbuild, dpkg-buildpackage or the Qubes builder, and no kernel was built. The checks run the changed files, but the kernel module runs against stand-ins and not against a Linux tree.
- **Not tested on a live system.** Stand-ins replace the kernel, the power supply core and qrexec. Further stand-ins replace the Qubes and fwupd command line tools, sysfs and the TPM tools. No kernel loaded `dummy_psu` or v4l2loopback.
- **Trailers.** No commit has a `Signed-off-by` or `Co-authored-by` line. Every commit has the author and committer `faycalbaklouti`.
- **Style checks.** `style-check.log` has no failures. One warning stays: the qubes-dummy-psu change is 238 lines, because it fixes the kernel module and the client in six separate commits, and each commit is small.

## Review

The cross-family reviewer read all 23 patches, the harnesses and `verify.sh`, and ran `verify.sh` itself. It found a problem in one of the 23 patches and two in the bundle, and each is fixed.

- **TPM ID check in `trousers_changer_identify`.** The check read the output line by line, so an ID such as `unknown` followed by a second line still passed and reached `tpm_setup`. The script now checks the whole string with `case` and its length, and the harness has multi-line IDs.
- **`verify.sh` setup.** It failed when `VERIFY_TMP` named a new directory, it ignored `REPOS_ROOT`, and it did not find repositories that sit in a submodule or next to the checkout directory. It now creates the directory and looks in all those places.
- **A hang in the `mod-sign.sh` harness.** The unpatched script reads standard input when it finds no module, so a run on a terminal waited forever. The harness now reads from `/dev/null`.

It also asked for the reviewer to be credited by name, which this page now does.

## How it was checked

`verify.sh` makes a shared clone per repository, applies the patches, compares each resulting tree with `trees.json` and runs the checks. "Before" is the base commit and "after" has every patch. Each "before" run has to fail and each "after" run has to pass. C code is built with `-Wall -Wextra -Werror` and AddressSanitizer and UBSan. The shell scripts also pass `bash -n`, and `shellcheck` reports nothing new. The Python code of qubes-fwupd runs against the real fwupd 2.0.16 source. The script checks the tarball against a pinned sha256 sum. It applies the patches of the spec for dom0 and the patches of the Debian series for the VM. The 27 unit tests of fwupd still pass.

```
REPOS_DIR=/path/to/checkouts ./verify.sh
```

The header of the script lists the tools and variables it reads. `verification.log` is the output of one run.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the problems | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Patches, harnesses, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Cross-family review of the patches, harnesses and `verify.sh` | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |

Gemini 4 Neon found the problems and wrote none of the patches or text.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, harnesses and this page, Gemini 4 Neon found the problems, and Gemini 4 Carbon reviewed them.
