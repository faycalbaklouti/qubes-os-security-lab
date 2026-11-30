# Stubdom / virt fixes: verification evidence

> **Second review pass (30 November 2026):** this file describes the first-pass versions. `qubes-linux-kernel.patch` was repaired: the first netback fix could make an interrupt thread loop forever, and the privcmd change was dropped because Qubes kernels do not build that code ([second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-linux-kernel/summary.md)). `qubes-vmm-xen-stubdom-linux.patch` has the same code, with the author line of an embedded patch header corrected ([authorship](../verification/adversarial-review/second-pass/patch-evidence/authorship/summary.md)). `qubes-core-libvirt.patch` is unchanged in the second pass and was not re-tested in it; it still applies to current upstream with `git am` ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)).

Source report: `/srv/qubes-lab/reports/phase2/stubdom-virt.md`. All work ran on <redacted-ip> under `/srv/qubes-lab/`.
Toolchain: gcc 13.3.0, glib 2.80.0, pytest 7.4.4, Python 3.12, busybox sh, bash, cppcheck.

## Commits (branch `fix/security-hardening`, base `main`)

| Repo | Base (main) | Fix commit | Exported patch |
|---|---|---|---|
| qubes-core-libvirt | 7f44946 | 4b62febb201645bead6aba650db01cf2a364c1ee | patches/qubes-core-libvirt.patch (14758 B) |
| qubes-linux-kernel | 74975ed | 34b633a0809383889ed457f6be003cc9f2aef199 | patches/qubes-linux-kernel.patch (13784 B) |
| qubes-vmm-xen-stubdom-linux | 33cfacf | a022088a0468e67723fdd7c621882576b093a3d7 | patches/qubes-vmm-xen-stubdom-linux.patch (26418 B) |

Each repo ends with `git status --porcelain` empty. Each exported patch passes `git apply --check` on a fresh `main` worktree. A secret regex scan (AWS keys, private keys, GitHub/Slack tokens, password=/secret=) over the three patches found nothing.

How pre-fix runs were done: the committed tests were copied into a `git worktree` of unmodified `main` and run there.

## qubes-core-libvirt

Fixes:
- **F1** (`0003-libxl-Stubdom-emulator-type.patch`): `<emulator type>` is parsed into an `int`. On `< 0` the code reports `VIR_ERR_CONFIG_UNSUPPORTED` while `tmp` is still valid, then does `return NULL`. Otherwise `tmp` is released with `g_clear_pointer(&tmp, g_free)`.
  - Hunk header updated to `+20241,20`, with later hunk offsets and diffstat to match.
  - 0011's context line changed from `}` to `g_clear_pointer(&tmp, g_free);`, and its header from `-20291` to `-20294`.
- **F4** (`0009-...qubes-graphic-device.patch`): `domain` and `log_level` are now written to `&attrBuf`.

Test: `tests/test_patch_logic.py` (pytest). It takes the added C lines out of 0003 and 0009, compiles them against stubs with `gcc -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all`, and runs them. It also validates unified-diff hunk line counts of all 20 patches.

| Run | Result |
|---|---|
| Pre-fix (main) | **2 failed**, 20 passed. F1: `AddressSanitizer: attempting double-free` (g_autofree frees `tmp` a second time). F4: attributes not inside the element. |
| Post-fix | **22 passed** |

Real-source check with libvirt-12.8.0.tar.xz (download.libvirt.org), applying all 20 spec patches in order:
- `git apply`: GIT_APPLY_OK
- `patch -p1 --fuzz=0`: PATCH_FUZZ0_OK
- The two resulting trees are identical (TREES_IDENTICAL).
- `domain_conf.c:20292-20303` and `:28347-28353` contain the fixed code.

## qubes-linux-kernel

Fixes:
- **F2** (`xen-pciback-pm-suspend.patch`): `if (!dev_data) return 0;` added after `pci_save_state(pci_dev);`. Hunk headers and diffstat updated (+3 lines).
- **F9** (`kernel-updater.py`):
  - `requests.get(..., timeout=30)`
  - branch filter `rel == v or rel.startswith(v + '.')`
  - `latest_upstream` stays `None` when no release matches

Tests:
- `tests/test_kernel_updater.py`: canned `releases.json`, with `requests.get` monkeypatched.
- `tests/test_pciback_pm_suspend.py`: compiles `xen_pcibk_suspend_noirq()` straight from the patch against kernel stubs under ASan/UBSan, and checks hunk counts of all 13 patches.

| Run | Result |
|---|---|
| Pre-fix (main) | **6 failed**, 14 passed: `assert None == 30` (no timeout); `'6.18.3' == '6.1.158'` and `'6.10.2' == '6.1'` (prefix match); 2x `IndexError: list index out of range`; UBSan `member access within null pointer of type 'struct xen_pcibk_dev_data'` |
| Post-fix | **20 passed** |

Real-source check with linux-7.3.5.tar.xz (cdn.kernel.org):
- All 13 `PatchN` entries of `kernel.spec.in` apply in order with `patch -p1 --fuzz=0` (KERNEL_PATCHES_APPLIED=13 FUZZ0_OK).
- With `x86_64_defconfig` + `XEN_PCIDEV_BACKEND=y` + `PM_SLEEP=y`, `make W=1 drivers/xen/xen-pciback/` exits 0. `pci_stub.o` builds with no warnings or errors reported for pci_stub.

## qubes-vmm-xen-stubdom-linux

Fixes:
- **F3** (`helpers/vchan-socket-proxy.c`, `data_loop`): the code exits on `ret < 0` unless errno is EAGAIN or EINTR. Those retry in the next `select()` round, and the vchan ring is still drained in the same iteration. Logging happens only when `ret > 0`, and `insiz += ret` only when `ret > 0`. The cppcheck `%zd` warnings at lines 163 and 198 are fixed with `%zu`.
- **F7**:
  - `"m:vs:r:"` optstring
  - `--reconnect-marker` is checked with `endptr` (non-empty, fully consumed), `errno`, and the 0..255 range before it is narrowed to int
  - new `parse_fd()` rejects empty, negative, overflowing and `>= FD_SETSIZE` descriptors in `connect_socket()` and `listen_socket()`
  - `ctrl->blocking = 0` after `libxenvchan_client_init()` and `libxenvchan_server_init()`
- **F8** (`rootfs/init`):
  - Each dm-argv key is read into its own positional parameter. A failing `xenstore-list`/`xenstore-read` still aborts under `set -e`.
  - QEMU is started with `"$@"`.
  - The restore-fd, `hda-duplex` audiodev and `-qubes-audio:`/`-qubes-net:` rewrites are done per argument.
  - `dm_args` is kept only for the existing line-based option detection.

Tests (`make -C tests check`):
- **`test-vchan-socket-proxy.c`**: includes the proxy source, uses stub Xen headers, and is built with `-Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all -Wl,--wrap=read`. It covers:
  - EAGAIN injection into `data_loop`
  - the fd validation table
  - client `blocking` init
  - 11-row option/exit-code table for `main`
- **`sh -n rootfs/init`**
- **`test-init-dm-argv.sh`**: runs the dm-argv collection and the qemu-start fragments of `rootfs/init` with fake `xenstore-list`, `xenstore-read` and `qemu`, under busybox sh and bash.

| Run | Result |
|---|---|
| Pre-fix (main), proxy harness | **FAIL**: `libxenvchan_write(size=18446744073709551615) with insiz=-1` (EAGAIN drives insiz to -1); `listen_socket("") == -1` fails (empty path became fd 0); `ctrl->blocking == 0` fails; `-r 1` rejected (exit 1); `--reconnect-marker=abc` and `=4294967297` accepted (exit 43); no-marker server leaves `blocking` set (43) |
| Pre-fix (main), init test | **4/4 FAIL**: the empty argument is dropped and `line1\nline2` is split, in both busybox sh and bash |
| Pre-fix cppcheck | 4x `invalidPrintfArgType_sint` (%zd with size_t) at 163/198 |
| Post-fix | **18/18 PASS** (14 proxy, 4 init), `sh -n` OK, `make check` exit 0, cppcheck `--enable=warning,portability` silent |

## Not covered / follow-ups

- The report's suggested extra hardening was not part of this task and was not done: rejecting a missing qubes graphics `domain` at parse (F4), and dropping empty `g_strsplit` tokens in libvirt `libxl_conf.c` (F8 libvirt side). The new `"$@"` framing passes empty tokens produced by libvirt to QEMU faithfully, so that libvirt-side cleanup is now the remaining half of F8.
- No full libvirt/QEMU/stubdom build or live run on the Qubes 4.3.2 VM. These changes are in build-time patch queues and the stubdom rootfs, and were verified on source trees and harnesses as described above.
- Nothing was pushed.
