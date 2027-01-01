# Fixes for the stubdomain, Xen and libvirt patch queues

This bundle fixes seven error-path defects in the downstream code that starts and manages HVM qubes on Qubes OS 4.3. They are a string used after free, locks that stay held, a stubdomain that stays paused or waits forever, a NULL pointer read, a VBIOS copy that returns zeroes and a non-reentrant string splitter. None of them crosses a security boundary. The patches stay in our tracker and nothing was sent anywhere.

Where the defect is in a downstream `.patch` file, the file is edited in place, because it holds the code. The hunk headers and the diffstat are regenerated. One later libvirt patch changes a single context line to follow.

## The seven fixes

| Repository | Where | What was wrong | What changes |
|---|---|---|---|
| `qubes-core-libvirt` | patch 0003 (emulator type) | An unknown emulator type was printed after its string was freed, and a later parse error freed the same pointer again. The check for a negative type was also dead code, because GCC makes the enum unsigned. | Report the error first and return NULL. Test the parsed value in an `int`, not the enum field. Clear the pointer with `VIR_FREE()`. |
| `qubes-core-libvirt` | patch 0006 (pause stubdomain) | A failed guest pause left the stubdomain paused. A failed stubdomain resume left a running guest that libvirt listed as paused. The stubdomain state query used an uninitialized `libxl_dominfo` and leaked its label. | Unpause the stubdomain again after a failed guest pause. Resume the stubdomain before the guest, and pause it again if the guest then fails to resume. Initialize and dispose the `libxl_dominfo`. |
| `qubes-vmm-xen` | patch 0606 (device removal) | A failed xenstore read of the backend path gave `NULL` to `GCSPRINTF()` and `sscanf()`, which crashes the toolstack. The early error exit also freed an uninitialized `libxl_dominfo`. | Initialize the dominfo first, return `ERROR_FAIL` for a missing path, and only then build the state and online paths. |
| `qubes-vmm-xen` | patch 1200 (MFN hypercall) | The handler kept the domain RCU lock on an oversized request and on a failed allocation, and the p2m lock when a pfn had no MFN. Only dom0 can call it. | Check the size before taking the domain and unlock on every error path. |
| `qubes-vmm-xen` | patch 1014 (PV passthrough) | The kernel command line check used `strtok()`, whose position is shared by all threads, and a plain static flag for its cached answer. It also opened `/proc/cmdline` before it used the cache and leaked the file on every cached call. The libvirt libxl driver calls libxl from many threads. | Use `strtok_r()`, read and write the cache with atomic operations, and open the file only when nothing is cached. |
| `qubes-vmm-xen-stubdom-linux` | QEMU patch 0017 (legacy VBIOS) | The copy mapped anonymous memory and ignored `/dev/mem`, so the guest got 128 KiB of zeroes instead of the host VBIOS. | Drop `MAP_ANONYMOUS`. |
| `qubes-vmm-xen-stubdom-linux` | `rootfs/init` | When QEMU exited before it created its QMP socket, init waited for the socket forever and the stubdomain hung without a message. | Check on each pass that QEMU still runs. With `set -e` the failed check ends init. |

Each commit is one defect. The commits change 2 to 29 lines of code each, 103 in total, plus 50 lines of hunk headers and diffstat that the edited patch files need. The largest is libvirt patch 0006, which moves one block and adds two rollbacks and the `libxl_dominfo` handling. The Xen and stubdomain commits are separate because the repositories are.

## What was run

`verify.sh` applies the patches with `git am` to clean clones of the three base commits and refuses whitespace errors. It compares the commit and tree hashes with `trees.json` and runs `git diff --check`. It checks the hunk counts and the context of every edited patch file, including the GNU patch rule that a hunk needs as many context lines after its changes as before them. With the libvirt 10.5.0 and Xen 4.19.6 tarballs it applies the whole libvirt and Xen patch queues with GNU patch and no fuzz. It also compiles `domain_conf.c` with the libvirt queue and looks for the unknown emulator type error in the object file. It parses the init script. Then it builds seven harnesses and runs 37 scenarios. A harness that does not compile stops the script with status 2. Eighteen scenarios pass before and after the fix. Nineteen fail on the base tree and pass on the fixed tree. The shipped `verification.log` was made with both tarballs.

The harnesses do not build Xen, libvirt or QEMU. Each C harness takes the new-file side of an edited patch, which is its context lines and its added lines. It compiles that code with ASan and UBSan against a small model of the functions the code calls. The fragments come from the patch files of the tree under test, so the base tree gives the failing run. The emulator type harness declares the unsigned enum that GCC makes of the real one. The pause and device removal harnesses poison the domain info structure, so it is only valid after its init call. The string formatting model in the device removal harness stops the run on a NULL argument. The shell harness runs the real wait loop of the init script in dash, bash and BusyBox sh. Its QEMU stand-in either exits at once or creates the socket late. The only use of time is the limit that cuts off a wait that never ends.

The evidence is models of the changed code, patch application with GNU patch and git on the real libvirt and Xen sources, and one real compile of `domain_conf.c`. Nobody booted Xen, dom0, a stubdomain, the libvirt daemon or a qube. The Xen hunks, the QEMU hunk and the libvirt libxl driver were not compiled against their real sources. The atomic operations in patch 1014 are not race tested.

The unfixed suspend hunk of libvirt patch 0006 ends its context inside an error report. For the base run, `cases.sh` adds the three unchanged libvirt lines that follow. The two hunks of the Xen removal function leave out `libxl_dominfo info;` or `int rc = 0;`, depending on the tree, so the harness declares both.

## Not done

No person has read the patches, so they are not ready to send. libvirt declines patches that derive from AI generated content, so the two libvirt fixes would need a human author.

I left out these findings:

- The `vchan-socket-proxy` busy loop and the `-r` option. The dom0 copy needs the same change.
- The `libxenvchan_close()` fix in patch 0602, which an open pull request covers.
- Patch 1017, which overlaps an open report and pull request.
- Patch 0612, which needs its own change.
- The opt-in `mwait-idle-acpi` patch.

## Hashes

### `qubes-core-libvirt`

| Item | SHA |
|---|---|
| Base (`release4.3`) | `6075db6be6e742790b767891ac7233937d904a87` |
| Commit 1: Fix use after free in the emulator type patch | `ce79991861ff2d2742b0f43bed61f59f210522bb` |
| Commit 2: Keep the guest and stubdomain pause state in step | `592bf80c239c67040867010ef352704332ebe5c1` |
| `HEAD^{tree}` | `5e9969aead3ca099970a6860689782d03710f176` |

### `qubes-vmm-xen`

| Item | SHA |
|---|---|
| Base (`release4.3`) | `bc267922e79e60d5e75827c02862807404a43011` |
| Commit 1: Fail device removal when the backend path is unreadable | `5f88178de11d673b5d50de4248c22f1f9aac545f` |
| Commit 2: Release locks on the error paths of the MFN hypercall | `ad468e3dacdea958f69d36dac23157e916414b21` |
| Commit 3: Make the insecure PV passthrough check safe for threads | `11799b5927df91e3ecc90b4c1f44247706971011` |
| `HEAD^{tree}` | `3d44d3a46a39e4d67ace3ea5cde318a8610396b1` |

### `qubes-vmm-xen-stubdom-linux`

| Item | SHA |
|---|---|
| Base (`release4.3`) | `45b6b8687b080947b2643910c5897ad3d95ddc50` |
| Commit 1: Map the legacy VBIOS from /dev/mem, not anonymous memory | `d26a29fdec715882021c6c8e56f4f0af1c5e435a` |
| Commit 2: rootfs: stop waiting for QMP when QEMU has died | `188e6e7a3a35682c53b1d24dab12b5a785f4939f` |
| `HEAD^{tree}` | `071518de5ddc4d8a98a077b1c6e5b1d4a6ef33fb` |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the defects | Gemini 4 Neon |
| Review of the bundle, four rounds | Gemini 4 Neon |
| Patches, harnesses and this page | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, harnesses and this page, Gemini 4 Neon found the defects and reviewed the work in four rounds, and nothing was checked by hand.
