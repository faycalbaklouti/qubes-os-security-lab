# Defensive fixes for eight Qubes OS packaging and tooling repositories

This directory has 27 small fixes for eight repositories, one patch file per commit. None of the repositories has a test suite that runs without Qubes OS or Windows. The directory `harnesses/` has programs that run the real scripts, Makefiles, patch series and Cython code. They use stand-ins for the services around them. For every repository the checks fail on the base commit and pass with the fixes. Nothing here has been sent upstream.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| QubesOS/qubes-app-linux-split-ssh | On a vault without `~/.ssh`, starting the agent service leaves `~/.ssh` and `identities.d` owned by root with mode 0755, so the user cannot add keys | Create missing parents as the user and leave existing directories alone. A qube with root-owned parents still starts, as before |
| QubesOS/qubes-app-linux-split-ssh | The vault name from `/rw/config/split-ssh-vault` goes unchecked into an `sh -c` string, and targets such as `@dispvm:vault` reach socat split at the colon | Accept only qrexec target characters and pass socket, vault and agent as positional parameters |
| QubesOS/qubes-app-linux-split-ssh | `split-ssh enroll <agent>` without a key ends with "parameter not set" | Show the usage |
| QubesOS/qubes-app-linux-split-ssh | `split-ssh enroll` copies the key although the usage text says it moves it, and a key readable by others stays readable | Move the key, create the directory with mode 0700, set the key to 0600, and refuse a symbolic link or a key the agent already has |
| QubesOS/qubes-linux-scrypt | `keyring-file` in the Makefile starts with a space | Remove the spaces after the commas |
| QubesOS/qubes-linux-scrypt | `get-sources` ignores the pinned `scrypt-1.3.3.tgz.sha256` that builder v2 uses | Check the pin as well as the signed list, and make the pin a prerequisite so a kept tarball is checked again |
| QubesOS/qubes-openssh | A PKCS#11 URI without `module-path`, such as `pkcs11:`, skips the check against remote agent clients and loads the default module | Do the check before the `module_path` branch and free what the early return leaked |
| QubesOS/qubes-openssh | `ssh-agent -P ''` still loads the default module for such a URI | Refuse the URI when the list is empty |
| QubesOS/qubes-openssh | `ssh-host-keys-migration.sh` breaks on a key path with a space, and `g-r` leaves keys with mode 0660 or 0644 unusable for sshd | Quote the name and use `go-rwx` |
| QubesOS/qubes-python-u2flib-host | The HID write retry in patch 0002 uses the wall clock and sleeps after a complete write | Use `monotonic()` and sleep only before another try |
| QubesOS/qubes-python-u2flib-host | Patch 0009 adds `(0x2581, 0xf1d0)`, which patch 3.0.3 already lists | Remove the duplicate |
| QubesOS/qubes-python-u2flib-host | The spec says `License: None` | Use `BSD-2-Clause` |
| QubesOS/qubes-python-hid | `close()` frees the handle but keeps the pointer, so a second `close()` and every call after it hit freed memory. A failed `malloc()` gives NULL to hidapi, and a failed read returns an empty list | Reset the pointer, raise `IOError` for a closed device (also in `error()`) and for a failed transfer, raise `MemoryError`, free the buffer on every path. Pick the buffer from the converted C values only, refuse a feature report length of 0, and close the old handle when a device is opened again or freed |
| QubesOS/qubes-python-lockfile | `get-sources` checks the tarball only against an MD5 sum | Pin the SHA-256 that PyPI publishes and fetch with curl restricted to https, also after a redirect |
| QubesOS/qubes-windows-tools-cross | The MinGW builds of `devcon.exe`, `xencontrol.dll` and `libxenvchan.dll` use the toolchain defaults | Pass the PE hardening options and a stack protector, with libssp linked statically into the DLLs |
| QubesOS/qubes-windows-tools-cross | `Q:\QubesLogs`, which LocalSystem services write to, inherits the default ACL of a new volume | Create it in `diskpart.ps1` with full control for SYSTEM and Administrators only, and drop the grants to Users, Authenticated Users and Everyone |
| QubesOS/qubes-windows-tools-cross | SYSTEM custom actions start `cmd.exe` and `powershell.exe` without a path | Use `[System64Folder]` |
| QubesOS/qubes-windows-tools-cross | `DisableSvc` and `SignQvideoDriver` also run on uninstall | Run them only on install, and only with qvideo for the signing |
| QubesOS/qubes-windows-tools-cross | The default installation disables UAC | Give the feature Level 1001 so the user must select it |
| QubesOS/qubes-windows-tools-cross | `%prep` runs `sed -i` on the source file in the SOURCES directory | Write the substituted file to the build directory |
| QubesOS/qubes-windows-tools-cross | `qnetwork_setup.bat` sets `QSECDNS` to a literal `%` and the `netsh` line for the secondary DNS server cannot work | Set it from `%%i` and use `address=` and `index=2` |
| QubesOS/qubes-builder-windows | The elevated relaunch of `get-be.ps1` passes `-verify`, which the script does not have, and splits values with spaces | Drop `-verify` and pass each name and value as a quoted argument |
| QubesOS/qubes-builder-windows | `get-be.ps1` clones qubes-builder over `git://` | Use https |
| QubesOS/qubes-builder-windows | The master key comes from `hkp://` by its 64-bit ID, and `git tag -v` accepts a good signature by any key in the keyring | Download it over https, require the full fingerprint, verify the tag in a keyring of its own with that key at ultimate trust, and accept it only for a fully valid signer, then import the keys as before. Read the trust from whole gpg status lines, because a user ID can contain `TRUST_ULTIMATE`, and refuse an untagged HEAD or a tag that starts with a dash |
| QubesOS/qubes-builder-windows | `Unpack` in `prepare-be.ps1` calls `UnpackTar7z` with three arguments, so a `.tar.*` archive goes to the log path | Pass the target directory |
| QubesOS/qubes-builder-windows | `sign.bat` ignores a failed `signtool` and uses an http timestamp server | Stop the build and use https |
| QubesOS/qubes-builder-windows | `wix.bat` signs the bundle engine with SHA-1, an old timestamp option and an http server, and ignores failures | Use SHA-256, the https server and stop on failure |

## What was already covered

- **Raw `socat` forwarding in `qubes.SshAgent`.** The opcode filter is already in the tracker (`patches/verified/frontiers/qubes-app-linux-split-ssh-main.patch` and advisory `33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md`), and was posted on QubesOS/qubes-issues#1962 on 12 December 2026. Forcing `ssh-agent -P ""` breaks PKCS#11 hardware keys (QubesOS/qubes-issues#11101), so none of these patches touches it.
- **The two Xen Windows driver forks.** The forks of xeniface and xenbus are legacy R4.0 and R4.1 forks. Current Qubes Windows tools build from the upstream drivers instead. An earlier audit round reported the grant, XenStore and page-count problems in them to security@xenproject.org. A later round fixed them on upstream xeniface in commit `e2ae4b01`. This bundle does not change the forks.
- **Open pull request QubesOS/qubes-app-linux-split-ssh#3.** It only changes how option files of keys are read. All four patches here apply cleanly on top of it.

## Findings that did not hold, or that I left out

- **qubes-python-hid, negative length.** A negative length for a read or a feature report raises an overflow error in Cython before any buffer is used, so nothing overflows. Changing the types in the `.pxd` file would have no effect, because Cython calls hidapi through the prototypes of the header. The harness checks both as they are.
- **qubes-linux-scrypt, space in the Makefile.** Make drops the leading space in every current use of `keyring-file`, so that commit is cosmetic. It stays because the audit asked for it.
- **qubes-linux-scrypt, expired keys.** All five bundled Tarsnap keys are expired, the newest on 2026-02-01. They still verify the current release, and I did not invent a new key. A release signed after the expiry will need one from Tarsnap.
- **qubes-builder-windows, `win-be-deps.conf` and SHA-1.** The SHA-256 digests of the 7zip, wix, Python 2.7 and Python 3.4 downloads match their SHA-1 pins. The msys2 file now answers 404 at SourceForge and at repo.msys2.org, so its SHA-256 cannot be checked, and the file stays as it is.
- **qubes-builder-windows, signing options.** The makefile of the Windows builder never exports the password option or defines the cross-certificate option that the signing scripts use. The script `sign.bat` now stops when `signtool` fails. A password-protected certificate therefore stops the build, where it used to leave unsigned files. Whether to export the options is for the maintainers.
- **Windows installer errors.** The installer ignores the result of the volume script, so a failed `icacls` is not reported. The script `wix.bat` still does not check `insignia`.
- **Other small items.** These are not changed. The unescaped SQL string in the MSI patch tool. The pointer arithmetic in the portablexdr patch. The use of the old wmic tool. The flag that turns off MSI validation in the light linker. The missing digest check of the devcon tarball. The root-side read of option files and the missing `--` before the key stay with pull request 3. The 64-character agent limit and the lines that enroll adds to `rc.local` also stay.

## Things to know before sending

- **Windows.** Nothing ran on Windows. PowerShell 7 on Linux ran the functions of `get-be.ps1` and `prepare-be.ps1`, with real gpg and git and throwaway keys. It also parsed `diskpart.ps1`. The tag check runs against real keys and tags, with trust in the user's own keyring set up to fool it, and with a key whose user ID contains `TRUST_ULTIMATE`. The batch files were read as text. So was the installer source, which `xmllint` and `lxml` also parsed.
- **Log directory.** Programs that run as a normal user and write to `Q:\QubesLogs` may lose their log once the ACL excludes users, especially with UAC on. The `icacls` call was never run. Both need a run on a Windows qube before this goes out.
- **MinGW.** The default PE options of the toolchain here (binutils 2.41) already set ASLR, high-entropy ASLR and DEP, so the explicit options matter for older toolchains. The submodule sources did not build with this gcc. The Makefile options were checked by linking a small DLL, and the `devcon.exe` line was checked in a dry run, because there is no MinGW C++ compiler here.
- **OpenSSH.** The edited patch was applied to openssh 9.3p1 together with the other 56 patches of the spec, with no fuzz. Its remote-client check was run on the extracted `sanitize_pkcs11_provider()` under AddressSanitizer and UBSan. There was no run of a built `ssh-agent`.
- **qubes-python-hid.** A failed transfer now raises `IOError` and not an empty list. Callers such as `python-u2flib-host` therefore see an error where they saw no data. The hidapi library was a stand-in that, like libhidapi-libusb, skips the first byte of the buffer for report number 0.
- **split-ssh.** The harness runs the scripts as root with `ssh-agent` of the user `daemon`. No integration test was added to `tests/splitssh/tests.py`, because it needs a Qubes OS machine.
- **Trailers.** No commit has a `Signed-off-by` or `Co-authored-by` line. The patches do not touch `version`, `rel` or changelogs.

## How it was checked

`verify.sh` makes a shared clone per repository in a scratch directory, compares each patched tree with `trees.json`, and runs the harnesses on the base and on the patched tree. Each "before" run has to fail and each "after" run has to pass. It also runs a syntax check and shellcheck on the changed shell scripts, and `xmllint` on the installer source. The header of the script lists the tools and environment variables. `style-check.log` has the mechanical checks. They cover every commit message, the shape of each repository and this page, with no failures.

```
REPOS_DIR=/path/to/checkouts PWSH=/path/to/pwsh ./verify.sh
```

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the findings | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Patches, harnesses, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Review of the patches and harnesses | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |

The reviewer only reviewed and wrote none of the patches or text.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, harnesses and page, Gemini 4 Carbon reviewed them, and nothing was checked by hand.
