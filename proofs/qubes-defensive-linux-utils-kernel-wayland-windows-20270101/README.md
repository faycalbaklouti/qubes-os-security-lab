# Nine small fixes in the Qubes Linux utils, kernel packaging, Wayland GUI agent and Windows agents, each with a before and after check

Each fix below fails its check on the current upstream code and passes once its patch is applied. The patches are plain `git am` patches, so anyone can re-run them. No branch changes more than 10 lines.

| Repository | What was wrong | Fix |
|---|---|---|
| qubes-linux-utils | If reading the partition table failed, `gptfix` printed an error but exited with status 0. The dracut simple init takes that as a fixed table and waits for `/dev/xvda1` forever, instead of stopping with "Fatal error reading partition table". | It exits with the I/O error status, as the reads next to it do. |
| qubes-linux-utils | `qubes-dmroot-udev` reloaded its new rule with `/sys/block/xvda3`. A partition has no entry directly under `/sys/block`, so the command failed unnoticed. The running udev got no change event and applied the new rule only at the next event. | The command names the path under `/sys/class/block`. |
| qubes-linux-utils | `gptfix` accepted a GPT header that named another sector as its own, and a partition that ends before it starts. The second one later tripped an `assert()` while the new table was built. | Both are rejected, so `gptfix` falls back to the other copy of the table. |
| qubes-linux-kernel | For the `stable-6.1` branch, `kernel-updater.py` kept every release that starts with `6.1`, including 6.12 and 6.18. It reported an update to another series. | It matches the branch version itself or the branch version followed by a dot. |
| qubes-gui-agent-wayland | Pasting an empty clipboard made the compositor call `write()` with no bytes. The call returned 0 and an `assert()` aborted the compositor. | The transfer ends at once when nothing is left to write. |
| qubes-gui-agent-wayland | When an X11 client cleared its transient parent, the compositor read `parent->data` before it tested the parent for NULL. | The read moved inside the test. |
| qubes-core-agent-windows | `qopen-in-vm.exe` never sets an error callback, but `FcReportError()` called it anyway. Every error it reported crashed the program before the message box appeared. | The callback is called only if one is set. |
| qubes-core-agent-windows | `clipboard-copy.exe` tested the result of `ConvertUTF16ToUTF8Static()` with `FAILED()`. The function returns a positive Win32 code, so a text that is too long or has an unpaired surrogate was copied as zero bytes and the call succeeded. | The result is compared with `ERROR_SUCCESS`, as in `clipboard-paste` and `file-sender`. |
| qubes-gui-agent-windows | `CaptureTeardown()` freed the shared framebuffer even when revoking its grants failed. The grants stay valid then, so the GUI domain could still map the freed pages after Windows reuses them. | The allocation is left in place in that case. |

## Commits

The commits come out the same on every machine, so `verify.sh` compares them with these hashes and with `trees.json`. The last column is the tree of the last commit.

| Repository | Base commit | Patch commits | `HEAD^{tree}` |
|---|---|---|---|
| qubes-linux-utils | `fc2391371f38e23cd996822fb6950a18a0a311db` | `f769a0b2f0087eb39e8b398ff2d330ccf16a9f5d`<br>`9b19073c4cbe47093d96de659ba24f89a617990c`<br>`7987c7ca656dce2da7c88593980ab1a2f4b1766b` | `504f5fea23534e602663f0a5e10856c9d45c18c7` |
| qubes-linux-kernel | `869282ab7274c7b4f04c313398fea806e10ec51a` | `1d480044ecfc5f6586e476c3240984d971126096` | `e159d9042a4e39c25bfeb8fa58529ab02edf411c` |
| qubes-gui-agent-wayland | `f1d8c106146e45b3fee1aeae6f934f1e077a1935` | `3a46f2890677a1c48dc2117b640b3703104adadc`<br>`f57e4fd388a3b0ef1dad5787f93560137ca0ecda` | `68e5bda40c1a3a4e0bb0bc9c3171b96fbf3e4967` |
| qubes-core-agent-windows | `02d51a15f681ffc9207e2c02d823126c672c105d` | `dddd648b30d9399e6dc7c59e53b1f20921c0ddae`<br>`abea9b1e3b3824f40786f4e8552c4b90f050e6cb` | `9b3c09832b67cea51743d6300b529dd55ea1481d` |
| qubes-gui-agent-windows | `e32cf3a072f760793d6d1440830a6216ca95faf8` | `efd92c663eedb299fc938b5fffa0fc641ff134c5` | `cec2b1c5f4c4fc31493d035bfae10e2527e0db3b` |

The audited branches, and the branch that carries the commits:

| Repository | Audited branch | Fix branch |
|---|---|---|
| qubes-linux-utils | `main` | `fix/security-hardening` |
| qubes-linux-kernel | `main` | `fix/security-hardening` |
| qubes-gui-agent-wayland | `for-review` | `fix/security-hardening` |
| qubes-core-agent-windows | `main` | `fix/security-hardening` |
| qubes-gui-agent-windows | `master` | `fix/security-hardening` |

The updater script is the same file on `main` and on the 6.12, 6.18 and 6.1 stable branches, so the patch applies to each.

## Run it

```
REPOS_DIR=/path/to/clones ./verify.sh
```

`REPOS_DIR` holds one clone per repository, named as in the table, with the base commits in their history. The script needs a C compiler, Python 3, GNU patch, and libwayland-server and zlib with their pkg-config files. Two checks need root. They use a private mount namespace with its own device directory, a loop device and sudo. For each repository the script does four things:

1. It clones the base commit and runs `harnesses/<repository>.sh`. Every `fix-*` case must fail and every `keep-*` case must pass.
2. It applies the patches to a copy of the base tree with GNU `patch --fuzz=0`.
3. It applies them with `git am`, with the committer date set to the author date, so that the commit hashes come out the same. It compares every commit and the tree with `trees.json` and checks each commit for whitespace errors. Both ways must give the same files.
4. It runs the checks again. Every case must pass.

A passing run ends `verification.log` with `ALL CHECKS PASSED`. The script exits with status 2 and stops if a check does not build or start, for example because a library is missing. Such a run says nothing about the patches. The log in this folder comes from one run: 23 cases, each failing or passing as listed for its phase.

## What each check runs

| Repository | What the check runs | What is replaced |
|---|---|---|
| qubes-linux-utils | The real `gptfixer/gpt.c`, compiled with AddressSanitizer and UndefinedBehaviorSanitizer and included into the check program, so it calls `read_and_check_gpt()` on disk images it builds in regular files. The real `udev/qubes-dmroot-udev`, run with `bash` in a private mount namespace that has an `xvda3` block device node. The repository's own `gptfixer/test.sh`, on loop devices of this kernel. | One `pread64()` call fails with `EIO` in one case. `udevadm` and `systemctl` record their arguments. `gptfix` itself is not started, because it accepts only block devices. The udev check shows the command line, not its effect on a running `udevd`. |
| qubes-linux-kernel | The real `kernel-updater.py`, loaded as a module. | `requests.get()` returns a fixed `releases.json`. No kernel is built. |
| qubes-gui-agent-wayland | The real `cbits/qubes_data_source.c` with the real libwayland event loop. `qubes_xwayland_surface_set_parent()`, copied out of `cbits/qubes_xwayland.c` by `extract_function.py` without change. | The wlroots headers are small stand-ins in `harnesses/qubes-gui-agent-wayland/shim/`. The xwayland function uses stand-in types. The compositor is not started. |
| qubes-core-agent-windows | The real `filecopy-error.c` and `clipboard-copy.c`, compiled on Linux with gcc. | The Windows headers are stand-ins in `harnesses/win32-shim/`. `WCHAR` is 4 bytes wide there. The clipboard, the UTF-8 conversion (which follows the real function's return values) and the output file are stand-in functions. |
| qubes-gui-agent-windows | `CaptureTeardown()`, copied out of `gui-agent/capture.c` by `extract_function.py` without change, with the real `capture.h`. | The Direct3D, DXGI and Xen headers are stand-ins. The grant revocation and the release of the framebuffer record what was asked. |

## Not tested

None of this ran in a Qubes OS dom0, a Linux qube or a Windows qube. The Windows sources were built with gcc on Linux against stand-in headers. MSVC, the EWDK and the `/W4 /WX` flags never saw them. A compiler warning or a Windows behaviour that the stand-ins hide would not show. The Wayland code ran without wlroots, a GUI daemon or a Xen vchan. The kernel updater never contacted kernel.org. No Linux kernel or package was built, and the repositories' packaging was not exercised.

The `gptfix` check reads images from regular files and calls an internal function. The exit status that the initramfs scripts see depends on `main()`, which this check does not run.

Each changed file is small, so the repositories' other tests were not run apart from `gptfixer/test.sh`. No test files are added to the repositories: the checks here are the proof, and a maintainer who wants one of them as a repository test can ask for it.

## Left alone

These findings from the same audit are not fixed here, because each needs a build or a test that this host cannot run, or a decision that belongs to the maintainers.

- `u2mfn.c` frees its page with `__free_page()` on a kernel address and walks page tables without the mmap lock. The file exists only in the `release4.0` branch of qubes-linux-utils that the 6.12 and 6.18 kernel packages still build. It is not loaded by default, and dropping it from those packages is the maintainers' call.
- The Xen block and network backend crash fix in `stable-6.12` lacks two changes that `stable-6.18` has. Porting them needs a kernel build.
- Three Windows agent bugs need a Windows qube to reproduce. One is a race in the process wrapper between the child's output threads and its cleanup. Another is unchecked message lengths in the agent service. The third is an over-read in the icon program.
- The Wayland agent has four more problems. Window ids go stale after a reconnect. The grant allocation is four bytes short for one page. The keymap offset is off by eight. The clipboard pipe can block. They need a running compositor.
- `wait-for-logon.exe`, `file-receiver` and the GUI agent's resolution and pointer code have smaller problems that are not fixed here.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the issues, and review | Gemini 4 Neon |
| Patches, checks, `verify.sh` and this page | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Gemini 4 Neon found the issues and reviewed the work, and Claude Sonnet 5.5 wrote the patches, checks and this page, without hand checks.
