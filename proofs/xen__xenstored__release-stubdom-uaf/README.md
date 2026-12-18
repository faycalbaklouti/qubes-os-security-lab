# C xenstored: use-after-free after XS_RELEASE with a stubdomain, end-to-end test

Unpatched xenstored from the Xen staging branch hits a heap use-after-free WRITE when an HVM guest with a device-model stubdomain soft-resets and then writes to its xenstore ring. With the two RFC patches mailed on 12 Dec 2026, the same run completes and the guest keeps working. On a live Xen host with a Linux stubdomain, libxl itself issued XS_SET_TARGET, XS_RELEASE and XS_INTRODUCE.

The test confirms the mail's claims and shows one additional effect of bug 1: the guest's poweroff after the soft reset is never noticed (see [Extra finding](#extra-finding-not-in-the-sent-mail)).

This is a live test: a real Xen hypervisor and the real xenstored daemon, under ASan, in a nested KVM VM. It did not run on Qubes OS or without ASan.

[The RFC](https://lore.kernel.org/all/179706346248.2832069.3370258683460011985@proton.me/) (cover letter `<179706346248.2832069.3370258683460011985@proton.me>`) went to xen-devel with the Xen security team in Cc, and this page went to the same thread as a follow-up on 12 Dec at 11:00 UTC. By 18 Dec 2026 nobody had replied on xen-devel, and `staging` had no xenstored commit for it ([upstream status](../../advisories/UPSTREAM-STATUS.md), [advisory 26](../../advisories/02-outside-threat-model-worth-fixing/26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf.md)).

## Results

| Scenario | stock | both patches |
|---|---|---|
| `stubdom` | **UAF WRITE**, xenstored dies | SUCCESS |
| `write` | **UAF WRITE** | SUCCESS |
| `read-destroy` | **UAF READ** | no report |
| poweroff after the reset | never noticed | cleaned up |
| `control` | SUCCESS | SUCCESS |
| `lifecycle` | n/a | pass |

SUCCESS means `Test result: SUCCESS` with no ASan report. Tested separately with only the stand-in stub, both patches passed `write`. Patch 1 alone also gave no `read-destroy` report and cleaned the guest up after its poweroff. Patch 2 alone did neither.

- `stubdom` uses real libxl and a real stubdom: the guest writes a partial header, soft-resets and writes again. Stock hits a **heap-use-after-free WRITE** in `handle_input()` core.c:2178, on a buffer freed by `domain_conn_reset()` domain.c:1073, and xenstored dies. With both patches the guest reads `name` after the reset.
- `write` uses a scripted target and a real soft reset. Stock gets the same stacks. Each patch alone, and both, give SUCCESS with no ASan report.
- `read-destroy` writes no partial header, soft-resets, then runs `xl destroy guest` while the stand-in stub keeps reading. Stock and patch 2 alone hit a **heap-use-after-free READ** in `perm_allows_conn()` core.c:889, on a conn freed by `do_check_domain()` domain.c:724. Patch 1 alone and both give no ASan report.
- The guest powers off after the soft reset in `stubdom-nopartial`, `read-long` and `read-destroy`. On stock and with patch 2 alone, the poweroff is never noticed: the guest stays `---s--` (4+ min with the real stubdom, 3+ min scripted), and xl keeps "Waiting for domain ... to die". With patch 1 alone and with both, the guest is cleaned up within 30 s.
- `control` runs the same guest with no stub and no target.
- `lifecycle` creates a PV domain, does `xenstore-write`/`-read` of `/local/domain/N/data/e2e`, destroys it, checks that the path is gone, and creates and destroys it again. It passes with no ASan, and `/local/domain` lists only `0` afterwards.

On the first patched boot one xenstored process ran `stubdom`, `write`, `read`, `control` and `lifecycle` in a row (4 soft resets, 3 of them with a real or stand-in stub, plus all teardowns) without an ASan report (`raw/patched-asan-*`).

## Key verbatim output

Stock, real libxl + real stubdom (`raw/stock-asan-stubdom/`). The guest is d23, and the stubdoms are d24 then d25.

<details><summary>xenstored trace: INTRODUCE, SET_TARGET, RELEASE and the second INTRODUCE</summary>

```
io: IN ... 09:52:02 INTRODUCE (23 1044476 1 )
io: IN ... 09:52:02 INTRODUCE (24 2108973 1 )
io: IN ... 09:52:03 SET_TARGET (24 23 )
io: IN ... 09:52:17 RELEASE (23 )
io: IN ... 09:52:23 INTRODUCE (23 1044476 1 )
io: IN ... 09:52:24 INTRODUCE (25 2108973 1 )
io: IN ... 09:52:24 SET_TARGET (25 23 )
```

</details>

<details><summary>Guest console (<code>xl dmesg</code>): step 5 is the last line, step 6 never completes</summary>

```
(d23) XSTEST step2 partial header written: req_prod=29 req_cons=29
(d23) XSTEST step3 requesting SHUTDOWN_soft_reset
(d23) XSTEST step4 soft reset returned 0
(d23) XSTEST step5 ring after reset: req_prod=0 req_cons=0 port=1
```

</details>

`/var/log/xen/asan-xenstored.796`:

```
==796==ERROR: AddressSanitizer: heap-use-after-free on address 0x50e001167c2c ...
WRITE of size 4 at 0x50e001167c2c thread T0
    #0 ... in handle_input tools/xenstored/core.c:2178
0x50e001167c2c is located 108 bytes inside of 160-byte region [0x50e001167bc0,0x50e001167c60)
freed by thread T0 here:
    #1 ... in talloc_free tools/xenstored/talloc.c:599
    #2 ... in domain_conn_reset tools/xenstored/domain.c:1073
    #3 ... in do_introduce tools/xenstored/domain.c:1186
previously allocated by thread T0 here:
    #4 ... in new_buffer tools/xenstored/core.c:1012
    #5 ... in handle_input tools/xenstored/core.c:2172
```

Both patches, same scenario (`raw/patched-asan-stubdom/`):

```
io: IN ... 09:58:29 SET_TARGET (2 1 )
io: IN ... 09:59:48 RELEASE (1 )
io: IN ... 09:59:54 INTRODUCE (1 1044476 1 )
io: IN ... 09:59:57 SET_TARGET (3 1 )
(d1) XSTEST step5 ring after reset: req_prod=0 req_cons=0 port=1
(d1) XSTEST step6 read name after soft reset: xs-guest
(d1) Test result: SUCCESS
xenstored responds: yes
no ASan report
```

<details><summary>Stock, <code>read-destroy</code>: heap-use-after-free READ (<code>raw/stock-asan-read-destroy/asan-xenstored.705</code>)</summary>

```
==705==ERROR: AddressSanitizer: heap-use-after-free on address 0x512000022ba8 ...
READ of size 4 at 0x512000022ba8 thread T0
    #0 ... in perm_allows_conn tools/xenstored/core.c:889
    #5 ... in do_read tools/xenstored/core.c:1395
freed by thread T0 here:
    #2 ... in talloc_unlink tools/xenstored/talloc.c:352
    #3 ... in do_check_domain tools/xenstored/domain.c:724
previously allocated by thread T0 here:
    #4 ... in new_connection tools/xenstored/core.c:2248
    #6 ... in introduce_domain tools/xenstored/domain.c:1128
```

</details>

## Extra finding (not in the sent mail)

With stock xenstored (and with patch 2 alone), the guest's poweroff after the soft reset is never reported. `do_check_domain()` sets `domain->shutdown` when the guest shuts down for the soft reset. Because XS_RELEASE doesn't free the domain, XS_INTRODUCE reuses it and nothing clears the flag, so the later poweroff doesn't fire `@releaseDomain` and xl never cleans the guest up. It stays in shutdown state until an admin runs `xl destroy`.

Patch 1 fixes this too, because XS_RELEASE then frees the domain and XS_INTRODUCE creates a new one. It was seen with the real stubdom (`raw/stock-asan-stubdom-nopartial/run.log`, 38 samples over 4 min of `xs-guest(d9)[---s--]`) and with the stand-in (`raw/stock-asan-read-long/`, `raw/only2-asan-read-destroy/`).

## Environment

- Host: an m8i cloud KVM host (nested VMX). KSM was on in the host kernel (`host_ksm_run=1`) and off in the test VM's dom0 (`raw/ksm.txt`). No timing or memory-accounting claim depends on it.
- Test VM: QEMU/KVM q35, 4 vCPU, 8 GiB, Ubuntu 24.04.5 cloud image.
- Hypervisor: Xen 4.23-unstable built from xen.git `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`, `debug=y`, gcc 13.3.0. Command line: `dom0_mem=3072M,max:3072M dom0_max_vcpus=2 ... loglvl=all guest_loglvl=all`.
- dom0 kernel: Linux 6.8.0-147-generic (Ubuntu), PV dom0.
- Toolstack: xl/libxl from the same tree (`make dist-tools`), qemu-xen 9.1.0 (`0edeb44c093b`) as dom0 QEMU.
- xenstored: `tools/xenstored` built with `-fsanitize=address -fno-omit-frame-pointer -O1`, in four variants: stock, stock + patch 1, stock + patch 2, stock + both (sha256 in `raw/sha256sums.txt`). It was started by the normal `xenstored.service`/`launch-xenstore` via `XENSTORED=` in `/etc/default/xencommons`, with `-T` trace on, one variant per boot.
- Stubdomain: the Linux stubdomain kernel + rootfs from Qubes `xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64.rpm` (QEMU 9.0.2 inside), used by upstream libxl via `device_model_stubdomain_override=1`.
- Guests: XTF (`xtf.git` `453490df6f65`) test kernels written for this test (`test-kit/xtf-tests/`).
- Patches under test: `patches-under-test/0001-*.patch`, `0002-*.patch` (exactly as mailed).

## Guest behaviour (`test-kit/xtf-tests/xs-softreset-main.c`)

The HVM XTF guest (1) reads `name` over xenstore, (2) writes only the first 8 of 16 header bytes of an XS_READ request to its ring and waits until xenstored has consumed them, (3) calls `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`, (4) after the hypercall returns, picks up the store event channel again and (5) sends a normal XS_READ `name`. The `nopartial` build skips step 2.

## What was real and what was scripted

- `stubdom` and `stubdom-nopartial`: real libxl sends XS_SET_TARGET when it creates the stubdom, and the soft reset is real libxl (`xl` `on_soft_reset="soft-reset"`). The stub domain is a real Linux stubdom running QEMU, destroyed and recreated by libxl.
- `write`, `read`, `read-long` and `read-destroy`: XS_SET_TARGET is scripted, because `test-kit/settarget.c` calls `xs_set_target(stub, guest)` after `xl create -p` and before `xl unpause`. The soft reset (XS_RELEASE and XS_INTRODUCE) is real libxl. The stub is a stand-in: a PV XTF domain (`xs-stub`) that issues XS_READ every few seconds. libxl does not know about it, so it stays alive across the soft reset.
- `control`: the same guest with no stub and no target (`test-kit/run.sh` only runs `xl create guest.cfg`), with the real soft reset.

Lab workarounds were needed to run upstream libxl with the Qubes stubdom binary. They are not part of the tested patches, and they don't touch xenstored or the soft-reset xenstore sequence (diffs in `lab-workarounds/`):

1. qemu-xen 9.1 (dom0 backend for the stubdom consoles) segfaults on console 2 when it has no `output` node (`error_prepend()` on a NULL `errp` in `xen_console_device_create()`); patched to fall back to a null chardev.
2. QEMU 9.1's console 0 backend never drained the stubdom's log console, so the stubdom stalled at boot; libxl patched to keep console 0 on xenconsoled.
3. QEMU 9.0.2 inside the stubdom rejects the save file `/dev/fdset/1` with EINVAL (it opens with `O_TRUNC`, which `qemu_dup_flags()` refuses), so the device-model save failed and libxl's soft reset stopped at `failed to rename dm save file` before XS_INTRODUCE (`raw/stock-asan-stubdom/xl-xs-guest.log.1`). libxl patched to pass `/dev/hvc1` (the same console the fdset points to) for a stubdom.

The `write`/`read`/`control` runs on the first stock boot used unmodified libxl and QEMU; all later boots used workaround 1-3 (they only change stubdom console wiring and the save path). One patched `stubdom-nopartial` attempt failed because the restored stubdom QEMU rejected the save stream (`Unknown savevm section type 16`, workaround 3's tty path); it is kept as `raw/patched-asan-stubdom-nopartial-try1-stubdom-crashed` and the rerun passed.

## Commands

All scripts and xl configs are in `test-kit/`.

<details><summary>Build and run commands</summary>

```
# build (AWS): xen.git staging fd1959f8f6f5
./configure --prefix=/usr --disable-stubdom --disable-docs --enable-systemd \
  --disable-ocamltools --disable-seabios --disable-ipxe --disable-rombios --disable-golang
make -j12 dist-xen dist-tools
make -C tools/xenstored APPEND_CFLAGS="-fsanitize=address -fno-omit-frame-pointer -O1" \
  APPEND_LDFLAGS=-fsanitize=address          # once per variant (git am / git apply of the kit)
# xtf.git 453490df6f65 + test-kit/xtf-tests
make TESTS="tests/xs-softreset tests/xs-softreset-nopartial tests/xs-stub"

# test VM: rsync dist/install to /, GRUB Xen entry, then per variant:
/root/e2e/select.sh <stock-asan|only1-asan|only2-asan|patched-asan>; reboot
/root/e2e/run.sh stubdom|write|read|control|lifecycle
/root/e2e/stubnp.sh      # real stubdom, guest without partial header, watch poweroff
/root/e2e/read2.sh       # stand-in stub, watch poweroff for 3 min
/root/e2e/read3.sh       # stand-in stub, xl destroy guest, stub keeps reading
```

</details>

## Not covered

No non-ASan run, so the effect on a production build (silent heap corruption vs. crash) was not observed. Not run on Qubes OS: Qubes uses its own libxl patches. Mode 2 of the cover letter (dom0 re-introducing a live domain) was not run end to end. Patch 1 and patch 2 alone were tested with the stand-in stub, not with the real stubdom.

## Files

- `raw/<variant>-<scenario>/`: `run.log`, `xenstored-trace.log` (full `-T` trace for that boot up to that point), `asan-xenstored.<pid>` when ASan fired, `xl-dmesg.txt` (guest consoles and Xen log), `xl-*.log`, stubdom console `guest-xs-guest-dm.log`
- `raw/sha256sums.txt`, `raw/xl-info.txt`, `raw/xen-boot.txt`, `raw/dom0-uname.txt`, `raw/ksm.txt`
- `test-kit/`, `lab-workarounds/`, `patches-under-test/`

Models used: finding, patches, test kit and runs by models the run records don't name, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
