# Audit update 30 December 2026: Wave 24, the last 24 QubesOS repositories

We found no QSB break in the last 24 Qubes OS repositories we read on 30 December 2026. That completes the `QubesOS` GitHub organization: 203 of 203 repositories are accounted for. 191 are code or packaging repositories that we read line by line, and 12 are documentation, website or archived shells with nothing to run. Discovery listed 18 defensive bugs in 11 repositories, and all 11 now have patches. The other 13 repositories are clean.

46 patch files in one proof bundle cover the 11 repositories: [qubes-defensive-plymouth-firmware-packaging-libs-20261230](../../proofs/qubes-defensive-plymouth-firmware-packaging-libs-20261230), published in commit `602af336e9ae`. 40 are fixes and 6 are tests. The tests are unit tests and helper harnesses that ran on a build host. No patch ran on a Qubes OS system, on Xen, on real firmware or on a boot screen, and we opened no upstream pull request or ticket. The [model list](#models-used) names every model.

| Track | Area | Repositories | Findings | With a patch | Clean |
|---|---|---:|---:|---:|---:|
| 1 | Firmware, early boot, drivers and Plymouth | 12 | 8 | 6 repositories | 6 |
| 2 | Builder, native library backports, Arch repository helpers and Python packaging | 12 | 10 | 5 repositories | 7 |

All 18 findings are defensive bugs. None is a Qubes security bulletin and none is a security advisory in our tracker.

## Why nothing went to qubes-issues

We filed nothing on `QubesOS/qubes-issues`. That tracker only gets verified security impact on shipped Qubes OS, and none of the 18 findings reaches that bar.

| Group | Findings | Why it stays here |
|---|---:|---|
| Plymouth and the `qubes-dark` theme | 2 | An attacker needs the keyboard of the machine during boot. The theme keeps the disk passphrase in memory after unlock and shows it again on a keypress. That is memory hygiene inside one trust domain and crosses no qube or Xen boundary. The Plymouth package itself is only built for R4.1 and R4.2. |
| Package scriptlets and firmware | 5 | Updates of microcode and GPU firmware do not always rebuild the initramfs, so the next boot can use older early firmware. This is an update defect with no attacker action. The System76 firmware tool is an unmodified fork that Qubes does not package. |
| Builder and repository infrastructure | 6 | `qubes-builder-github` belongs to the old Builder v1 and `qubes-linux-repo-archlinux` serves the old Arch builder. Neither is built for R4.3. The flaws need a trusted bot, a hosting account or a signing key, which makes them infrastructure hardening. |
| Archived and vendored libraries | 5 | `qubes-libsolv`, `qubes-zlib`, `qubes-xorg-x11-drv-amdgpu` and `old-qubes-python-u2flib-host` ship only in old releases or are retired. The packaging and parsing flaws there do not run in a current system. |

The bugs worth keeping are in the patches. A person can decide whether any of them belongs upstream.

## Track 1: firmware, early boot, drivers and Plymouth

We read 12 repositories. Six ship in Qubes OS R4.3 and six do not. Integrity pins on all downloaded sources (SHA-512 or SHA-256, and a detached GPG signature for the firmware tarball) check out.

| Repository | In R4.3 | What goes wrong | Fix |
|---|---|---|---|
| `qubes-linux-firmware` | Yes | The AMD microcode and GPU firmware subpackages carry no scriptlet, so updating one alone leaves the initramfs old | Add the rebuild scriptlets |
| `qubes-artwork` | Yes | The `qubes-dark` theme keeps the typed passphrase after unlock and shows it on a keypress | Forget the passphrase after unlock |
| `qubes-intel-microcode` | Yes | The `%post` scriptlet rebuilds one initramfs, fails on images that are not kernels, counts a commented `ucode=scan` and can package `~` backup files | Rebuild every installed kernel, ignore comments, drop backup files |
| `qubes-system76-firmware` | No | A digest is used as a cache path, so `../` deletes files as root. A cached digest skips the signed tail. A mapping leaks and a bounds check is three bytes short | Accept only digests, compare with the signed tail, unmap and read inside the bounds. Three test commits |
| `qubes-plymouth` | No | An incomplete escape sequence loops for ever, `String.Length` dereferences null on a non-string, and an unused patch copy ships | Stop on the incomplete sequence, return null, remove the copy |
| `qubes-xorg-x11-drv-amdgpu` | No | A patch compares two different pointer types and the spec skips `autoreconf` although a patch changes `configure.ac` | Compare the same type and run `autoreconf` |

Six repositories need no change: qubes-alsa-sof-firmware, qubes-grubby-dummy, qubes-grub2-theme, qubes-xorg-x11-drv-intel, qubes-alsa-lib and qubes-alsa-utils.

## Track 2: builder, library backports and Python packaging

We read 12 repositories with 235 tracked files, and the 16 files inside one vendored tarball. Only three ship in R4.3: qubes-python-looseversion, qubes-python-objgraph and qubes-python-panflute. All three are small, patch free wrappers around pinned sources and are clean.

| Repository | In R4.3 | What goes wrong | Fix |
|---|---|---|---|
| `qubes-builder-github` | No | The upload command accepts any dist for a template, bot checks trust the wrong issue author, the webhook starts without a secret and compares it with a plain match, the repository name reaches qrexec unchecked, and signed commands accept extra armor lines or several signers | Check the dist, adopt only bot issues, require the secret and compare it safely, validate the name, wait for the child, take exactly one signer. 13 patches |
| `qubes-linux-repo-archlinux` | No | The database is signed before the packages are checked, a directory is not quoted, the unstable sync calls the wrong script and the commit step uses wrong paths | Check first, quote, call the right script, use the real directories. 5 patches |
| `qubes-libsolv` | No | The home directory rpmdb patch has a flag that is never read and a doubled root prefix | Use the home directory rpmdb when asked |
| `qubes-zlib` | No | The spec builds `minizip` whether or not it is wanted | Build `minizip-compat` only on request |
| `old-qubes-python-u2flib-host` | No | The AppID check accepts look-alike suffixes and an uppercase scheme, follows an http redirect, writes soft token keys readable by everyone and indexes short frames | Match at label boundaries, bound the fetch on https, write mode 0600, reject short frames. 7 fixes and 3 tests |

Seven repositories need no change: qubes-libcomps, qubes-pytest, qubes-python-pytest-asyncio, qubes-python-quamash, qubes-python-looseversion, qubes-python-objgraph and qubes-python-panflute.

## Defensive bundle

Each patch fixes one defect. The two repositories with a test suite keep their tests as separate commits. The other nine have harnesses that run the real scripts, specs and C code with stand-ins for GitHub, GnuPG, qrexec, D-Bus and Plymouth. Every check fails on the base commit and passes with the fixes. The patches of one repository apply in order.

| Repository | Base commit | Final tree | Patch files |
|---|---|---|---|
| `old-qubes-python-u2flib-host` | `7312bdd22283` | `cd2cfc4249a0` | 10 |
| `qubes-artwork` | `d916574d8468` | `3f69769face8` | 1 |
| `qubes-builder-github` | `a48840cb18aa` | `7e027d083258` | 13 |
| `qubes-intel-microcode` | `0968cfa9b7f4` | `45173130c266` | 3 |
| `qubes-libsolv` | `ea7cffc5dbc5` | `7dd4b8e1cd28` | 1 |
| `qubes-linux-firmware` | `a3fb4efe4df0` | `c5d9b4f5dcf5` | 1 |
| `qubes-linux-repo-archlinux` | `8e5babf9cdd3` | `ccc031f26a26` | 5 |
| `qubes-plymouth` | `6d714f2b1f42` | `97434a426bf4` | 3 |
| `qubes-system76-firmware` | `b64262e18768` | `51c18712be62` | 6 |
| `qubes-xorg-x11-drv-amdgpu` | `f986a077e646` | `98e574878416` | 2 |
| `qubes-zlib` | `6e2a4acc6081` | `4a17dd0c790e` | 1 |

The webhook service now refuses to start without a secret, so a site has to set one. A signed command with more than one signer is refused, and so is a template upload for a dist that the key does not allow. None of the patches carries a `Signed-off-by`, so a person has to review them first.

<details id="models-used">
<summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery, firmware, early boot and Plymouth | Gemini 4 Neon |
| Discovery, builder, libraries and Python packaging | Gemini 4 Carbon |
| Patches, tests, harnesses, commit messages and bundle page | Claude Sonnet 5.5 |
| Cross-family review of the bundle | Gemini 4 Carbon |
| This page and the root README update | Claude Sonnet 5.5 |
| Cross-family review of this page and the root README update | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found bugs, Claude Sonnet 5.5 wrote it, Carbon and Neon reviewed it, no hand check.
