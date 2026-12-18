# A USB detach that reports success without detaching, a file-unpacker memory leak, `qrexec` policy edge cases, and helper-tool fixes

The two-argument form of the USB detach helper can report success while the device stays attached. The USB attach helper can report success for an attach that didn't happen. The usual `qvm-usb detach` command takes another path and isn't affected. An untrusted `qvm-copy` sender can also make the file unpacker of the receiving qube leak up to 16 KiB of heap memory per directory until the transfer ends. The other fixes are robustness and build fixes. Nobody needs to act.

None of these is a security vulnerability under the Qubes OS threat model. The unpacker leak is memory use inside the receiving process, freed when it exits. The `qrexec` policy bugs fail closed or are blocked separately by `qubesd`, and only whoever writes dom0 policy can cause them. The USB helper bugs report a wrong status inside the qube. For the other fixes no security impact was demonstrated. They are still worth fixing: users and tools rely on the reported status, and the unpacker handles input from another qube.

| Status | 18 December 2026 |
|---|---|
| Rating | LOW on this tracker's scale |
| Threat model | Outside. No qube crosses a boundary with these bugs. |
| Shown by | Unit tests on real library code under sanitizers, real binaries with small shims, a real Split-GPG2 server, and one input-proxy check in a QEMU guest. Nothing ran on a live Qubes system. |
| Fix | 14 patch files in this repository; the U2F timeout change is left out on purpose |
| Upstream | Not reported. The issues this page listed before are other bugs ([Corrections](#corrections)). |
| Workaround | None needed |

## What to do

Nothing needs to be configured: all items are code bugs in current upstream branches. One optional check shows whether a qube that uses USB pass-through has the detach status bug. It only reads, with the paths that the upstream package installs:

```bash
grep -n 'if ! port_status=' /etc/qubes-rpc/qubes.USBDetach /usr/lib/qubes/usb-import 2>/dev/null
```

Any output means the bug is present. After updating, the check should print nothing.

## The fixes, most important first

### USB proxy: a detach that silently fails, and an attach that reports false success

The USB scripts check the exit status of `grep` in a way that loses it, under both `bash` and `dash`, so in every Fedora, Debian and Whonix qube. The construct `if ! port_status=$(grep …); then status=$?` sets `status=0` for both `grep` exit 1 (missing port) and exit 2 (an unreadable or failing `$DEVPATH/status`).

In the documented two-argument form of the frontend, `qubes.USBDetach <domain> <busid>`, exit 2 skips writing `detach`. The USB device stays attached, `$statefile` stays as it was, and the helper exits 0: a silent detach failure. In `src/usb-import`, which `qubes.USBAttach` runs in every Fedora, Debian and Whonix frontend qube, an empty `local_busid=""` makes `[ ! -e "/sys/bus/usb/devices/" ]` false. The helper then reports a false attach success and skips the detach clean-up on timeout, while both wait loops mask `grep` exit 2 (`status=0`).

The standard `qvm-usb detach` in dom0 calls `qubes.USBDetach` on `sys-usb` with one argument, `<port_id>`. That takes the `if [ -z "$busid" ]` branch and is unaffected. The fix uses `port_status=$(grep …) || { status=$?; …; }` plus a check for an empty id, on both `main` and `release4.3`. The `release4.3` file passed the round-3 cross-signoff with 5 of 5 `dash` tests.

### File unpacker: up to 16 KiB leaked per new directory

In `process_one_file_dir()` of `qrexec-lib/unpack.c` (line 272), every newly created directory, top-level or nested, returned early without freeing `path_dup = strdup(untrusted_name)`. This affects an incoming `qvm-copy` (`qfile-unpacker`) and an update or backup unpack in dom0 (`qfile-dom0-unpacker`). Each directory leaks `strlen(name) + 1` bytes, up to `MAX_PATH_LENGTH`, which is 16 KiB, and the untrusted sender controls how many. The memory is freed when the unpacker process exits. On `qfile-dom0-unpacker`, `UPDATES_MAX_FILES` bounds it unless `--ignore-size-limit` is used.

The final review saw the leak with LeakSanitizer on unpatched upstream. The staging run reproduced it, then ran 100,000 inputs on each of `main` and `release4.3` with leak checking on, without a finding. Commit 3/3 of `p5-ipc-userspace/qubes-linux-utils-{main,r43}.patch` adds `free(path_dup);`. It doesn't guard `close(safe_dirfd)` against `AT_FDCWD`, which returns a harmless `EBADF`, and it doesn't carry the unit test of the second pass.

### `qrexec`: policy evaluation with deleted or wrong disposable templates

If any policy rule names a disposable template that no longer exists (`@dispvm:<gone>`), "ask" evaluation for that service and caller failed with a `KeyError`. The call was refused with a traceback in the log. This fails closed, and only whoever writes dom0 policy can cause it. The final review reproduced it on unpatched upstream on both branches. After the fix, 84,000 random-policy evaluations gave the same answers with or without the stale rules. Before it, they gave 4,389 `KeyError`s.

The first review found two more policy-layer bugs when the `default_dispvm` of a qube points at a missing or non-disposable template:

- Under the default `Svc * @anyvm @anyvm ask`, `collect_targets_for_ask()` crashed with `KeyError`, which denied all "ask" prompts for that service and caller.
- Under `Svc * work @dispvm allow` with a non-disposable `default_dispvm` (for example `vault`, `template_for_dispvms=False`), `DispVM.get_dispvm_template()` returned `AllowResolution(target="@dispvm:vault")` instead of `AccessDenied`.

Its replacement validates both, and 152 of 152 policy tests pass. `qubesd` checks `template_for_dispvms` on its own in `admin.vm.CreateDisposable` and checks dependencies on delete, so no bypass between qubes happens in a live dom0.

### Other fixes in `qrexec` and `qubes-linux-utils`

`qrexec` agent reply parsing: in `handle_service_refused()`, the agent parsed an identifier from a dom0 reply with `sscanf("SOCKET%d")` without checking the result, which could close a wrong file descriptor. Only dom0 or the qube's own root-level agent can send that identifier, so no boundary is crossed. The first review showed that the first fix still accepted values such as `SOCKET4294967299`, which wraps to file descriptor 3. The replacement parses digits strictly.

Fuzz harnesses: two of the three upstream libFuzzer harnesses of `qrexec` returned `void`, so with clang 18 they never grew their corpus. In the staging run on `main`, those two added 1 and 0 new inputs in about 19 and 14 million runs before the fix, and 57 and 766 after it. This is test tooling only.

Text cleaning in `qrexec-lib/unicode.c`: when a string was cleaned for display, a multi-byte UTF-8 character that fitted exactly into the remaining room was dropped, so a forwarded log line could lose its last character. The final review checked the one-character change with 5,320,490 calls on exact-size heap buffers under ASan. There were 69,382 "exact fit dropped" cases before and 0 after, no out-of-bounds access in either, and a control showed that the test would catch a one-byte overflow. The first review then showed that, once exact fits are allowed, a caller that passes a buffer without a terminating NUL makes the loop read one byte too far. The fix checks the remaining room before reading the next byte, and documents that the input must be NUL-terminated. The staging run reproduced the exact-fit case on unpatched `main` with libFuzzer, then ran 100,000 inputs on each branch with the fix without a finding.

Disk-layout fixer `gptfix`: it aborted with `Assertion 'sectors >= 6'` on disks of 8 to 20 KiB. The first review found a second abort, for a partition entry whose start is after its end. `gptfix` runs only in the initramfs of a qube on its own root disk, whose size dom0 chooses, and such disks can't boot anyway. The final review ran the real binary with its real `main()`, with block-device questions answered by a small `LD_PRELOAD` shim: exit 134 before, a clean error exit after. Converting a normal 20 GiB test image gave identical results before and after. Published commit 2/3 also fixes `pread64` returning `EXIT_SUCCESS` instead of `EXIT_IO` on a read error.

### U2F proxy, an optional package

In the client qube (`hidemu.py`), a zero-length `PING` or a frame announcing more than 7,609 bytes left the channel of the emulated security key stuck (`CHANNEL_BUSY`) until the proxy restarted. The first review found that an out-of-sequence continuation frame did the same, and proposed re-synchronising the channel there. The final review notes that a multi-frame message that is never finished can still wedge it. Only software inside the same qube can send these frames. The padding of the last frame is now zeroed, which is tidiness and not a leak: the bytes were a copy of the previous frame of the same reply. Channel id 0 is no longer handed out.

In `sys-usb`, malformed CTAP2 requests got the two-byte U2F code `6a 80` as a reply on a CTAP2 stream. They now get a one-byte CTAP2 error. The reviews also asked that unsupported commands keep the CTAP 2.1 code "invalid command" (`0x01`), because the first patch had changed it to "invalid CBOR" (`0x12`). They asked that error code `0x00` encode as one byte, and that CTAP1 replies keep their two-byte status words.

The `_mux()` timeout change is left out on purpose. The first patch made `sys-usb` give up on a pending sign or register request after the first 5-second wait and send it again. A real security key doesn't answer until the user touches it. In the simulated-token test of the final review, a touch that came after the first round was lost and the browser got `TIMEOUT`, while unpatched code delivered it. So that touches taking longer than 5 seconds keep working, this hunk isn't part of the published fix. No hardware key was tested.

### Split-GPG2, `rpm-oxide` and the input proxy

Split-GPG2 `GENKEY`: a key-generation command that repeats `--timestamp=` 60 times grew past the line limit after rewriting and triggered an internal assertion that dropped the connection. It needs the non-default `allow_keygen = yes`, and nothing reached `gpg-agent` even before the fix. Now the client gets a clean `ERR … Command filtered`. The final review ran the real server against a real `gpg-agent` 2.4.5.

`rpm-oxide`: a C prototype mismatch made gcc warn (`-Wenum-int-mismatch`) on Fedora 41 and 44, and a clean-up path that only exists on non-Linux systems could panic. The first review found that this non-Linux block didn't even compile, and fixed it. The right test command is `cargo test --workspace --all-features`. The command quoted in the first report doesn't build the `rpmcanon` binary. This is build hygiene only, as Qubes ships Linux builds.

Input proxy, the receiver in dom0: its filter let 48 unused event codes from `sys-usb` through, bits 16 to 63 of the relative-axis and LED bitmaps. The Linux kernel ignores such codes. The final review checked this live in a throwaway QEMU guest running the signed Qubes 6.18.65 kernel with a real `/dev/uinput`. The events the kernel delivered were identical with and without the patch, and no out-of-range event was delivered. So the filter accepted 48 unused event codes, the kernel ignores them, and no security impact was demonstrated.

## Not fixed in this round

These are recorded so that nobody reports them again as new. The final review confirmed that two `qubesdb-daemon` issues from the earlier second pass still reproduce on the published verified stack on `main` and `release4.3`. An empty-path removal reads one byte before the path string, inside the same message structure, with no observable effect. An "OK" reply that carries data leaves that data to be parsed as the next message, and the peer gains nothing it couldn't send directly. Both are now verified with strict `git am` on `main` and backported to `release4.3` in [`pass2-unified/qubes-core-qubesdb-pass2-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-qubesdb-pass2-main.patch) and [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-qubesdb-pass2-r43.patch), with the round-3 cross-signoff at 5 of 5 ASan and UBSan PASS.

## How it was shown

The items were shown with unit tests on real library code under ASan and UBSan, a real binary with a small block-device shim, a real Split-GPG2 server against a real `gpg-agent`, Python entry points with a faked peer, and one live check of the input proxy. That check ran in a throwaway QEMU guest with the signed Qubes 6.18.65 kernel, not in dom0 and without Xen, and with a simulated sender.

No hardware FIDO key, no real browser for the CTAP error codes, no physical block device for `gptfix` and no non-Linux build of `rpm-oxide` were used. Nothing ran on a live Qubes system.

Fuzzing: the first report claimed 22,559,106 libFuzzer executions with 0 memory-safety findings in patched code. It kept no logs or corpora, and its own table rows add up to 24,213,133, so those numbers are unverified. The final review re-ran shorter campaigns with logs, about 19.3 million executions. The only report was the small `unpack.c` leak described above, which LeakSanitizer finds within seconds.

Checked before publication: the published U2F and `qrexec` files contain the reviewers' corrections, and the `_mux()` hunk is absent. `mypy` is clean, `pylint` reports no new message for the U2F patch, and the `qrexec` test results are unchanged (419 and 403 passed). See the [`p5-ipc-userspace` README](../../patches/verified/post-saturation/p5-ipc-userspace/README.md).

## Fix and upstream

The 14 patch files are in [`patches/verified/post-saturation/p5-ipc-userspace/`](../../patches/verified/post-saturation/p5-ipc-userspace/), and the round-3 cross-signoff passed all 14. They cover `qubes-linux-utils` (`main`, `release4.3`), `qubes-core-qrexec` (`main`, `release4.3`), `qubes-app-u2f`, `qubes-app-linux-split-gpg2`, `qubes-rpm-oxide`, `qubes-app-linux-input-proxy` and `qubes-app-linux-usb-proxy`, all on `main` unless stated.

For Split-GPG, Split-GPG2 and the USB proxy, two sets of patches exist and don't combine: the rebased patches of the first report, and the self-contained series of the live-and-stack work. The published series uses the live-and-stack versions, now in `patches/verified/saturation/s6-ipc-unpacker-usb-auth/`, with the `p5` files on top.

None of the bugs on this page was reported upstream. [Advisory 41](41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md) has related earlier fixes for the opt-in YubiKey PAM, `qfile-unpacker`, `qrexec` and `u2f`.

## Corrections

Until 18 December 2026 this page listed six issues and pull requests as its upstream state. They concern different bugs found later in the same repositories:

| Item | What it is about, and its state on 17 December 2026 |
|---|---|
| [#11377](https://github.com/QubesOS/qubes-issues/issues/11377), [`qubes-core-qrexec#261`](https://github.com/QubesOS/qubes-core-qrexec/pull/261) | A qube loses qrexec after a call with a long service argument. The issue is open, `P: minor`. The pull request was closed without merge on 16 December. |
| [#11378](https://github.com/QubesOS/qubes-issues/issues/11378), [`qubes-core-qrexec#262`](https://github.com/QubesOS/qubes-core-qrexec/pull/262) | qrexec refuses calls after a qube registers an argument for a service name containing `+`. Both are open, `P: default`. |
| [#11379](https://github.com/QubesOS/qubes-issues/issues/11379) | usb-proxy passes the frontend qube instead of the backend qube, breaking detach. Closed by this audit on 16 December as completed. |
| [`qubes-app-linux-usb-proxy#65`][usb65] | The device list of usb-proxy lists attachments from its cache again. Open, reviewed by ben-grande and marmarek. |

## Code execution

A separate check asked whether any of these bugs lets an attacker control the instruction pointer (`RIP`) or run code. None does, before or after the fixes. The C code involved has no dynamic indirect calls, and the Python and shell code has no dynamic-code sinks.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

The first proof covers the unpacker, UTF-8, GPT, `parse_socket_ident`, `input-proxy` and `#![forbid(unsafe_code)]` `qubes-rpm-oxide` bugs, and `#11322`. That last one only copied 35 to 45 unzeroed stack and padding bytes out of a fixed 72-byte `struct qdb_hdr`, a read-only disclosure with no memory write. `elf_cfg_check.py` across `qubesdb-daemon`, `libqubesdb.so` and 15 compiled `.o` objects found `0` dynamic indirect calls in `qdb-client.o`, `db-cmds.o`, `unpack.o`, `qfile-unpacker.o`, `qfile-dom0-unpacker.o`, `unicode.o`, `gptfixer.o`, `input-proxy-{sender,receiver}.o` and `qrexec-agent.o`. [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) (`M2`, `M8`) and [proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`, `M11`) confirm `0` `%n` format strings, `AT_SECURE=1` scrubbing of `LD_PRELOAD`, and `O_CREAT | O_EXCL | O_NOFOLLOW` rejection of `.bashrc` and `/proc/self/mem` symlinks. `72/72` `pc_guard` runs gave `PC_CONTROLLED = 0`. Verdict classes A1 and B; `0` dynamic indirect calls across 13 compiled `.o` objects.

The second proof covers `qrexec` policy, U2F and CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd` and `jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, the opt-in YubiKey PAM (`bin/yk-auth`), and Salt, Ansible and AEM. Untrusted input from another qube can't hijack `RIP` or trigger hidden shell or delegate code there. `elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls and jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`). `py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC) and found `0` `eval`, `exec` or `pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls. Proof 17d (`M9`, `M10`) shows immunity to Shellshock and `LD_PRELOAD`, to the GraphicsMagick coders `msl:` and `ephemeral:` and to `-write`, to `-oProxyCommand=` and `--checkpoint-action=`, and to Qt and GTK markup links. `22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`. Verdict classes A1 and A2.

The records: the proofs for [the unpacker and related C code](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md) ([JSON](../../verification/pc-control-proofs/verdicts/lane-11-11322-qubesdb-unpacker-p5.json)) and for [`qrexec`, U2F and Split-GPG2](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md) ([JSON](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json)), the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), and the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

`anthropic/claude-fable-5-2` and `google/gemini-4-carbon` both completed their reviews. Gemini found counterexamples that broke or showed gaps in 8 of the 12 first patch files (5 logical patch sets) and supplied replacements. Fable found the U2F timeout regression and corrected several over-statements. On this page, "the final review" is the Fable review and "the first review" is the Gemini one. The [ledger](../../verification/verified-patches/post-saturation/README.md) lists every step.

The reviewers' tests are on the lab host only: `verify-fable-p5/tests/` and `verify-carbon-p5/suite*`.

The review files use these IDs: `P5-01` UTF-8 cleaning, `P5-02` `gptfix`, `P5-03` to `P5-05` `qrexec`, `P5-06` and `P5-07` U2F, `P5-08` Split-GPG2, `P5-09` `rpm-oxide`, and `P5-10` input proxy. The USB-proxy `dash` fix and the unpacker leak come from the reviews and the earlier second pass.

</details>

[usb65]: https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65

Models used: finding and patches not recorded, patch review by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Opus 5.5.
