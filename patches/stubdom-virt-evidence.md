# Stubdomain and virtualization patches: first-pass test evidence

The three first-pass patches cover the libvirt patch queue in `qubes-core-libvirt`, the kernel packaging in `qubes-linux-kernel`, and the Linux stubdomain that runs QEMU for HVM qubes in `qubes-vmm-xen-stubdom-linux`. They were tested on source trees and in harnesses on the lab host. Nothing was built into a full package or run on a Qubes system.

## Patch status

| Patch | State |
|---|---|
| [`qubes-linux-kernel.patch`](qubes-linux-kernel.patch) | Repaired in the second review pass on 30 November 2026. The first netback fix could make an interrupt thread loop forever, and the privcmd change was dropped because Qubes kernels don't build that code ([second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-linux-kernel/summary.md)). |
| [`qubes-vmm-xen-stubdom-linux.patch`](qubes-vmm-xen-stubdom-linux.patch) | Only the author line in an embedded patch header changed ([authorship](../verification/adversarial-review/second-pass/patch-evidence/authorship/summary.md)). |
| [`qubes-core-libvirt.patch`](qubes-core-libvirt.patch) | Neither changed nor retested in the second pass. It still applied to upstream with `git am` on 30 November 2026 ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)). |

This page covers only the F2 and F9 changes of `qubes-linux-kernel.patch`. Its netback and privcmd changes, which the second pass repaired and dropped, are described in [WITHDRAWN.md](WITHDRAWN.md).

None of these fixes is among the pull requests listed in [docs/submissions.md](../docs/submissions.md) on 18 December 2026.

## What was tested

All work ran on the lab host. The toolchain was gcc 13.3.0, glib 2.80.0, pytest 7.4.4, Python 3.12, busybox sh, bash and cppcheck. The findings are from the first-pass [source report](../audit/phase2/stubdom-virt.md).

Each fix is a commit on the branch `fix/security-hardening`, on `main`:

- qubes-core-libvirt: commit `4b62febb201645bead6aba650db01cf2a364c1ee` on base `7f44946`, exported as `patches/qubes-core-libvirt.patch` (14758 B)
- qubes-linux-kernel: commit `34b633a0809383889ed457f6be003cc9f2aef199` on base `74975ed`, exported as `patches/qubes-linux-kernel.patch` (13784 B)
- qubes-vmm-xen-stubdom-linux: commit `a022088a0468e67723fdd7c621882576b093a3d7` on base `33cfacf`, exported as `patches/qubes-vmm-xen-stubdom-linux.patch` (26418 B)

Each repository ends with an empty `git status --porcelain`, and each exported patch passes `git apply --check` on a fresh worktree of `main`. A secret regex scan of the three patches (Amazon Web Services keys, private keys, GitHub and Slack tokens, `password=` and `secret=`) found nothing.

The baseline ran the committed tests copied into a `git worktree` of unmodified `main`.

## qubes-core-libvirt

- F1, in `0003-libxl-Stubdom-emulator-type.patch`: `<emulator type>` is parsed into an `int`. On `< 0` the code reports `VIR_ERR_CONFIG_UNSUPPORTED` while `tmp` is still valid, then does `return NULL`. Otherwise `tmp` is released with `g_clear_pointer(&tmp, g_free)`. The hunk header is updated to `+20241,20`, with the later hunk offsets and the diffstat to match. The context line of 0011 changes from `}` to `g_clear_pointer(&tmp, g_free);`, and its header from `-20291` to `-20294`.
- F4, in `0009-...qubes-graphic-device.patch`: `domain` and `log_level` are now written to `&attrBuf`.

The test is `tests/test_patch_logic.py` (pytest). It takes the added C lines out of 0003 and 0009, compiles them against stubs with `gcc -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all`, and runs them. It also checks the line counts of the unified-diff hunks of all 20 patches.

| Run | Result |
|---|---|
| Pre-fix (main) | **2 failed**, 20 passed. F1: `AddressSanitizer: attempting double-free` (g_autofree frees `tmp` a second time). F4: attributes not inside the element. |
| Post-fix | **22 passed** |

A check on the real source used `libvirt-12.8.0.tar.xz` from download.libvirt.org and applied all 20 spec patches in order. `git apply` gave GIT_APPLY_OK, and `patch -p1 --fuzz=0` gave PATCH_FUZZ0_OK. The two trees were identical (TREES_IDENTICAL), and `domain_conf.c:20292-20303` and `:28347-28353` contain the fixed code.

## qubes-linux-kernel

- F2, in `xen-pciback-pm-suspend.patch`: `if (!dev_data) return 0;` is added after `pci_save_state(pci_dev);`. The hunk headers and the diffstat are updated (+3 lines).
- F9, in `kernel-updater.py`: `requests.get(..., timeout=30)`, the branch filter `rel == v or rel.startswith(v + '.')`, and `latest_upstream` stays `None` when no release matches.

The tests are `tests/test_kernel_updater.py`, with a canned `releases.json` and `requests.get` monkeypatched, and `tests/test_pciback_pm_suspend.py`. The second compiles `xen_pcibk_suspend_noirq()` straight from the patch against kernel stubs under ASan and UBSan, and checks the hunk counts of all 13 patches.

| Run | Result |
|---|---|
| Pre-fix (main) | **6 failed**, 14 passed: `assert None == 30` (no timeout); `'6.18.3' == '6.1.158'` and `'6.10.2' == '6.1'` (prefix match); 2x `IndexError: list index out of range`; UBSan `member access within null pointer of type 'struct xen_pcibk_dev_data'` |
| Post-fix | **20 passed** |

A check on the real source used `linux-7.3.5.tar.xz` from cdn.kernel.org. All 13 `PatchN` entries of `kernel.spec.in` apply in order with `patch -p1 --fuzz=0` (KERNEL_PATCHES_APPLIED=13 FUZZ0_OK). With `x86_64_defconfig` plus `XEN_PCIDEV_BACKEND=y` and `PM_SLEEP=y`, `make W=1 drivers/xen/xen-pciback/` exits 0, and `pci_stub.o` builds with no warnings or errors reported for pci_stub.

## qubes-vmm-xen-stubdom-linux

- F3, in the `data_loop` of `helpers/vchan-socket-proxy.c`: the code exits on `ret < 0` unless errno is EAGAIN or EINTR. Those two retry in the next `select()` round, and the vchan ring is still drained in the same iteration. Both logging and `insiz += ret` require `ret > 0`. The cppcheck warnings about `%zd` at lines 163 and 198 are fixed with `%zu`.
- F7: the optstring is `"m:vs:r:"`. `--reconnect-marker` is checked with `endptr` (non-empty and fully consumed), `errno` and the range 0..255 before it is narrowed to int. A new `parse_fd()` rejects empty, negative, overflowing and `>= FD_SETSIZE` descriptors in `connect_socket()` and `listen_socket()`. `ctrl->blocking = 0` is set after `libxenvchan_client_init()` and `libxenvchan_server_init()`.
- F8, in `rootfs/init`: each dm-argv key is read into its own positional parameter, and a failing `xenstore-list` or `xenstore-read` still aborts under `set -e`. QEMU is started with `"$@"`. The rewrites of the restore fd, the `hda-duplex` audiodev and `-qubes-audio:` and `-qubes-net:` are done per argument. `dm_args` is kept only for the existing option detection by lines.

The tests run with `make -C tests check`:

- `test-vchan-socket-proxy.c` includes the proxy source, uses stub Xen headers, and is built with `-Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all -Wl,--wrap=read`. It covers EAGAIN injection into `data_loop`, the table of fd checks, the `blocking` init of the client, and an 11-row table of options and exit codes for `main`.
- `sh -n rootfs/init`.
- `test-init-dm-argv.sh` runs the dm-argv collection and the QEMU start fragments of `rootfs/init` with fake `xenstore-list`, `xenstore-read` and `qemu`, under busybox sh and bash.

Results:

- Pre-fix (main), proxy harness: **FAIL**: `libxenvchan_write(size=18446744073709551615) with insiz=-1` (EAGAIN drives insiz to -1); `listen_socket("") == -1` fails (empty path became fd 0); `ctrl->blocking == 0` fails; `-r 1` rejected (exit 1); `--reconnect-marker=abc` and `=4294967297` accepted (exit 43); no-marker server leaves `blocking` set (43)
- Pre-fix (main), init test: **4/4 FAIL**: the empty argument is dropped and `line1\nline2` is split, in both busybox sh and bash
- Pre-fix cppcheck: 4x `invalidPrintfArgType_sint` (%zd with size_t) at 163/198
- Post-fix: **18/18 PASS** (14 proxy, 4 init), `sh -n` OK, `make check` exit 0, cppcheck `--enable=warning,portability` silent

## Not covered, and follow-ups

- Two hardening suggestions remain out of scope: rejecting a missing qubes graphics `domain` at parse time (F4), and dropping empty `g_strsplit` tokens in `libxl_conf.c` of libvirt (the libvirt side of F8). The new `"$@"` framing passes the empty tokens that libvirt produces to QEMU faithfully, so that libvirt cleanup is now the remaining half of F8.
- There was no full build of libvirt, QEMU or the stubdomain, and no live run on the Qubes 4.3.2 VM. The changes cover build-time patch queues and the stubdomain rootfs.
- Nothing was pushed.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
