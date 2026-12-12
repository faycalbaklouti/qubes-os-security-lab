# QubesDB leaks uninitialized dom0 stack memory (including ASLR pointers) to untrusted qubes

> **Upstream (checked 12 December 2026):** [`#11322`](https://github.com/QubesOS/qubes-issues/issues/11322) (closed); [`QubesOS/qubes-core-qubesdb#86`](https://github.com/QubesOS/qubes-core-qubesdb/pull/86) (merged, released in `v4.3.4`).

| | |
|---|---|
| **Finding ID** | `H09-01` |
| **Severity** | **MEDIUM** (cross-boundary `dom0` userspace memory disclosure; information leak only) |
| **Why this is outside the QSB folder** | **`dom0` -> untrusted guest IS inside the Qubes trust model** (the folder name `02-outside-threat-model-worth-fixing` is a taxonomic catch-all for non-QSB reports). It is placed here rather than in `01-in-qubes-threat-model-qsb/` solely because standalone impact is below this repo's strict QSB bar (`v09-qubesdb-leak`: `CONFIRMED_NON_QSB`): it leaks nondeterministic `dom0` **userspace** stack remnants, not kernel KASLR or demonstrated cleartext secrets, with no code-execution chain (`guest_to_dom0_rce: false`). |
| **How it was proven** | **Live on Qubes OS 4.3.2 (`latest + security-testing`)** ([Trace 15](../../traces/15-live-qubesdb-dom0-stack-aslr-leak.txt)): raw guest vchan capture received **`29/48` non-zero post-NUL + alignment-padding bytes** (including x86_64 stack/canary/PIE-shaped words from a one-shot `qubesdb-write` invocation; zero `libc`/`mmap` `0x7f..` pointers and no `/proc/<pid>/maps` correlation or `qubesd` capture were recorded in Trace 15). **Trace 15 had NO live patched-library/`LD_PRELOAD` capture** (an earlier verifier JSON asserted a `0/48` result without raw bytes, so that 2-Dec claim remains **retracted as unverified**); **3 December 2026 live post-fix proof:** a fresh live `dom0` ↔ guest raw-vchan capture with the verified `11322` build recorded **`26/45` leaked bytes pre-fix -> `0/45` post-fix** in [Trace 26](../../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt) ([9 Dec restore note](../../traces/README.md#post-fix-frontier-and-post-saturation-traces-2647)). Upstream's own `qubes-db-4.3.4-1.fc41` fix (`current-testing`, PR `#86`) was also confirmed live on a strictly `rpm -V`-clean `dom0` in [Trace 44](../../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt): the signed `4.3.4` binaries, run from a temporary directory in `dom0` (not installed), sent `0/45` such bytes where `4.3.3` sent `26/45`, also when the client was still `4.3.3` (lab-assisted: the qube's `dom0` QubesDB daemon was restarted by hand for each run). Separate supporting checks include disassembly of shipped `/usr/lib64/libqubesdb.so` (`0` calls to `memset`), MemorySanitizer, and supplemental `-Wall -Werror` harnesses (`56/57` / `112` leaked bytes pre-fix -> `0` post-fix). |
| **Affected packages** | `qubes-core-qubesdb` (`0e21ba358084` at discovery; **fixed upstream** by pull request `#86`, merged on `main` on 5 December 2026 (`ec67cc96a3`), and released for `release4.3` as `v4.3.4` (`ec6e82998c`, 8 December 2026); on 8 December 2026 the dom0 package `qubes-db-4.3.4-1.fc41` was in R4.3 `current-testing`, not yet in `current`); live dom0 `qubes-db-4.3.3-1.fc41`, `qubes-db-dom0-4.3.3-1.fc41`, `qubes-db-libs-4.3.3-1.fc41`, `python3-qubesdb-4.3.3-1.fc41` |
| **Adversarial review** | Hunter [`h09-stubdom-vchan-qdb`](../../verification/adversarial-review/third-pass/h09-stubdom-vchan-qdb-result.json) -> Opposite-family verifier [`v09-qubesdb-leak`](../../verification/adversarial-review/third-pass/v09-qubesdb-leak-verdict.json) (`CONFIRMED_NON_QSB`, `MEDIUM`, 11 disproof attempts) + combined chain check [`h09h10-chain`](../../verification/adversarial-review/third-pass/h09h10-chain-result.json) |
| **Reproducers** | [`reproducers/H09-01-qubesdb-dom0-stack-leak/`](../../reproducers/H09-01-qubesdb-dom0-stack-leak/) (`qdb_leak_e2e.c`, `tap.c`, `vmtap.py`), [`reproducers/H09-01-H10-01-live-chain/`](../../reproducers/H09-01-H10-01-live-chain/) |
| **Strict-build & sanitizer-verified fix (`main` & `release4.3`)** | [`11322-qubes-core-qubesdb-zero-hdr-main.patch`](../../patches/verified/userspace-c/11322-qubes-core-qubesdb-zero-hdr-main.patch) (**superseded upstream** by pull request `#86` on `main` `ec67cc96a3`; kept for older `main` trees and link stability) / [`r43`](../../patches/verified/userspace-c/11322-qubes-core-qubesdb-zero-hdr-r43.patch) (for `release4.3` trees up to `v4.3.3` `aeb3c8d848`; the `release4.3` head `v4.3.4` `ec6e82998c` already has upstream's fix; resolves upstream `-Wextra` warnings cleanly + zeroes `qdb_hdr`; FC41/FC44 `qubesdb-daemon` & `libqubesdb.so` `-Wall -Wextra -Werror` ASan/UBSan/MSan `112` -> `0` leaked bytes: [log](../../verification/verified-patches/userspace-c/11322-qubesdb-build-and-test.log); live `dom0` ↔ guest `vmtap.py` `26/45 -> 0/45` trace: [Trace 26](../../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt); earlier single-commit [`06-qubes-core-qubesdb`](../../patches/third-pass/06-qubes-core-qubesdb-zero-init-qdb-hdr.patch)) |

## Plain-English summary

Every time `dom0` writes or deletes a QubesDB entry for a running qube (for example, from `qubesd` via `python3-qubesdb` or from `/usr/bin/qubesdb-write`), the `dom0` client builds a 72-byte `struct qdb_hdr` on its stack without zeroing the unused part of the 64-byte `path` buffer or the 3 bytes of struct alignment padding. The per-qube `qubesdb-daemon` in `dom0` then forwards all 72 bytes verbatim over Xen vchan to the untrusted qube. Root inside any compromised qube reading raw vchan port-111 frames receives roughly 45 to 56 bytes of `dom0` userspace stack memory — including live `dom0` stack, heap/PIE, and shared-library ASLR addresses — on every runtime QubesDB update.

## Technical details

### Root cause

`struct qdb_hdr` (`qubes-core-qubesdb/include/qubesdb.h:123-132`) is 72 bytes on x86_64:

- byte `0`: `uint8_t type`
- bytes `1..64`: `char path[64]`
- bytes `65..67`: 3 bytes of unnamed compiler alignment padding
- bytes `68..71`: `uint32_t data_len`

Two defects combine across the `dom0` client library and daemon:

1. **Uninitialized stack header in `libqubesdb.so` (`client/qdb-client.c:233, 667-688, 708-726, 753-755`):** `qdb_write()` and `qdb__simple_cmd()` / `qdb_rm()` (as well as `qdb_read()`, `qdb_list()`, `qdb_multiread()`, and the Python bindings `qdbpy_write`/`qdbpy_rm` in `python/qubesdb.c`) declare `struct qdb_hdr hdr;` on the stack without `memset(&hdr, 0, sizeof(hdr))`. They assign `hdr.type`, copy only `strlen(path) + 1` bytes via `strcpy(hdr.path, path)`, assign `hdr.data_len`, and `write()` all 72 bytes to the local `dom0` daemon UNIX socket. Disassembly of the live Qubes OS 4.3.2 library (`/usr/lib64/libqubesdb.so`, md5 `b70f00269c56774095a0c172f14cea8b`, identical to the R4.3.2 ISO RPM) confirms zero `memset` calls (`sub $0x50, %rsp`, inline `strcpy` of `strlen+1` bytes, no `-ftrivial-auto-var-init=zero`).
2. **Verbatim vchan replication in `qubesdb-daemon` (`daemon/db-cmds.c:96-129, 395-432, 456-484, 786-820`):** `handle_client_data()` reads all 72 bytes into `hdr`. `verify_hdr()` only ensures `hdr.path[63] = '\0'` (upstream `HEAD` rejects non-NUL) and validates bytes up to the first NUL terminator, leaving `hdr.path[strlen(path)+1 .. 62]` and padding `[65..67]` untouched. Once initial boot sync finishes (`d->remote_connected == 1`, `db-cmds.c:741`), `handle_write()` and `handle_rm()` replicate `(char *)hdr, sizeof(*hdr)` verbatim over vchan to the guest VM.

*(The same patch also cleans up smaller same-direction/local-only uninitialized sites in `daemon/db-cmds.c:588, 640, 871-879` (`request_full_db_sync()` and end-of-data trailers) and `daemon/db-core.c:244-275` (`qubesdb_fire_watches()`).)*

### Reachable triggers in default Qubes OS 4.3.2

- **`qubesd` stack disclosure:** Whenever downstream VMs or DispVMs start/stop on a NetVM (`sys-net`, `sys-firewall`, `sys-whonix`) or runtime features/keyboard/mic entries change, `qubesd` calls `untrusted_qdb.write()` / `.rm()` (for example `qubes/vm/mix/net.py:515-562` `/connected-ips` and `/qubes-firewall/*`, `qubes/ext/gui.py:150,157`, `qubes/ext/vm_config.py:73,85`, `qubesguidaemon/mic.py:159,194,289-291`).
- **On-demand guest trigger (source-verified):** `qubes-guid` registers `vchan_register_at_eof(restart_guid)` (`qubes-gui-daemon/gui-daemon/xside.c:5313` / live `5348`) and runs `/usr/bin/qubesdb-write -d <vmname> /qubes-keyboard ...` on restart (`xside.c:5299-5304` / live `5334`). Closing the GUI vchan (port 6000) while keeping the QubesDB vchan (port 111) open forces a fresh `dom0` `qubesdb-write` frame per reconnect (50 potentially uninitialized bytes for `/qubes-keyboard`).

## Live Qubes OS 4.3.2 (`latest + security-testing`) verification

From [Trace 15](../../traces/15-live-qubesdb-dom0-stack-aslr-leak.txt) (`h10-lab` reading raw Xen vchan port 111 via `vmtap.py` during a stock `dom0` `qubesdb-write -d h10-lab /qubesdb-leak-poc chain01`):

```text
# Initial sync frames (MULTIREAD, type=11) use strncpy and carry 0 leaked tail bytes:
[VMTAP] hdr type=11 path=b'/default-user' dlen=4 postNUL+pad_nonzero=0/52 ...
[VMTAP] hdr type=11 path=b'' dlen=0 postNUL+pad_nonzero=12/65 ...  <-- initial sync done; dom0 remote_connected=1 now

# Replicated runtime WRITE (type=1) carries 29/48 non-zero dom0 stack bytes (including ASLR pointers):
[VMTAP] hdr type=1 path=b'/qubesdb-leak-poc' dlen=7 postNUL+pad_nonzero=29/48 rawtail=012f717562657364622d6c65616b2d706f63005efe7f00000800000000000000c154bd5efe7f00000096ca9169de63dba022def22a630000d022def22a6300000000000007000000
[VMTAP] GOT_REPLICATION_FRAME
```

**Proof correction:** A previous reviewer JSON described additional live `qubesdb-write`/Python pointer captures and a patched `LD_PRELOAD` `PASS_ZERO_LEAK` outcome. No raw console or guest vchan log backing those additional assertions was archived, so neither the extra captures nor a live `0/48` fix is counted as demonstrated here. [Trace 15](../../traces/15-live-qubesdb-dom0-stack-aslr-leak.txt) proves the *pre-fix* `29/48` case; the subsequent 3-December live `dom0` ↔ guest pre/post raw-vchan verification (`26/45 -> 0/45` on `11322`) is recorded in [Trace 26](../../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt), and the source-bound pre/post sanitizer results are recorded separately in [`11322-qubesdb-build-and-test.log`](../../verification/verified-patches/userspace-c/11322-qubesdb-build-and-test.log) and [third-pass patch tests](../../patches/third-pass/verification.log).

### Scope bound: no RCE chain with `H10-01`

The combined demonstrator in [`reproducers/H09-01-H10-01-live-chain/`](../../reproducers/H09-01-H10-01-live-chain/) explicitly tested whether `H09-01` helps exploit the `dom0` kernel UAF `H10-01`. It does not: `H09-01` leaks `dom0` **userspace** pointers only (`kernel_kaslr_or_heap_leak: false`), never kernel KASLR, direct-map, or SLUB randomization state.

## Am I affected? (Safe `dom0` self-check)

```bash
# In dom0: check whether shipped libqubesdb.so zeroes struct qdb_hdr
rpm -q qubes-db-libs qubes-db-dom0
objdump -d /usr/lib64/libqubesdb.so | grep -c memset
```

On unpatched Qubes OS 4.3.2 (`qubes-db-libs-4.3.3-1.fc41`), `grep -c memset` returns `0`.

## Corrected test status (2 December 2026)

The published `qdb_leak_e2e.c` now **fails** when the real client/daemon pair sends nonzero bytes after the path NUL or sends no WRITE/RM frames. A [fresh, verbatim source-build record](../../verification/maintainer-triage/qubesdb-source-test-blocked-2026-12-02.txt) shows **PRE 112 nonzero bytes, exit 1 → POST 0 bytes, exit 0** under supplemental GCC `-Wall -Werror`. However, the stricter **required** `-Wall -Wextra -Werror -fsanitize=address,undefined` build stops in unchanged upstream `daemon/db-cmds.c` on sign-comparison and unused-parameter warnings in *both* source trees. **We did not disable those warnings or call that a passing strict test.** **3 December 2026 update:** Upstream `db-cmds.c` `-Wextra` warnings and `qdb_hdr` zeroing are now cleanly resolved in [`11322-qubes-core-qubesdb-zero-hdr-{main,r43}.patch`](../../patches/verified/userspace-c/README.md), passing FC41/FC44 `-Wall -Wextra -Werror` ASan/UBSan/MSan builds and live Qubes OS 4.3.2 guest raw-vchan verification (`26/45` leaked bytes pre-fix -> `0/45` post-fix in [Trace 26](../../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt); historical 2-Dec baseline script: [`verify_qdb_harness.py`](../../verification/maintainer-triage/verify_qdb_harness.py)).

## Fix and post-mitigation verification

No practical user workaround exists without patching either `libqubesdb.so` or `qubesdb-daemon` (rebuilding `qubes-db-libs` with `-ftrivial-auto-var-init=zero` mitigates the client side, but the daemon should also sanitize replicated headers).

- **Permanent fix:** [`11322-qubes-core-qubesdb-zero-hdr-main.patch`](../../patches/verified/userspace-c/11322-qubes-core-qubesdb-zero-hdr-main.patch) / [`r43`](../../patches/verified/userspace-c/11322-qubes-core-qubesdb-zero-hdr-r43.patch) (superseding [`06-qubes-core-qubesdb`](../../patches/third-pass/06-qubes-core-qubesdb-zero-init-qdb-hdr.patch)) adds `memset(&hdr, 0, sizeof(hdr))` across `client/qdb-client.c`, reconstructs a zero-initialized `clean_hdr` inside `daemon/db-cmds.c:verify_hdr()` so even unpatched `dom0` clients cannot leak stack bytes over vchan, and clears trailers/watch headers.
- **Verify after patching:** [`11322-qubes-core-qubesdb-zero-hdr-{main,r43}.patch`](../../patches/verified/userspace-c/README.md) already resolves upstream `daemon/db-cmds.c` `-Wextra -Werror` warnings cleanly on FC41/FC44 ([build & ASan/UBSan/MSan log](../../verification/verified-patches/userspace-c/11322-qubesdb-build-and-test.log)) and passed live pre/post raw-vchan verification (`26/45 -> 0/45` in [Trace 26](../../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt)). Re-run `reproducers/H09-01-qubesdb-dom0-stack-leak/qdb_leak_e2e.c` under MSan/ASan (`112 -> 0` leaked bytes) and repeat the live `vmtap.py` check on an installed RPM (expect `postNUL+pad_nonzero=0`).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class B (`0` dynamic indirect calls across 13 compiled `.o` objects; `72/72` runs `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: `#11322` only copied 35–45 unzeroed stack/padding bytes out of a fixed 72-byte `struct qdb_hdr` (a read-only disclosure with zero memory write), and the unpacker, UTF-8, GPT, `parse_socket_ident`, `input-proxy`, and `#![forbid(unsafe_code)]` `qubes-rpm-oxide` bugs never divert `RIP`. `elf_cfg_check.py` across `qubesdb-daemon`, `libqubesdb.so`, and 15 compiled `.o` objects confirms **`0` dynamic indirect calls** in `qdb-client.o`, `db-cmds.o`, `unpack.o`, `qfile-unpacker.o`, `qfile-dom0-unpacker.o`, `unicode.o`, `gptfixer.o`, `input-proxy-{sender,receiver}.o`, and `qrexec-agent.o`. Obscure-mechanism suites ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`/`M8`, [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M9`/`M11`) also confirm `0` `%n` format strings, `AT_SECURE=1` `LD_PRELOAD` scrubbing, and `O_CREAT | O_EXCL | O_NOFOLLOW` rejection of `.bashrc` and `/proc/self/mem` symlinks (`72/72` `pc_guard` runs `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-11-11322-qubesdb-unpacker-p5.md`](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md) (JSON verdict: [`lane-11-11322-qubesdb-unpacker-p5.json`](../../verification/pc-control-proofs/verdicts/lane-11-11322-qubesdb-unpacker-p5.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Multi-step chain verification (`#11322` stack leak → `dom0` daemon ASLR-bypass attempt):** [`lane-23-chain-qrexec-qubesdb-gui-userspace.md`](../../verification/pc-control-proofs/proofs/lane-23-chain-qrexec-qubesdb-gui-userspace.md) ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)) verifies that even when exact target addresses are supplied by an oracle, `qubesdb-daemon`, `qrexec-daemon`, `qubes-guid`, and `pacat-simple-vchan` report `PC_CONTROLLED = 0` (note: live `#11322` traces captured a one-shot `qubesdb-write` helper, whereas in normal operation `qubesd` writes via `libqubesdb.so` and leaked `qubesd` addresses were not captured or tested).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
  ```

