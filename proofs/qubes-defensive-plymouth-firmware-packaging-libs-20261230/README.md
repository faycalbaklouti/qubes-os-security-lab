# Defensive fixes for eleven Qubes OS components

This directory has fixes for small bugs in eleven repositories: 40 fix patches and 6 test patches, one patch file per commit. Two repositories have unit tests of their own, so their new tests are separate commits. The other nine have no test suite, so the directory `harnesses/` has programs that run the real scripts, specs, patch series and C code with stand-ins for the services around them. For every repository the checks fail on the base commit and pass with the fixes. Nothing here has been sent upstream.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| QubesOS/old-qubes-python-u2flib-host | The AppID check accepts a facet on a look-alike public suffix and one with an uppercase scheme, follows a redirect to http without a limit, writes soft token keys readable by everyone, and indexes short HID frames and empty responses | Match suffixes at a label boundary, lowercase the scheme, bound the fetch and keep it on https, write the token with mode 0600, reject short frames and responses without a status |
| QubesOS/qubes-builder-github | The upload command takes any dist for a template, bot checks trust the wrong issue author, the webhook starts without a secret and compares it with a plain string match, the repository name reaches qrexec unchecked, and signed commands accept extra armor headers or several signers | Check the dist, adopt only issues of the bots, require the secret and compare it safely, validate the name, wait for the child and close its output, take exactly one signer, quote the trap and keep the report in a temporary directory |
| QubesOS/qubes-system76-firmware | `Cache::object` uses a digest as a path, so `../` deletes files as root, a cached digest is scheduled without the signed tail, and `Sideband` leaks its mapping and checks bounds three bytes short | Accept only digests, compare the digest with the signed tail, unmap the sideband and read inside its bounds, with a test commit for each |
| QubesOS/qubes-linux-repo-archlinux | The database is signed before the packages are checked, a package directory is not quoted, the unstable sync calls the wrong script, and commit-testing-to-current uses wrong paths and skips signatures | Check first, quote, call the right script, use the real directories and link package signatures |
| QubesOS/qubes-intel-microcode | `%post` rebuilds only one initramfs and fails on images that are not kernels, a commented `ucode=scan` counts, and `~` backup files can be packaged | Rebuild the initramfs of every installed kernel, ignore the comment, drop backup files |
| QubesOS/qubes-plymouth | An incomplete CSI sequence loops for ever, `String.Length` dereferences null on a non-string, and an unused copy of the CSI patch is shipped | Stop on the incomplete sequence, return null, remove the copy |
| QubesOS/qubes-xorg-x11-drv-amdgpu | Patch 0004 compares an `RRCrtcPtr` with an `xf86CrtcPtr`, and the spec skips `autoreconf` although a patch changes `configure.ac` | Compare the same type and run `autoreconf` |
| QubesOS/qubes-artwork | The qubes-dark Plymouth theme keeps the typed password after unlock and shows it again on a keypress | Forget the password after unlock |
| QubesOS/qubes-linux-firmware | The subpackages for early boot firmware do not rebuild the initramfs when they change | Add the rebuild scriptlets |
| QubesOS/qubes-libsolv | The patch for the home directory rpmdb has a flag that is never read, a doubled root prefix and a leaked path | Use the home directory rpmdb when it is asked for |
| QubesOS/qubes-zlib | The spec builds `minizip` with zlib 1.2.13 whether or not it is wanted | Build `minizip-compat` only on request |

## Left out on purpose

- **QubesOS/qubes-builder-github.** The mail templates and the Travis file are not touched, and the `notify-issues` script keeps its structure.
- **QubesOS/qubes-libsolv.** The patch is fixed in the Debian packaging only. The RPM build uses the sources as they are.
- **QubesOS/qubes-system76-firmware.** The repository is a fork of the upstream tool and has no Qubes packaging, so no package or service changes were made.
- **Repositories with no finding.** Six more repositories were read and need no change: qubes-alsa-sof-firmware, qubes-grubby-dummy, qubes-libcomps, qubes-pytest, qubes-python-pytest-asyncio and qubes-python-quamash.

## Things to know before sending

- **Overlaps.** The patches of each repository apply in order on its base commit, as \`verify.sh\` checks with \`git am\`. Open pull requests were not searched for this bundle.
- **Behaviour changes.** The webhook service now refuses to start without a secret, so a site has to set `webhook_secret`. A signed command with more than one signer fingerprint is refused. A template upload for a dist that the key does not allow is refused.
- **Not tested on a live system.** Nothing ran in a Qubes OS installation, a real build service, on a USB token, on firmware hardware or on a boot screen. The checks use stand-ins for GitHub, GnuPG output, qrexec, D-Bus, Plymouth and the device files.
- **Source of ecflash.** GitHub no longer serves one Rust dependency of qubes-system76-firmware, so `harnesses/` keeps the 13 KB source of the commit that the lock file names, with its license files.
- **Trailers.** No commit has a `Signed-off-by` or `Co-authored-by` line.
- **Failing tests on the base.** The `before` runs of `verify.sh` fail on purpose. For qubes-system76-firmware the tests of the second fix do not compile on the base, because the check they call does not exist yet.

## How it was checked

`verify.sh` makes a shared clone per repository in a scratch directory, applies the patches, compares each resulting tree with `trees.json` and runs the checks. Each "before" run has to fail and each "after" run has to pass. `verification.log` is the output of a full run. `style-check.log` has the mechanical checks of the commit messages, the shapes and this page, with no failures.

```
REPOS_ROOT=/path/to/checkouts ./verify.sh
```

The header of the script lists the tools and the variables it reads.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Neon and Gemini 4 Carbon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Review of the patches, tests, harnesses, shapes and this page by another model family | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini models found the bugs, Claude Sonnet 5.5 wrote the fixes and checks, Gemini 4 Carbon reviewed them.
