# <a name="qubesdb-leaks-uninitialized-dom0-stack-memory-including-aslr-pointers-to-untrusted-qubes"></a>QubesDB sends leftover dom0 stack memory to qubes (fixed in `qubes-db` 4.3.4)

A compromised qube can read leftover dom0 memory each time dom0 changes one of the QubesDB entries of that qube. On the entries tested it got 35 to 56 uncleared bytes each time, depending on the length of the entry name, and not all of them were non-zero. Qubes OS fixed this in `qubes-db` 4.3.4, so update dom0 once that version reaches you.

This leak crosses the boundary between dom0 and a qube, so it is inside the Qubes threat model. The attacker is root in any running qube of a default installation and reads the raw frames that dom0 sends to that qube. In a live test on Qubes OS 4.3.2, a qube received 29 non-zero bytes out of 48 that should have been empty, among them values shaped like stack and program addresses. The page is in this folder because the review rated the leak below the bar for a bulletin. The captures showed stack leftovers of a dom0 user program and no kernel addresses or secrets, and no path to code execution was found.

| Status | 15 December 2026 |
|---|---|
| Severity | MEDIUM. Information leak only. |
| Threat model | Inside: dom0 memory reaches an untrusted qube. Rated below the bar for a bulletin. |
| Shown by | Live on Qubes OS 4.3.2: 26 of 45 unused bytes were non-zero before the fix and 0 of 45 with it (Trace 26). The first capture showed 29 of 48 (Trace 15). |
| Upstream | Fixed. [#11322][i11322] is closed and [qubes-core-qubesdb#86][pr86] is merged. |
| Fix | `qubes-db` 4.3.4, in `current-testing` and not yet in `current` |
| Workaround | None without patching |

## Plain-English summary

QubesDB is how dom0 hands settings to each qube. Every time dom0 writes or deletes a QubesDB entry for a running qube, the dom0 client builds a 72-byte message header on its stack. This happens, for example, when `qubesd` writes through `python3-qubesdb`. It also happens when `/usr/bin/qubesdb-write` runs. The client does not clear the unused part of the 64-byte path field or the 3 bytes of alignment padding.

The `qubesdb-daemon` of that qube in dom0 then forwards all 72 bytes over Xen vchan to the untrusted qube, setting only the last byte of the name field to zero. An attacker with root in a compromised qube can read the raw frames on vchan port 111. On every runtime QubesDB update they receive the unused part of the header, 35 to 56 bytes on the entries tested, depending on the length of the entry name. That part is leftover dom0 userspace stack memory, and not every byte of it is non-zero.

Such leftovers may hold dom0 stack, heap or PIE, and shared-library addresses, which ASLR randomizes. The live capture recorded words shaped like stack, canary and PIE values. It recorded no shared-library address.

## <a name="am-i-affected-safe-dom0-self-check"></a>Am I affected?

This check is safe to run in dom0:

```bash
# In dom0: check whether shipped libqubesdb.so zeroes struct qdb_hdr
rpm -q qubes-db-libs qubes-db-dom0
objdump -d /usr/lib64/libqubesdb.so | grep -c memset
```

`grep -c memset` returns `0` on unpatched Qubes OS 4.3.2. That system has `qubes-db-libs-4.3.3-1.fc41`. The package version is what decides: version 4.3.4 and later have the upstream fix. The symbol count alone does not show whether the header is cleared.

## Who is affected

The bug was found in `qubes-core-qubesdb` at `0e21ba358084`. It is **fixed upstream** by pull request [qubes-core-qubesdb#86][pr86]. That pull request was merged on `main` on 5 December 2026 as `ec67cc96a3`. It was released for the 4.3 branch as `v4.3.4` on 8 December 2026, at commit `ec6e82998c`.

On 8 December 2026 the dom0 package `qubes-db-4.3.4-1.fc41` was in R4.3 `current-testing`. It was not yet in `current`, and that was still so on 15 December 2026.

The live dom0 of the test system had `qubes-db-4.3.3-1.fc41`, `qubes-db-dom0-4.3.3-1.fc41`, `qubes-db-libs-4.3.3-1.fc41` and `python3-qubesdb-4.3.3-1.fc41`.

## Fix and post-mitigation verification

Qubes OS fixed the leak in `qubes-db` 4.3.4 with [qubes-core-qubesdb#86][pr86]. No practical user workaround exists without patching either `libqubesdb.so` or `qubesdb-daemon`. Rebuilding `qubes-db-libs` with `-ftrivial-auto-var-init=zero` mitigates the client side, but the daemon should also sanitize replicated headers.

### The patch of this audit

The permanent fix of this audit is [`11322-qubes-core-qubesdb-zero-hdr-main.patch`](../../patches/verified/userspace-c/11322-qubes-core-qubesdb-zero-hdr-main.patch) / [`r43`](../../patches/verified/userspace-c/11322-qubes-core-qubesdb-zero-hdr-r43.patch). It supersedes the earlier single-commit [`06-qubes-core-qubesdb`](../../patches/third-pass/06-qubes-core-qubesdb-zero-init-qdb-hdr.patch).

The patch adds `memset(&hdr, 0, sizeof(hdr))` across `client/qdb-client.c`. It also reconstructs a zero-initialized `clean_hdr` inside `daemon/db-cmds.c:verify_hdr()`, so even unpatched dom0 clients cannot leak stack bytes over vchan. And it clears trailers and watch headers.

The `main` file is **superseded upstream** by pull request `#86` on `main` `ec67cc96a3`. It is kept for older `main` trees and for link stability. The `r43` file is for `release4.3` trees up to `v4.3.3` `aeb3c8d848`. When this was checked, the head of the 4.3 branch was `v4.3.4` (`ec6e82998c`), which already has the upstream fix.

### How the patch was tested

The patch resolves the upstream `-Wextra` warnings cleanly and zeroes `qdb_hdr`. On FC41 and FC44, `qubesdb-daemon` and `libqubesdb.so` build with `-Wall -Wextra -Werror` under ASan/UBSan/MSan, and the leaked bytes go from `112` to `0` ([log][buildlog]).

The live `vmtap.py` capture between dom0 and a qube goes from `26/45` leaked bytes to `0/45` ([Trace 26][t26]).

The published `qdb_leak_e2e.c` fails when the real client and daemon pair sends nonzero bytes after the path NUL, or sends no WRITE/RM frames. A [source-build record](../../verification/maintainer-triage/qubesdb-source-test-blocked-2026-12-02.txt) of 2 December 2026 shows 112 nonzero bytes and exit 1 before the fix, and 0 bytes and exit 0 after it. That run used supplemental GCC `-Wall -Werror`.

### Verify after patching

Re-run `reproducers/H09-01-qubesdb-dom0-stack-leak/qdb_leak_e2e.c` under MSan/ASan and expect `112 -> 0` leaked bytes. Then repeat the live `vmtap.py` check on an installed RPM and expect `postNUL+pad_nonzero=0`.

### Reproducers

[`reproducers/H09-01-qubesdb-dom0-stack-leak/`](../../reproducers/H09-01-qubesdb-dom0-stack-leak/) holds `qdb_leak_e2e.c`, `tap.c` and `vmtap.py`. The combined demonstrator is in [`reproducers/H09-01-H10-01-live-chain/`](../../reproducers/H09-01-H10-01-live-chain/).

## Live Qubes OS 4.3.2 (`latest + security-testing`) verification

[Trace 15][t15] shows the leak before the fix. A test qube read raw Xen vchan port 111 with `vmtap.py` while dom0 ran a stock `qubesdb-write -d <qube> /qubesdb-leak-poc chain01`:

```text
# Initial sync frames (MULTIREAD, type=11) use strncpy and carry 0 leaked tail bytes:
[VMTAP] hdr type=11 path=b'/default-user' dlen=4 postNUL+pad_nonzero=0/52 ...
[VMTAP] hdr type=11 path=b'' dlen=0 postNUL+pad_nonzero=12/65 ...  <-- initial sync done; dom0 remote_connected=1 now

# Replicated runtime WRITE (type=1) carries 29/48 non-zero dom0 stack bytes (including ASLR pointers):
[VMTAP] hdr type=1 path=b'/qubesdb-leak-poc' dlen=7 postNUL+pad_nonzero=29/48 rawtail=012f717562657364622d6c65616b2d706f63005efe7f00000800000000000000c154bd5efe7f00000096ca9169de63dba022def22a630000d022def22a6300000000000007000000
[VMTAP] GOT_REPLICATION_FRAME
```

The `#` lines in this excerpt are notes of this page, not trace output. The "ASLR pointers" they mention are address-shaped values, as the next paragraph explains. In all 17 entry frames of the initial sync, the unused path bytes and the padding were zero (Trace 15, lines 14 to 30). The excerpt shows the last of them. The empty frame that ends the sync had 12 non-zero bytes of 65. The full trace prints them, and they spell `default-user`, the rest of the previous entry name. The daemon clears only the first byte of the name before it sends that frame, so those 12 bytes are left over from that name, not uninitialized stack data.

The raw capture in the qube received **`29/48` non-zero post-NUL + alignment-padding bytes**. They include x86_64 stack/canary/PIE-shaped words from a one-shot `qubesdb-write` invocation. Trace 15 recorded zero `libc`/`mmap` `0x7f..` pointers, and no `/proc/<pid>/maps` correlation or `qubesd` capture.

On 3 December 2026 a fresh live raw-vchan capture between dom0 and a qube, with the verified `11322` build, recorded **`26/45` leaked bytes pre-fix -> `0/45` post-fix**. It is [Trace 26][t26] ([9 Dec restore note](../../traces/README.md#post-fix-frontier-post-saturation-and-upstream-traces-2656)).

The upstream fix `qubes-db-4.3.4-1.fc41` (`current-testing`, PR [#86][pr86]) was also confirmed live on a strictly `rpm -V`-clean dom0, in [Trace 44](../../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt). The signed `4.3.4` binaries ran from a temporary directory in dom0 and were not installed. They sent `0/45` such bytes where `4.3.3` sent `26/45`, also when the client was still `4.3.3`. That run was assisted by hand: the dom0 QubesDB daemon of the qube was restarted for each run.

Three separate checks support these results. Disassembly of the shipped `/usr/lib64/libqubesdb.so` finds `0` calls to `memset`. MemorySanitizer and supplemental `-Wall -Werror` harnesses show `56/57` / `112` leaked bytes pre-fix -> `0` post-fix.

### <a name="scope-bound-no-rce-chain-with-h10-01"></a>Scope: no chain to code execution

The combined demonstrator in [`reproducers/H09-01-H10-01-live-chain/`](../../reproducers/H09-01-H10-01-live-chain/) explicitly tested whether this leak helps exploit a separate dom0 kernel use-after-free that the audit found. It found no such help: the leaked bytes held no kernel addresses or allocator state (`kernel_kaslr_or_heap_leak: false`), and the captured values looked like addresses of a dom0 userspace process.

## Technical details

### Root cause

`struct qdb_hdr` (`qubes-core-qubesdb/include/qubesdb.h:123-132`) is 72 bytes on x86_64:

| Bytes | Field |
|---|---|
| `0` | `uint8_t type` |
| `1..64` | `char path[64]` |
| `65..67` | 3 bytes of unnamed compiler alignment padding |
| `68..71` | `uint32_t data_len` |

Two defects combine across the dom0 client library and the daemon.

The client library builds the header on its stack and does not clear it. It copies only the path and its terminator, and then writes all 72 bytes to the daemon.

The daemon validates the header only up to the first terminator. Once the initial sync is done, it forwards all 72 bytes to the qube.

<details>
<summary>Functions and line numbers of both defects</summary>

The first defect is the uninitialized stack header in `libqubesdb.so` (`client/qdb-client.c:233, 667-688, 708-726, 753-755`). `qdb_write()` and `qdb__simple_cmd()` / `qdb_rm()` declare `struct qdb_hdr hdr;` on the stack without `memset(&hdr, 0, sizeof(hdr))`. So do `qdb_read()`, `qdb_list()`, `qdb_multiread()`, and the Python bindings `qdbpy_write`/`qdbpy_rm` in `python/qubesdb.c`.

These functions assign `hdr.type`, copy only `strlen(path) + 1` bytes via `strcpy(hdr.path, path)`, assign `hdr.data_len`, and `write()` all 72 bytes to the local dom0 daemon UNIX socket.

Disassembly of the live Qubes OS 4.3.2 library confirms zero `memset` calls: `sub $0x50, %rsp`, inline `strcpy` of `strlen+1` bytes, no `-ftrivial-auto-var-init=zero`. The library is `/usr/lib64/libqubesdb.so`, md5 `b70f00269c56774095a0c172f14cea8b`, identical to the R4.3.2 ISO RPM.

The second defect is the unchanged replication over vchan in `qubesdb-daemon` (`daemon/db-cmds.c:96-129, 395-432, 456-484, 786-820`). `handle_client_data()` reads all 72 bytes into `hdr`. `verify_hdr()` only ensures `hdr.path[63] = '\0'` (the audited upstream commit `0e21ba358084` rejects a non-NUL byte there instead) and validates bytes up to the first NUL terminator. That leaves `hdr.path[strlen(path)+1 .. 62]` and padding `[65..67]` untouched. With the 4.3.3 daemon, an entry name of `L` bytes therefore leaves `max(0, 62 - L) + 3` bytes uncleared, which is 65 minus the name length for names up to 62 bytes.

Once initial boot sync finishes (`d->remote_connected == 1`, `db-cmds.c:741`), `handle_write()` and `handle_rm()` replicate `(char *)hdr, sizeof(*hdr)` unchanged over vchan to the qube.

The same patch also clears header bytes in three smaller places. `request_full_db_sync()` (`daemon/db-cmds.c:871-879`) runs only in the daemon of a qube, and its header carries uninitialized stack bytes to dom0. In the Linux build, `qubesdb_fire_watches()` (`daemon/db-core.c:244-275`) fills every field of its header and leaves only the alignment padding unset. It sends that header to the local watch clients of whichever daemon runs the function. The end-of-data trailers (`daemon/db-cmds.c:589-593, 641-645`) reuse the header of the request, which by then carries the response type. The daemon clears only its length and its first path byte before sending the header back to the client that made the request. The other bytes come from that request or from the entry names just sent to the same client.

</details>

### Reachable triggers in default Qubes OS 4.3.2

The source shows that `qubesd` builds these headers in normal use. It writes or removes QubesDB entries whenever downstream qubes or disposables start or stop on a net qube such as `sys-net`, `sys-firewall` or `sys-whonix`. It also does so when runtime features, keyboard or mic entries change. The live captures used `qubesdb-write`.

A qube can also trigger a write on demand. This was verified in the source only. Closing the GUI vchan on port 6000 while keeping the QubesDB vchan on port 111 open forces a fresh dom0 `qubesdb-write` frame per reconnect. For `/qubes-keyboard` that frame carries 50 uninitialized bytes.

<details>
<summary>Code locations of these triggers</summary>

`qubesd` calls `untrusted_qdb.write()` / `.rm()` in these places, for example: `qubes/vm/mix/net.py:515-562` for `/connected-ips` and `/qubes-firewall/*`, `qubes/ext/gui.py:150,157`, `qubes/ext/vm_config.py:73,85` and `qubesguidaemon/mic.py:159,194,289-291`.

`qubes-guid` registers `vchan_register_at_eof(restart_guid)` (`qubes-gui-daemon/gui-daemon/xside.c:5313` / live `5348`). On restart it runs `/usr/bin/qubesdb-write -d <vmname> /qubes-keyboard ...` (`xside.c:5299-5304` / live `5334`).

</details>

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether the QubesDB bugs, and the unpacker and helper bugs checked with them, could let a qube take over the instruction pointer (`RIP`) of a program. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). On the entries it tested, the QubesDB leak copied 35 to 45 unzeroed stack and padding bytes out of a fixed 72-byte header. How many bytes leak depends on the length of the entry path, and the leak is a read-only disclosure with no memory write. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

`elf_cfg_check.py` ran across `qubesdb-daemon`, `libqubesdb.so` and 15 compiled `.o` objects. Thirteen of the objects have `0` dynamic indirect calls, among them `qdb-client.o`, `db-cmds.o`, `unpack.o`, `qfile-unpacker.o`, `qfile-dom0-unpacker.o`, `unicode.o`, `gptfixer.o`, `input-proxy-{sender,receiver}.o` and `qrexec-agent.o`. Of the other two, `db-core.o` has one, the watch callback of the daemon in `qubesdb_fire_watches`, and the Rust object is covered by `#![forbid(unsafe_code)]` instead.

In the tested cases, the unpacker, UTF-8, GPT, `parse_socket_ident`, `input-proxy` and `#![forbid(unsafe_code)]` `qubes-rpm-oxide` bugs did not divert `RIP`.

The mechanism suites `M2`/`M8` ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md)) and `M9`/`M11` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)) found `0` `%n` format strings and saw `AT_SECURE=1` scrub `LD_PRELOAD`. They also saw `O_CREAT | O_EXCL | O_NOFOLLOW` reject `.bashrc` and `/proc/self/mem` symlinks.

`72/72` `pc_guard` runs end with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class B: `0` dynamic indirect calls across 13 compiled `.o` objects, and `72/72` runs with `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-11-11322-qubesdb-unpacker-p5.md`](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-11-11322-qubesdb-unpacker-p5.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
```

</details>

A multi-step check also covered the chain from this stack leak to an ASLR-bypass attempt against a dom0 daemon ([chain proof](../../verification/pc-control-proofs/proofs/lane-23-chain-qrexec-qubesdb-gui-userspace.md), [Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)). Even when an oracle supplies exact target addresses, `qubesdb-daemon`, `qrexec-daemon`, `qubes-guid`, and `pacat-simple-vchan` report `PC_CONTROLLED = 0`.

The live traces of this leak captured a one-shot `qubesdb-write` helper. In normal operation `qubesd` writes via `libqubesdb.so`, and leaked `qubesd` addresses were not captured or tested.

## <a name="corrected-test-status-2-december-2026"></a>Corrections to this page

| Date | Correction |
|---|---|
| 2 December 2026 | A claimed live `0/48` result with a patched library is retracted as unverified. |
| 2 December 2026 | Further claimed live pointer captures are not counted as demonstrated. |
| 2 December 2026 | The strict sanitizer build stopped on upstream warnings and was not counted as a pass. |
| 3 December 2026 | The verified patch passes the strict builds and the live check. |
| 12 December 2026 | The upstream state was added: issue closed, fix merged and released in `v4.3.4`. |
| 15 December 2026 | The page gave 45 to 56 bytes as the general range. The count depends on the length of the entry name (see Technical details), and the entries tested leaked 35 to 56 uncleared bytes. |

The retracted claims came from a previous reviewer JSON. It described additional live `qubesdb-write`/Python pointer captures and a patched `LD_PRELOAD` `PASS_ZERO_LEAK` outcome. For those additional assertions, neither a raw console log nor a vchan capture from the qube was archived. So neither the extra captures nor a live `0/48` fix is counted as demonstrated here, and Trace 15 had no live patched-library/`LD_PRELOAD` capture.

[Trace 15][t15] shows the *pre-fix* `29/48` case. The live verification of 3 December, before and after the fix, is in [Trace 26][t26]. The source-bound sanitizer results are recorded separately in [`11322-qubesdb-build-and-test.log`][buildlog] and the [third-pass patch tests](../../patches/third-pass/verification.log).

The stricter build that this audit **requires** is `-Wall -Wextra -Werror -fsanitize=address,undefined`. On 2 December it stopped in unchanged upstream `daemon/db-cmds.c` on sign-comparison and unused-parameter warnings in *both* source trees. The warnings were not disabled, and that run is not counted as a strict pass.

Since 3 December 2026, [`11322-qubes-core-qubesdb-zero-hdr-{main,r43}.patch`](../../patches/verified/userspace-c/README.md) resolves the upstream `db-cmds.c` `-Wextra` warnings and the `qdb_hdr` zeroing cleanly. It passed FC41/FC44 `-Wall -Wextra -Werror` ASan/UBSan/MSan builds and the live raw-vchan check between dom0 and a qube on Qubes OS 4.3.2. The historical 2-Dec baseline script is [`verify_qdb_harness.py`](../../verification/maintainer-triage/verify_qdb_harness.py).

## Review records

<details>
<summary>The third-pass finding, its verifier verdict and the chain check (links)</summary>

The finding ID in the third-pass ledger is `H09-01`. The other finding named in the reproducer folder, `H10-01`, is the dom0 kernel use-after-free.

The hunter report is [`h09-stubdom-vchan-qdb`](../../verification/adversarial-review/third-pass/h09-stubdom-vchan-qdb-result.json). The records name the pairing of model families for the third pass, not the model of each step. The verifier from the opposite model family is [`v09-qubesdb-leak`](../../verification/adversarial-review/third-pass/v09-qubesdb-leak-verdict.json): `CONFIRMED_NON_QSB`, `MEDIUM`, 11 disproof attempts. The chain check `guest_to_dom0_rce: false` is in [`h09h10-chain`](../../verification/adversarial-review/third-pass/h09h10-chain-result.json).

The folder name `02-outside-threat-model-worth-fixing` is a catch-all for reports that are not bulletins. This page is here rather than in `01-in-qubes-threat-model-qsb/` solely because its standalone impact is below the strict bulletin bar of this repository.

</details>

[i11322]: https://github.com/QubesOS/qubes-issues/issues/11322
[pr86]: https://github.com/QubesOS/qubes-core-qubesdb/pull/86
[t15]: ../../traces/15-live-qubesdb-dom0-stack-aslr-leak.txt
[t26]: ../../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt
[buildlog]: ../../verification/verified-patches/userspace-c/11322-qubesdb-build-and-test.log

Models used: finding and verification by Claude Fable 5.2 or Claude Opus 5.5 paired with Gemini 4 Carbon or Gemini 4 Neon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
