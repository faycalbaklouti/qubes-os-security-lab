# Userspace IPC fixes: a silent USB detach failure, a file-unpacker leak, `qrexec` policy edge cases and helper tools (`p5-ipc-userspace`)

The patches cover eight Qubes OS userspace repositories. Three fixes address operational, integrity or resource bugs. In the USB proxy, under POSIX `/bin/sh` (`bash` and `dash` on Fedora and Debian/Whonix qubes), `qubes.USBDetach` fails silently and skips `detach` on a sysfs error, and `usb-import` reports a false attach success. In `qubes-linux-utils`, `unpack.c:272` leaks up to `16 KiB` of heap per directory that an untrusted sender creates, in `qfile-unpacker` and `qfile-dom0-unpacker`. In `qubes-core-qrexec`, policy evaluation raises `KeyError` on stale `@dispvm:` rules, and the policy layer returns `AllowResolution` for a `default_dispvm` that isn't a disposable template, which `qubesd` blocks separately.

The other items are robustness, build and defence-in-depth fixes with **no security impact demonstrated**: `unicode.c`, `gptfixer`, `qrexec` `parse_socket_ident` and the fuzzers, `u2f` without the regressive `_mux()` timeout, `split-gpg2` `GENKEY`, which already failed closed, `rpm-oxide`, and `input-proxy`, whose extra codes `/dev/uinput` discards.

Both reviews found that no item met the Qubes security bulletin criteria, in [`50-LOW`](../../../../advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md). None of these bugs was reported upstream ([advisory 50](../../../../advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md#fix-and-upstream)).

## About these files

These files contain the P5 inter-VM and IPC fuzzing fixes accepted by both reviewers ([`verify-fable-p5.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-fable-p5.md), [`verify-carbon-p5.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p5.md), and the round-3 sign-off in [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)), plus one LeakSanitizer fix from `verify-fable-p5`. Each file applies with `git am --whitespace=error` on a fresh clone of the upstream GitHub repository (checked on 5 December 2026), on top of the verified patches named below.

Five repositories have no `release4.3` branch upstream. The Qubes R4.3 build configuration (`qubes-builderv2/example-configs/qubes-os-r4.3.yml`) builds `app-u2f`, `app-linux-split-gpg2` and `app-linux-input-proxy` from `main`, and the `release4.3` of `rpm-oxide` is the same commit as its `main`. For those repositories, the `-r43` and `-main` files are byte-identical and checked against the R4.3 build branch.

Every commit is authored `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` and keeps `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`. The P5 files used a placeholder identity, and `verify-fable-p5` asked for one identity.

## How to apply

| File | Upstream base | Apply first (in this order) |
|---|---|---|
| `qubes-linux-utils-main.patch` | `main` @ `a760ba7cd9` | [`../../frontiers/qubes-linux-utils-imgconverter-main.patch`](../../frontiers/qubes-linux-utils-imgconverter-main.patch), [`../../saturation/s6-ipc-unpacker-usb-auth/qubes-linux-utils-main.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-linux-utils-main.patch) |
| `qubes-linux-utils-r43.patch` | `release4.3` @ `2c79ddbf9d` | the same two files, `-r43` |
| `qubes-core-qrexec-main.patch` | `main` @ `662cbf08f7` | [`../../userspace-c/11331a-qubes-core-qrexec-daemon-safety-main.patch`](../../userspace-c/11331a-qubes-core-qrexec-daemon-safety-main.patch), [`../../core-python/h02-qubes-core-qrexec-policy-main.patch`](../../core-python/h02-qubes-core-qrexec-policy-main.patch), [`../../saturation/s6-ipc-unpacker-usb-auth/qubes-core-qrexec-main.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-core-qrexec-main.patch) |
| `qubes-core-qrexec-r43.patch` | `release4.3` @ `205db68abd` | the same three files, `-r43` |
| `qubes-app-u2f-main.patch` = `-r43` | `main` @ `c3e581b080` | [`../../core-python/h07-qubes-app-u2f-ctap-main.patch`](../../core-python/h07-qubes-app-u2f-ctap-main.patch), [`../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-u2f-main.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-u2f-main.patch) |
| `qubes-app-linux-split-gpg2-main.patch` = `-r43` | `main` @ `506ed5d5d1` | [`../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch) (`3e5b5003...`, refreshed in place on 5 December 2026 with the standalone rebase + one-line `mypy --strict` fix) |
| `qubes-rpm-oxide-main.patch` = `-r43` | `main` = `release4.3` @ `7d453a2889` | [`../../frontiers/qubes-rpm-oxide-main.patch`](../../frontiers/qubes-rpm-oxide-main.patch), [`../../saturation/s5-admin-salt-ansible-aem/qubes-rpm-oxide-s5b-main.patch`](../../saturation/s5-admin-salt-ansible-aem/qubes-rpm-oxide-s5b-main.patch) |
| `qubes-app-linux-input-proxy-main.patch` = `-r43` | `main` @ `6a517c4c7d` | [`../../frontiers/qubes-app-linux-input-proxy-main.patch`](../../frontiers/qubes-app-linux-input-proxy-main.patch), [`../../saturation/s4-dom0-wm-gui/qubes-app-linux-input-proxy-main.patch`](../../saturation/s4-dom0-wm-gui/qubes-app-linux-input-proxy-main.patch) |
| `qubes-app-linux-usb-proxy-main.patch` | `main` @ `ae8b6034f7` (`v4.3.8`, 8 Dec 2026; upstream PR `#64` `b59e15d` merged `_serial` caching) | nothing: this standalone 2-commit rebase (`68031959...`) on `origin/main` is byte-identical to [`../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-main.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-main.patch) (**apply one or the other, not both**) |
| `qubes-app-linux-usb-proxy-r43-v438.patch` | `release4.3` @ `ae8b6034f7` (`v4.3.8`, in R4.3 `current-testing`) | nothing: byte-identical (`68031959...`) to `-main.patch` and [`../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43-v438.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43-v438.patch) (**apply one series only, not alongside `-r43.patch`**) |
| `qubes-app-linux-usb-proxy-r43.patch` | `release4.3` `<= v4.3.7` @ `207cf66afa` (`4.3.6` is in R4.3 `current`) | [`../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43.patch) |

Every row was replayed from fresh upstream clones with `git am --whitespace=error` and `sha256sum -c SHA256SUMS.txt` (`14/14 OK`; Round-3 sign-off in [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)).

## qubes-linux-utils: 3 commits

| Commit | What it fixes | Taken from |
|---|---|---|
| 1/3 `qrexec-lib: keep an exact-fit UTF-8 character when sanitizing for display` | A multi-byte character that fits exactly at the end of the output buffer was dropped (`>=` instead of `>`, `unicode.c:355`); the loop now tests `j` before reading the input (`unicode.c:341`); `pure.h` documents that the input must be NUL-terminated and that `max_line_length` is the output size. | verify-carbon-p5 replacement of P5-01 |
| 2/3 `gptfixer: reject tiny devices and inverted partition entries` | `gptfix` aborted (`Assertion 'sectors >= 6'`) on 8–20 KiB disks; also rejects `StartingLBA > EndingLBA` (another assertion abort) and exits with `EXIT_IO` instead of success when reading the partition table fails. | verify-carbon-p5 replacement of P5-02 |
| 3/3 `qrexec-lib: free path_dup when the unpacker creates a directory` | `process_one_file_dir()` leaked `strdup(untrusted_name)` (`strlen(name) + 1` bytes, up to `MAX_PATH_LENGTH` = `16 KiB` per directory) for each new top-level or nested directory in incoming `qvm-copy` / `qfile-dom0-unpacker` transfers (`unpack.c:272`; adds `free(path_dup);`). | verify-fable-p5 (LeakSanitizer finding) |

Deliberate differences from the reviewers' files: the carbon `-r43` file also added a prototype of
`qubes_pure_parse_nonneg_ll()`, a function that does not exist on `release4.3`; that line is **not** carried.
Commits 1/3 and 2/3 are otherwise the carbon content (tree-identical on `main`), split by concern.

Results (host, gcc 13.3 and clang 18.1):

| Check | Before (verified stack) | After |
|---|---|---|
| upstream `make check` (validator-test), upstream `-Wall -Wextra -Werror` build | pass | pass, 0 warnings (main and r43) |
| sweep of 8,319 (input, output size) combinations in exact-size heap buffers, ASan/UBSan, gcc + clang | 963 exact-fit characters dropped | 0 violations |
| carbon's counterexample (4-byte character, no NUL, `max_line_length` 5) | clean (character dropped) | clean (character kept). With P5's original patch: ASan `heap-buffer-overflow` READ at `unicode.c:341`, which is why the guard order changed. |
| real `gptfix` binary + block-device shim, 8–20 KiB disks | exit 134 (SIGABRT) for 16–40 sectors | exit 3, clear message (main, r43; shipped, gcc-ASan, clang-ASan builds) |
| real `gptfix`, 64 KiB image with an inverted partition entry, `fix` mode | exit 134 (SIGABRT) | exit 5 "Cannot find valid GPT" |
| upstream test layout on a sparse 20 GiB image, 512 → 4096 → 512 | exit 0, 0 | exit 0, 0, identical SHA-256 of the first and last 4 MiB |
| unpacker driver (real `do_unpack_ext()`), LeakSanitizer on | `Direct leak of 2 byte(s)` (one directory), `6 byte(s) in 2 object(s)` (two), allocated at `unpack.c:265` | no leak; same files created; status 0 |
| libFuzzer `fuzz_unpack` (100,000 executions, `-detect_leaks=1`) | leak reported after 6 executions | **100,000 executions, 0 crashes, 0 leaks** (main and r43) |
| libFuzzer `fuzz_unicode` (100,000 executions, `-detect_leaks=1`) | exact-fit check fails after 3 executions (input `05 61 62 63 c3 a9`) | **100,000 executions, 0 crashes, 0 leaks** (main and r43) |

## qubes-core-qrexec: 3 commits

| Commit | What it fixes |
|---|---|
| 1/3 `policy: do not fail on a DispVM template that no longer exists` | Policy evaluation raised `KeyError` (including on `ask` prompt target collection) when a rule named a deleted disposable template, and returned policy-layer `AllowResolution` when `@dispvm` resolved a missing or non-DispVM-template `default_dispvm` such as `vault` (`qubesd` independently checks `template_for_dispvms`, and policy now refuses it directly like `@dispvm:<name>`). |
| 2/3 `agent: parse the SOCKET ident of MSG_SERVICE_REFUSED strictly` | `sscanf("SOCKET%d")` closed an uninitialised fd for an empty ident and arbitrary fds for `SOCKET-5`, `SOCKET 3`, `SOCKET+3`, `SOCKET3garbage` or overflowing values; only dom0 can send this message. |
| 3/3 `fuzz: return int from LLVMFuzzerTestOneInput()` | Two of the three upstream fuzzers never grew their corpus. |

Content is identical to the verify-carbon-p5 files (tree-identical on both branches), split by concern;
the log message quotes (`'%s'`) that P5 had removed are kept.

Results:

| Check | Before | After |
|---|---|---|
| P5-04, handler copied verbatim + stubs, ASan/UBSan/MSan | `close(-5)`, `close(3)` for `SOCKET4294967299`, `SOCKET 3`, `SOCKET+3`, `SOCKET3garbage`; `close(0)`, `close(2)`, the trigger socket and the vchan fd; MSan "use-of-uninitialized-value" for `""` and `SOCKET`; `close(-1)` for 32 bytes without NUL | only `SOCKET7` and `SOCKET2147483647` close anything; everything else "no close" (main, r43; clang and gcc) |
| P5-05, fuzz harnesses, `-Wall -Wextra -Werror`; corpus growth in 20 s from one seed | `qubesrpc_parse_fuzzer` and `qrexec_remote_fuzzer` fail `-Wextra`; they added 1 and 0 corpus units | build clean; 57 and 766 units added; `qrexec_daemon_fuzzer` grows either way; 0 crashes |
| upstream build with `BACKEND_VMM=socket` (upstream `-Wall -Wextra -Werror`), and clang ASan/UBSan compile of `agent/qrexec-agent.c` with the same flags | OK, 0 warnings | OK, 0 warnings (main and r43) |
| repository tests: `./run-tests` under `xvfb-run` (Fedora 41 container, Python 3.13.9) | `main` 419 passed, 1 failed; `r43` 403 passed, 1 failed | **identical results** |
| P5-03 (11 policy cases): stale `@dispvm:<gone>` rules with an `ask` rule, `@dispvm` with a missing or non-DispVM-template `default_dispvm`, 4 controls | 5/11: `KeyError` in 4 cases; `@dispvm` allowed as `@dispvm:deleted-tpl` and as `@dispvm:vault` | 11/11 (both branches): `ask` works, the two `@dispvm` cases are refused, controls unchanged |
| `black -l80 --check` and `pylint --rcfile=.pylintrc` on `qrexec/policy/parser.py` | clean, 0 messages | clean, 0 messages |

the agent socket tests run commands through PAM, so the repository's own
`agent/qrexec.pam` was installed as `/etc/pam.d/qrexec` inside the throw-away container (without it they hang).
The one failing test, `TestAgentExecQubesRpc::test_exec_service_bad_service`
(expects exit code 125, gets 1), fails the same way on plain upstream `main` in that container,
so it is caused by the test environment, not by any patch.

## qubes-app-u2f: 2 commits (the "clean" patch)

| Commit | Contents |
|---|---|
| 1/2 `client: keep CTAPHID channels usable after bad or empty messages` | P5-06 (`client/hidemu.py`): reject a message longer than `MAX_MSG_SIZE` with `INVALID_LEN`, accept zero-length messages, reset the channel on a wrong continuation sequence number (verify-carbon-p5's addition), zero the padding of continuation frames, never allocate channel id 0. Standalone per verify-fable-p5. |
| 2/2 `ctap: encode small error codes and reject malformed requests cleanly` | `util.int_to_bytes(0)` returned `b""` (now `b"\x00"`, annotated `int -> bytes`); `InvalidRequest` used `bytes.fromhex(hex(code)[2:])`, which fails for odd-length codes; a request that cannot be parsed is wrapped for the protocol it was parsed for; sys-usb `mux()` answers an oversized code on a CTAP2 stream with `INVALID_COMMAND` (it wrote `6a 80`); `GetInfo` with a payload and non-map CBOR are rejected. |

Omitted because `verify-fable-p5` rejected them or made them unnecessary:
the `_mux()` hunk that gives up after one 5-second round (P5) or answers `TIMEOUT` after it (verify-carbon-p5),
because a slow user touch must still be delivered; every client-side error-code change from `INVALID_COMMAND`
(`0x01`) to `INVALID_CBOR` (`0x12`); P5's change of the empty-request code; verify-carbon-p5's clamp in
`raise_error(protocol="u2f")` (with the client-side codes unchanged, every code reaching it is two bytes).
verify-fable-p5's optional idea "0x12 only when CBOR decoding fails" is not implemented: no browser was
available to test `0x12`.

Results (Fedora 41 container, Python 3.13.9, python-fido2 1.1.2; the real `CTAPHIDDevice.handle_hid_output()` with only
uhid faked, the real sys-usb `mux()` with a simulated token; no hardware key, no browser). The two right-hand
columns are controls: the verified stack plus P5's original file, and plus verify-carbon-p5's replacement.
In the slow-touch test one 5-second device round (`DEVICE_TIMEOUT`) is shortened to 0.3 s and
`USER_TIMEOUT` is set to 3.

| Check | Before (verified stack) | **After (this file)** | P5 original | verify-carbon-p5 file |
|---|---|---|---|---|
| upstream tests (`run-tests.sh`) | 73 passed | **73 passed** | not run | not run |
| `mypy qubesctap` (upstream CI) | clean | **clean** | 2 errors | 3 errors |
| `pylint --rcfile=.pylintrc qubesctap` (upstream CI), messages outside `tests/` | 3 | **3 (0 new)** | 5 (2 new: R0911, R0912) | 5 (the same 2 new) |
| behaviour checks passed | 8/19 | **19/19** | 10/19 | 13/19 |
| slow user touch, 4 timings | 4/4 delivered, 1 command each | **4/4 delivered, 1 command each** | 2 lost (`TIMEOUT` after 3.9 s, command sent 3 times), 1 delivered after a re-send | 3 lost (`TIMEOUT` after the first 0.3 s round) |
| browser-visible code: 4 unsupported commands / undecodable CBOR | `0x01` / `0x01` | **`0x01` / `0x01`** | `0x12` / `0x12` | `0x12` / `0x12` |
| sys-usb answer to a malformed CTAP2 request | `6a 80` (two APDU bytes on a CTAP2 stream) | **`01`** | `12` | `12` |
| `int_to_bytes(0)`; `InvalidRequest` with code `0x12`; malformed CTAP1 APDU; `GetInfo` with a CBOR payload | empty; `ValueError`; wrapped as a CTAP2 request; accepted | **`00`; `12`; wrapped as CTAP1; rejected** | empty; fixed; fixed; fixed | fixed |
| empty `CTAPHID_MSG` | `INVALID_SEQ` error | **2-byte status `6a 80`** | 1-byte `01` | `6a 80` |
| channel after a continuation frame with a wrong sequence number | stuck (`CHANNEL_BUSY`) | **usable** | stuck | usable |
| zero-length `PING`; oversized `INIT`; padding; channel id 0 | stuck; stuck; old bytes; can be 0 | **answered; `INVALID_LEN`; zeros; never 0** | fixed | fixed |

Of the 3 pylint messages before this patch, plain upstream `main` already has 1 with pylint 4.1.5 (W1202 in
`client/uhid.py`); the two verified u2f patches add the other 2 (W0212 in `client/qctap_proxy.py`, R0916 in
`ctap2.py`).

## qubes-app-linux-split-gpg2: 1 commit

`Reject duplicate --timestamp= options in GENKEY` (P5-08; both reviewers: CONFIRMED / PASS), unchanged
except for the author. It requires `allow_keygen = yes` (off by default). Even then the existing
length guard failed closed.

Results (real `python3 -m splitgpg2` server and a real GnuPG 2.4.5 agent in a throw-away home inside the container;
request: `GENKEY` with 60 `--timestamp=` options, 787 bytes, below the 1000-byte line limit):

| Check | Before (prerequisite only) | After (+ this file) |
|---|---|---|
| `./run-tests.sh` (unittest, `splitgpg2/test_*.py`) | 34 run, OK (1 skipped) | 34 run, OK (1 skipped) |
| `pylint splitgpg2` / `mypy --strict splitgpg2` (upstream CI) | 0 messages / no issues | 0 messages / no issues |
| `allow_keygen = no` (default) | `ERR 67109888 Command filtered by split-gpg2.` | same |
| `allow_keygen = yes` | no reply line, `AssertionError` in the server log | `ERR 67109888 Command filtered by split-gpg2.`, no `AssertionError` |

**`mypy --strict` in the `s6` prerequisite.** Initial runs reported one
`mypy --strict` error before and after this commit in `splitgpg2/test_hardening.py:166` (`Missing type
arguments for generic type "dict"`), added by the prerequisite. On 5 December 2026,
[`../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch)
(`3e5b5003...`) was updated in place with `typing.Dict[bytes, typing.Union[KeyInfo, SubKeyInfo]]`, so
`mypy --strict splitgpg2` reports `0` issues as on plain upstream `main`. **This file did not change**
(sha256 `064913a2…`) and applies cleanly with `git am --whitespace=error` on top of the updated `s6`
prerequisite.

## qubes-rpm-oxide: 2 commits

| Commit | What it fixes |
|---|---|
| 1/2 `rpm-crypto: declare rpmTagTypeGetClass() with RPM's own typedefs` | `ffi.c` redeclared the function with enum types; RPM 4.20 / 6.0 declare it with `rpmTagType` (= `uint32_t`), so `-Wenum-int-mismatch` broke `-Werror` builds. |
| 2/2 `rpmcanon: fix the non-Linux code paths` | The non-Linux-only block did not compile (`CStr`, `size_t`) and its error path unwrapped a `None` temporary path. Qubes ships only Linux builds, which exclude this code. |

Tree-identical to the verify-carbon-p5 file, split by concern.

Results (Fedora 41: rustc 1.91.1, gcc 14.3.1, rpm 4.20.1; Fedora 44:
rustc 1.100.0, gcc 16.2.1, rpm 6.0.2; same result on both):

| Check | Before (verified stack) | After |
|---|---|---|
| `CFLAGS="-Wall -Wextra -Werror" RUSTFLAGS="-D warnings" cargo test --workspace --all-features` | exit 101: `ffi.c:116: conflicting types for 'rpmTagTypeGetClass' due to enum/integer mismatch` | exit 0, 72 tests pass, `rpmcanon` built |
| `gcc -Wall -Wextra -Werror -c rpm-crypto/ffi.c` | exit 1 | exit 0 |
| non-Linux block of `rpmcanon.rs` type-checked on Linux (scratch copy with `target_os = "linux"` replaced by `"freebsd"`; lab simulation, no non-Linux target installed) | 2 errors (`size_t`, `CStr`) | exit 0 |

Plain `cargo test` skips `rpmcanon` without `--all-features`, as both reviewers
noted.

## qubes-app-linux-input-proxy: 1 commit

`receiver: set only the *_CNT capability bits it can register` (P5-10; both reviewers: CONFIRMED / PASS).
The two "negative bit" guards of P5's file are dropped: verify-fable-p5 showed they never change anything
(`BITS_PER_LONG` is a `size_t`, so a negative bit already fails the unsigned comparison); the test below
checks that negative bits are still rejected. The kernel already ignored the extra event codes, so this has
no security effect.

Results (host gcc 13.3 / clang 18.1; the receiver's real
`parse_options()`, `receive_and_validate_caps()` and `validate_and_forward_event()` with a hostile sender
that offers every capability bit, all 65,536 codes of seven event types for the three service profiles):

| Check | Before (verified stack) | After |
|---|---|---|
| upstream `src/Makefile` build (`-Wall -Wextra -Werror`), gcc and clang | OK, 0 warnings | OK, 0 warnings |
| out-of-range (type, code) pairs passed to the uinput fd, ASan/UBSan, gcc and clang | 192: `EV_REL` 16..63 (mouse, keyboard, tablet profiles), `EV_LED` 16..63 (keyboard) | 0 |
| in-range codes passed | e.g. `EV_REL` 16/16, `EV_KEY` 768/768 (keyboard), `EV_ABS` 64/64 (tablet) | identical |
| negative bit numbers (`-1`, `-63`, `-64`, `INT_MIN`) in `long_test_bit()` / `long_set_bit()` | rejected | rejected (same as with P5's extra guards) |
| upstream libFuzzer harness, 100,000 executions, ASan/UBSan | not run | 0 crashes |

## qubes-app-linux-usb-proxy: `release4.3` fix; `main` already correct

Under POSIX `/bin/sh` (`bash` and `dash` across Fedora, Debian, and Whonix), `if ! port_status=$(grep ...); then status=$?` always sets `$?` to `0`,
so on `grep` exit `1` (missing port) or exit `2` (unreadable/failing `$DEVPATH/status`), the 2-argument frontend
`qubes.USBDetach` (`<domain> <busid>`) skipped writing `detach`, left the USB device attached with
`$statefile` intact, and exited `0` (**silent detach failure**; 1-argument backend `qvm-usb detach` on `sys-usb` is
unaffected), while `src/usb-import` (`qubes.USBAttach`) treated an empty `local_busid=""` as attached
(**false attach success**) and masked sysfs errors in wait loops. `qubes-app-linux-usb-proxy-main.patch`
(`68031959...`, rebased 9 December 2026 onto `v4.3.8` `ae8b6034f7` after upstream PR `#64` `b59e15d` merged `_serial` caching; byte-identical to `qubes-app-linux-usb-proxy-r43-v438.patch` and refreshed [`../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-main.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-main.patch); apply once, and keep `-r43.patch` only for `release4.3` trees up to `v4.3.7`)
already uses `port_status=$(grep ...) || { status=$?; ... }` and guards empty `local_busid`; `qubes-app-linux-usb-proxy-r43.patch`
adds one commit on top of `s6` `release4.3` with the exact same fix.

Results (`dash` and `bash`, absolute paths redirected to a scratch directory):

| Case | verified `release4.3` | `release4.3` + fix | `main` (P7) |
|---|---|---|---|
| `qubes.USBDetach`, port present / missing / status unreadable | exit 0 / **0** / **0** | 0 / 1 / 2 | 0 / 1 / 2 |
| `wait_for_attached`, attached / missing / unreadable / empty bus id | 0 / **0** / **0** / **0** (false "attached") | 0 / 1 (timeout) / 2 / 1 (timeout) | same as fixed |
| `wait_for_detached`, missing / unreadable | 0 / **0** | 0 / 2 | 0 / 2 |
| `dash -n` (`#!/bin/sh` scripts) and `bash -n` (all) | ok | ok | ok |

## Evidence tiers and limits

- Function-level tests (extracted handler, unicode, unpack driver), real binaries with a lab shim (gptfix),
  real server processes in containers (split-gpg2, qrexec tests), simulated token (u2f), simulated non-Linux
  compile (rpm-oxide). No test ran on a live Qubes OS dom0, no hardware FIDO token, no physical disk.
- This stage used no dom0 access and did not check live Qubes package freshness.

## Checksums

Check the files with `sha256sum -c SHA256SUMS.txt` (`15/15 OK`).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
