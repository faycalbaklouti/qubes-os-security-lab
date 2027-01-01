# Wave 50: Anti Evil Maid and dom0 updates, builder, rpm-oxide, YubiKey and Thunderbird

This wave audited 15 Qubes OS repositories for Qubes OS 4.3.2. It published 14 tracker-only commits (12 fixes and 2 test commits) in 7 of them, in two verified proof bundles. We submitted nothing upstream.

None of the 36 findings is a confirmed security issue, and none of the fixes is presented as one. The audit labelled 19 findings as security candidates. It read them in the source, or checked them only with a local stand-in test, and none was run on Qubes OS. Eight repositories have no commit, and their findings are listed in the last table.

Bundle 1 covers Anti Evil Maid and the dom0 update tools, plus six boot, firmware, installer and Whonix repositories that got no commit. Bundle 2 covers the builder, rpm-oxide, YubiKey login and Thunderbird attachments, plus two more repositories that got no commit.

## Scope

Two audit tracks read the code. Track 2 also ran local tests for some of its findings. A later step wrote the fixes and a before and after check for each one.

| Audit track | Repositories audited | Findings reported | Repositories with commits |
|---|---|---|---|
| Firmware updates, Anti Evil Maid, PVGRUB2, installer, installer add-on, installer media templates, dom0 update tools and Whonix admin add-on | 8 | 24 | 2 |
| Builder, builder GitHub bot, rpm-oxide, Split GPG, YubiKey login, Thunderbird and snap helper | 7 | 12 | 5 |

A repository without a commit is not clean. Eight of the 15 audited repositories have none, and all seven that have commits also have findings that stay open next to their fixes (see the last table).

Both tracks compared each finding with open issues, pull requests, Qubes security bulletins and earlier waves. Track 1 set aside 11 groups of candidates that these already cover, and Track 2 set aside 6. The first review of Bundle 1 found four more groups among the fixes. Five fix commits and one test commit in three repositories repeated changes that earlier waves already published. One covered the unpacker check of an unknown user name. One covered the CPU family key of the microcode tool, with its test. One covered the freshness slots of a second Anti Evil Maid stick. One covered the crash of the Initial Setup text spoke. We dropped them, so the Initial Setup add-on has no commit. The review of Bundle 2 found one more: the snap helper fix, which repeats a change that an earlier wave already published. We dropped it, and the snap helper has no commit.

## Bundle 1: Anti Evil Maid and dom0 update tools

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-antievilmaid` | 1 | The early-boot encryption check reads every `rd.lvm.lv` volume from the kernel command line. It used a dracut helper that returns only one value, so on an installation with separate root and swap volumes it skipped all but one. One fix. |
| `QubesOS/qubes-core-admin-linux` | 3 | `vmupdate` compares the required and the installed package version as numbers, so 4.7.0 is no longer newer than 4.14.2 and 4.14.2 is no longer older than 4.9.0. The setuid `qfile-dom0-unpacker` stops when `initgroups()` fails, as it does when `setgid()` or `setfsuid()` fail, instead of keeping the groups of its caller. Two fixes, 1 test commit. |

Proof bundle: [qubes-defensive-fwupd-aem-pvgrub2-installer-adminlinux-20270101](../../proofs/qubes-defensive-fwupd-aem-pvgrub2-installer-adminlinux-20270101/README.md), also as a [folder at commit 0e270cd](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0e270cd7ad69ce2fa7b1a50ed741cc6dd6501d53/proofs/qubes-defensive-fwupd-aem-pvgrub2-installer-adminlinux-20270101). It holds 4 commits in 2 repositories: 3 fixes and 1 test commit. The Anti Evil Maid repository has no test suite, so its check lives in the bundle.

Two fixes change behavior. An Anti Evil Maid system with an unencrypted volume that the old check skipped now fails the check. The unpacker now exits on a failed group change, where it went on.

## Bundle 2: builder, rpm-oxide, YubiKey login and Thunderbird

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-builderv2` | 5 | `umount-kill` kills every process that `lsof` lists, including the first one, which a double header filter dropped. It matches a mount point and the mounts below it, so a sibling chroot with the same name prefix is left alone. `debian-quilt` keeps the last entry of `series.conf` when the file has no final newline. `download-file --uncompress` runs `bunzip2` for `.bz2` files. Four fixes, 1 test commit. |
| `QubesOS/qubes-builderv2-github` | 2 | The bot took the URL of any GitHub repository after a `Fixes` or `Closes` line for a `qubes-issues` ticket and commented on the ticket with the same number. It now accepts only `qubes-issues` URLs. `action build-iso --final` passes the flag on to the ISO action. Two fixes. |
| `QubesOS/qubes-rpm-oxide` | 1 | The Debian package declares an architecture of `any`, because it ships two compiled programs that link against librpm. One fix. |
| `QubesOS/qubes-app-yubikey` | 1 | With the default empty login password, both `qvm-run` calls of `yk-auth` read from `/dev/null`, so the password that PAM writes to its input no longer goes to the USB qube. One fix. |
| `QubesOS/qubes-app-thunderbird` | 1 | `qubes-attachment-host` exits normally on SIGTERM and removes the staged attachment directory, where it left the files in `/tmp`. One fix. |

Proof bundle: [qubes-defensive-builderv2-rpmoxide-splitgpg-yubikey-20270101](../../proofs/qubes-defensive-builderv2-rpmoxide-splitgpg-yubikey-20270101/README.md), also as a [folder at commit 0ebd4a7](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0ebd4a728ee6815d07df31274c8417dc65684c93/proofs/qubes-defensive-builderv2-rpmoxide-splitgpg-yubikey-20270101). It holds 10 commits in 5 repositories: 9 fixes and 1 test commit. Only `qubes-builderv2` carries its tests in a commit. The other four repositories have their checks as harnesses in the bundle. The bot repository has no test commit, because its upstream tests need PyGithub, live repositories and tokens.

The audit read in the code that the YubiKey password also reaches a qube that the YubiKey documentation marks as untrusted. On a laptop with an internal keyboard, a password typed at the dom0 login would then go to the USB qube. We did not observe that through `pam_exec` on a dom0. The fix stays a reliability change, and we claim no security impact.

We changed nothing in Split GPG. The secret key import needs a design decision, because GnuPG 2.4.4 has no import option that ignores secret keys. The option list only misparses a key value that starts with a dash.

## Three findings that need a closer look

The audit read these findings in the source and did not run them. None has a patch. The last table lists the other open items.

### Firmware metadata from the update qube

In `qubes-fwupd`, the update qube downloads a firmware metadata archive and unpacks it before dom0 verifies any signature. The download follows every redirect. The audit read that the unpacking tool builds each output path from names inside the archive and never checks for `..`. A compromised mirror could then write files outside the metadata directory in the update qube. So could a network attacker who downgrades a redirect. The audit rated this medium, and it found no effect in dom0.

We left it alone because the code lives in a patch stack, so a check needs a fwupd build.

### Anti Evil Maid secrets on the boot stick

In `qubes-antievilmaid` the sealed secret files share one TPM key and one PCR policy, and nothing in a file says which secret it holds. The choice of the TOTP mode depends only on whether a file named `secret.otp.sealed2` exists on the unencrypted stick. The audit read two attacks for someone with offline access to the stick. Renaming files makes the next boot print the TOTP secret in place of the user's secret text. Deleting the TOTP file drops the boot to passphrase-only entry without a warning. On TPM 2.0 the blobs use an unauthenticated AES mode, so flipped bits would still decrypt.

The attacker here is a physical evil maid, which is the case Anti Evil Maid is built for. We did not patch it, because a check needs TPM hardware and a redesign of the sealed format is the maintainers' decision.

### Whonix policy tags after a template change

In `qubes-core-admin-addon-whonix`, a clearnet Kicksecure qube whose template used to be a Whonix template keeps its Whonix tags, because the tag removal code exits early for a Kicksecure template. The audit read that such a qube would keep `qrexec` access that the Whonix policy gives to Whonix gateways. The audit rated it medium and ran nothing.

We left it alone because it needs a live Whonix setup to check, and the intended policy is a decision first.

## Verification

Each bundle has a `verify.sh` that rebuilds the patched trees from the patches on clean clones and compares every commit and tree with the recorded hashes. The script runs each fix check three times. It must fail on the base tree, pass on the patched tree and fail again with the fix reverted. Both logs end with `ALL CHECKS PASSED`.

| Run | Check | Result |
|---|---|---|
| Bundle 1 | The real `check-mount-devs` script runs against a fake dracut library and a fake sysfs. `install_requirements()` runs with `run_cmd()` replaced. The real `prepare_creds_return_uid()` compiles with mocked `getpwnam()`, `getpwuid()`, `setgid()`, `initgroups()` and `setfsuid()`. | All 3 fixes pass the three arms. The `vmupdate` suite goes from 45 to 49 tests. `shellcheck`, `black -l80`, `pylint` and a `-Wall -Wextra -Werror` compile all exit 0. |
| Bundle 2 | Each fix has a test that runs on copies of the changed scripts with stand-ins for `lsof`, `umount`, the GitHub library, `qvm-run` and Thunderbird. | All 9 fixes pass the three arms. 3 tests of unchanged behavior pass on the base and the patched tree. New tests: 5 for the builder, 8 for the bot, 1 for rpm-oxide, 2 for YubiKey and 2 for Thunderbird. `shellcheck` reports 0 findings on the base and on the patched tree. |
| Review | Two independent review rounds for each bundle read the patches and the checks. The last round of each bundle rebuilt all its commits and trees on fresh clones: 4 for Bundle 1 and 10 for Bundle 2. | Both bundles were cleared. Every hash matched, and each fresh log matched the shipped log byte for byte. |

Nothing ran on a Qubes OS system or in a real qube. Everything ran on plain Linux with Python 3.12.3, and no step used a real GitHub, TPM, Xen or dom0.

Bundle 1 ran the Anti Evil Maid script against stubs, so a boot with a real TPM and an initramfs is still open. The dracut library is a stub, and we did not rebuild an initramfs. The unpacker never ran as root and never unpacked a file. Only its credential function ran, against mocks. The version check ran through `install_requirements()` with a mocked `run_cmd()`, and no RedHat-family template was updated.

Bundle 2 ran `yk-auth` directly and not through `pam_exec` in a dom0 login. The Thunderbird test sends SIGTERM to the host itself, and we did not check that Thunderbird stops the host that way. No template or `.deb` was built, and no container or Qubes executor ran. The rpm-oxide check reads the two Debian packaging files and does not build the package. The other tests of `tests/test_scripts.py` did not run, because they clone from GitHub.

## Observations without a patch

A fix can close one defect of a finding and leave its others open. This table lists the main items that stay open, and it leaves out smaller defects of the same findings. The audit read each item in the source, and for some of them it also ran a local check on plain Linux, for example with GnuPG 2.4.4 for the two Split GPG items. None ran on Qubes OS. The seven patched repositories that still have open items appear here too.

| Repository | Left unpatched | Why |
|---|---|---|
| `qubes-fwupd` | The `.jcat` download and `jcat-tool` path, described above. The experimental `update-heads` flow extracts the `.cab` as root in dom0 without checking its signature, and accepts any metadata that the LVFS certificate signs. | Needs a fwupd build. The claim that a compromised update qube can inject terminal escapes through `qvm-run` is wrong for stderr, because the Admin API adds `-T` whenever stderr is a terminal, so we dropped it. |
| `qubes-linux-pvgrub2` | The Xen command line patch copies the guest command line without a check for a zero address or a final NUL byte, and mishandles backslashes in single quotes. The `search` patch casts disk data to an EFI structure on Xen, where no EFI disk driver exists, so `search --root-dev-only` may crash. | The fixes sit in downstream `.patch` files that a check can only test with a GRUB build. |
| `qubes-anaconda` | The EXTLINUX writer scans the wrong directory for `xen-*.gz` and fails with `IndexError`. The Date and Time spoke raises `ValueError` for a day that does not exist in the new month. The X server retry can wait out its full timeout on an unreaped process. | Each needs an installer build to check. |
| `qubes-anaconda-addon` | A versionless template package name crashes the template list. | Not part of this series. An earlier wave already published the fix for the text spoke, which read D-Bus properties that do not exist, so we dropped ours. |
| `qubes-lorax-templates` | Any attached volume labeled `QUBES_OEM` becomes the default boot entry of the installer media. | The hidden OEM kickstart entry is deliberate, so we did not treat it as a defect. |
| `qubes-core-admin-addon-whonix` | The Whonix tag case above. The fallback `sys-whonix` name is not checked for the network role. `80-whonix.policy` hardens `@tag:anon-vm` but not `@tag:anon-gateway`. | Need a live Whonix setup to check, and a decision on the intended policy. |
| `qubes-antievilmaid` | The sealed file case above. The `seal` script loses its cleanup trap, so `srk-password` stays in `/run`. Files get no restrictive mode. The TPM 2.0 re-provisioning check looks for the freshness index as `0x454d`, but `tpm2_nvreadpublic` prints `0x100454d:`, so it never matches. | Need TPM hardware to test. An earlier wave already published the fixes for the freshness slots of a second stick, so we dropped ours. |
| `qubes-core-admin-linux` | The copy wrappers use the same `qvm-run` pattern as the dropped fwupd claim, and we did not recheck them. `usbguard.service` does not start without `usbcore.authorized_default=0`. The Fedora update plugin runs `setenforce 0` and never restores it. | An earlier wave already published the fix for the `getpwuid(atoi(username))` fallback that runs the unpacker as root for a bad user name, and the `cpu-microcode-info` fix, so we dropped ours. The last item needs a design decision on when to restore it. The others are not part of this series. |
| `qubes-builderv2` | The container copy-out accepts a FIFO. The Build-Depends parser returns nothing for a final field. Dots in component names break log names and `qb self upgrade`. While testing `umount-kill` we saw that `read -r -a` takes only the first line of the mount list, so only the deepest of several nested mounts is unmounted. | Need a larger change or a decision. |
| `qubes-builderv2-github` | Final ISO uploads get no release label. `BuildLog` output over 64 KiB can deadlock the action process until the six-hour timeout. | Need a larger change. |
| `qubes-rpm-oxide` | A signature with a critical Signer User ID subpacket is accepted, because the parser clears the critical bit before it checks the type. A signature with a hashed fingerprint and no unhashed issuer key ID is rejected. `sigparse` reads its whole input into memory. `HeaderBuilder` takes empty headers and zero-count entries. | Need a decision on how the parser treats the critical bit, and a Rust build to check. |
| `qubes-app-linux-split-gpg` | `qubes.GpgImportKey` imports a secret key, and the wrapper misparses the value of `--default-key` and `--export-options`. The log file is truncated, and `QUBES_GPG_AUTOACCEPT` needs `/run/qubes-gpg-split` to exist. | The import needs a design decision. The rest is not part of this series. |
| `qubes-app-thunderbird` | The RPM spec omits `Requires: python3` and `qubes-core-agent`, and the Debian control file omits `qubes-core-agent` and declares `Architecture: any`. | Not part of this series. |
| `qubes-app-yubikey` | The variable-length HMAC mode rejects about 1 login in 256, and `exec sg qubes` interpolates `$0 $*` unquoted. | Not part of this series. |
| `qubes-app-linux-snapd-helper` | Parallel-install snaps mount on the wrong directory. | An earlier wave already published this fix, so there is no commit here. |

## Result

No exploit was run against Qubes OS and no Qubes OS security impact is confirmed. The 12 fixes are reliability or hardening changes, and the other 2 commits are tests.

Two of the patched packages run in dom0 with input from less trusted places. `qfile-dom0-unpacker` unpacks files that a qube sends, and the YubiKey login handles the dom0 password. Their fixes were tested only in local harnesses, not on Qubes OS.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in Track 1 | Gemini 4 Neon |
| Bug finding in Track 2 | Gemini 4 Carbon |
| Patches, tests, harnesses and bundle texts | Claude Sonnet 5.5 |
| Review of both bundles, two rounds each | Gemini 4 Neon |
| This report | Claude Sonnet 5.5 |
| Review of this report, two rounds | Gemini 4 Neon |
| Provider fallbacks | None |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches, tests and this report, and Gemini 4 Neon reviewed them, without hand checks.
