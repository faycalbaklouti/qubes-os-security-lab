# QubesDB and qubes-linux-utils: first-pass test evidence

The first QubesDB and qubes-linux-utils hardening patches were tested on 29 November 2026. QubesDB shares dom0 and qube configuration. `qubes-linux-utils` handles partition tables and file copying. The tests are sanitizer harnesses and unit tests run on the lab host, not on a running Qubes OS system.

## Patch status

The first version of the QubesDB patch was withdrawn in the second review pass on 30 November 2026. Its limits applied jointly to writes from a qube and dom0, and the QubesDB harness below was built without `-Werror`. The file [`qubes-core-qubesdb.patch`](qubes-core-qubesdb.patch) now holds the rebuilt patch, and its evidence is in the [second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md). Two related fixes are open upstream: [qubes-core-qubesdb#88](https://github.com/QubesOS/qubes-core-qubesdb/pull/88) limits how much a qube can store in dom0, and [#89](https://github.com/QubesOS/qubes-core-qubesdb/pull/89) handles the allocation failure of F5.

[`qubes-linux-utils.patch`](qubes-linux-utils.patch) was neither changed nor retested in the second pass. It still applied to upstream with `git am` on 30 November 2026 ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)). Its fixes are not among the pull requests listed in [docs/submissions.md](../docs/submissions.md) on 18 December 2026.

## What was tested

The run was generated at 2026-11-29T22:05:21Z on the lab host with gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0. The sanitizer flags were `-Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer`. Each case runs in a forked process, so a sanitizer abort fails only that case. The raw logs stayed on the lab host and are not in this repository. The findings are from the first-pass source reports, [audit/phase1/qubesdb.md](../audit/phase1/qubesdb.md) and [audit/phase1/linux-utils.md](../audit/phase1/linux-utils.md).

Both fixes are commits on the branch `fix/security-hardening`:

- qubes-core-qubesdb: commit `8364db1f4987341fd3e391598c6da961f27ec367` on `main` at `0e21ba358084e873812e14065633cbc4d3cf6971`. The patch has 22278 bytes and the SHA-256 `40c2640079deb0fed39b38919cf890dd599b23b5167b5a9d63446fd2361ff4e6`.
- qubes-linux-utils: commit `6541d3f7c21e00f97aac08117e0e45edb1191962` on `main` at `a760ba7cd959279a9644a47e62c958d10375d600`. The patch has 25373 bytes and the SHA-256 `fe04f017a28b7124a84344d8260d3c5e38e7a899c4461fac95426a00fe243e58`.

The author is `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with the trailer `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`. Both patches pass `git apply --check` against `main`.

## Each finding

### qubes-core-qubesdb

#### F1: empty RM path

Fix: `qubesdb_remove()` returns 0 for empty path; `handle_rm()` answers QDB_RESP_ERROR. Test cases: F1 core remove rejects empty path; F1 RM with empty path returns error. Before the fix: ASan heap-buffer-overflow at db-core.c:165; NOENT instead of ERROR. After the fix: PASS.

#### F5: OOM in value replace

Fix: new value allocated and copied before old value is freed; NULL returns 0, DB unchanged. Test cases: F5 replace/insert under OOM. Before the fix: UBSan null pointer passed to memcpy at db-core.c:145. After the fix: PASS. A later fix for the same allocation failure in `qubesdb_write()`, [qubes-core-qubesdb#89](https://github.com/QubesOS/qubes-core-qubesdb/pull/89), is open.

#### F3: bodies on WATCH/UNWATCH/OK

Fix: client WATCH/UNWATCH with data drained and answered QDB_RESP_ERROR; vchan OK with data is fatal. Test cases: F3 WATCH/UNWATCH with body; F3 vchan OK with body. Before the fix: OK response, watch mutated, 4 bytes left unread; vchan returned 1. After the fix: PASS.

#### F9: memcpy(NULL, 0)

Fix: prefill copied only when data_len > 0. Test cases: F9 NULL zero-length prefill. Before the fix: UBSan null pointer passed as argument 2 at db-cmds.c:796. After the fix: PASS.

#### F10: unterminated path

Fix: `verify_hdr()` rejects a path without NUL instead of truncating. Test cases: F10 unterminated path rejected. Before the fix: truncated key written, OK response. After the fix: PASS.

### qubes-linux-utils

#### F1: table read error exit 0

Fix: `err(EXIT_IO, ...)`. Test cases: F1 table read error exits with EXIT_IO. Before the fix: exit 0. After the fix: PASS (exit 2).

#### F2: reversed extents

Fix: reject `StartingLBA > EndingLBA`. Test cases: F2 reversed extent rejected. Before the fix: GPT accepted. After the fix: PASS.

#### F4: check inside assert()

Fix: `check_gpt_header()` evaluated unconditionally, `errx(EXIT_CONSTRAINT)` before any write. Test cases: F4 invalid generated GPT not written (assert and NDEBUG builds). Before the fix: SIGABRT (asserts) / write attempted (NDEBUG). After the fix: PASS (exit 6, no write).

#### F6: dir leak / close(AT_FDCWD)

Fix: free `path_dup`; close only when `safe_dirfd != AT_FDCWD`. Test cases: F6 top-level and nested directory. Before the fix: close(AT_FDCWD); LeakSanitizer 13-byte leak. After the fix: PASS.

#### F7: negative errno

Fix: `do_exit(-rc, ...)`. Test cases: F7 invalid directory name reports EILSEQ. Before the fix: wire status was not EILSEQ. After the fix: PASS.

#### F12: prefix root names

Fix: exact length plus memcmp via `dirent_name_is()`. Test cases: F12 prefix of vmlinuz/initramfs/lost+found/firmware/uname. Before the fix: all five prefixes accepted. After the fix: PASS.

The control cases pass both before and after the fix: a valid RM, WATCH and UNWATCH without a body, a vchan OK without a body, a partial prefill, a 63-character key, a valid GPT and a single-sector GPT, a valid generated GPT, EILSEQ on a regular file, and the exact root names.

## qubes-core-qubesdb runs

The harness is `tests/regression/` (`make -C tests/regression check`). It links `daemon/db-cmds.c`, `db-core.c` and `buffer.c` with a scripted vchan stub, a socketpair client, and `-Wl,--wrap=malloc` to inject failures.

<details>
<summary>Before the fix: the tests of the fix commit, with the daemon sources at main</summary>

~~~
=================================================================
==36888==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x50200000004f at pc 0x619bf46251e8 bp 0x7ffce23a8f90 sp 0x7ffce23a8f80
SUMMARY: AddressSanitizer: heap-buffer-overflow ../../daemon/db-core.c:165 in qubesdb_remove
==36888==ABORTING
FAIL: F1 core remove rejects empty path (exit 1)
  check failed at qdb-regression.c:195: resp.type == QDB_RESP_ERROR
FAIL: F1 RM with empty path returns error (exit 3)
PASS: F1 RM exact and directory paths still work
../../daemon/db-core.c:145:9: runtime error: null pointer passed as argument 1, which is declared to never be null
FAIL: F5 replace under OOM keeps old value (exit 1)
../../daemon/db-core.c:145:9: runtime error: null pointer passed as argument 1, which is declared to never be null
FAIL: F5 insert under OOM leaves no entry (exit 1)
  check failed at qdb-regression.c:260: resp.type == QDB_RESP_ERROR
FAIL: F3 WATCH with body rejected and drained (exit 3)
  check failed at qdb-regression.c:276: resp.type == QDB_RESP_ERROR
FAIL: F3 UNWATCH with body rejected and drained (exit 3)
PASS: F3 WATCH/UNWATCH without body accepted
  check failed at qdb-regression.c:310: handle_vchan_data(&f.d) == 0
FAIL: F3 vchan OK with body is fatal (exit 3)
PASS: F3 vchan OK without body accepted
../../daemon/db-cmds.c:796:5: runtime error: null pointer passed as argument 2, which is declared to never be null
FAIL: F9 NULL zero-length prefill (exit 1)
PASS: F9 partial prefill
  check failed at qdb-regression.c:375: resp.type == QDB_RESP_ERROR
FAIL: F10 unterminated path rejected (exit 3)
PASS: F10 63-char terminated path accepted
5/14 passed
~~~

</details>

<details>
<summary>After the fix: the committed tree</summary>

~~~
../../daemon/db-cmds.c: In function ‘discard_data’:
../../daemon/db-cmds.c:287:31: warning: comparison of integer expressions of different signedness: ‘int’ and ‘long unsigned int’ [-Wsign-compare]
  287 |         data_to_read = amount < sizeof(buf) ? amount : sizeof(buf);
      |                               ^
../../daemon/db-cmds.c:287:47: warning: operand of ‘?:’ changes signedness from ‘int’ to ‘long unsigned int’ due to unsignedness of other operand [-Wsign-compare]
  287 |         data_to_read = amount < sizeof(buf) ? amount : sizeof(buf);
      |                                               ^~~~~~
../../daemon/db-cmds.c: In function ‘write_client_buffered’:
../../daemon/db-cmds.c:351:20: warning: comparison of integer expressions of different signedness: ‘int’ and ‘size_t’ {aka ‘long unsigned int’} [-Wsign-compare]
  351 |     while (written < size) {
      |                    ^
../../daemon/db-cmds.c: In function ‘handle_vchan_data’:
../../daemon/db-cmds.c:706:43: warning: comparison of integer expressions of different signedness: ‘int’ and ‘long unsigned int’ [-Wsign-compare]
  706 |         if (libvchan_data_ready(d->vchan) < sizeof(untrusted_hdr)) {
      |                                           ^
../../daemon/db-cmds.c: In function ‘handle_client_data’:
../../daemon/db-cmds.c:801:18: warning: comparison of integer expressions of different signedness: ‘int’ and ‘long unsigned int’ [-Wsign-compare]
  801 |     if (data_len > sizeof(hdr)) {
      |                  ^
../../daemon/db-cmds.c: In function ‘handle_client_connect’:
../../daemon/db-cmds.c:881:50: warning: unused parameter ‘d’ [-Wunused-parameter]
  881 | int handle_client_connect(struct db_daemon_data *d, struct client *client) {
      |                           ~~~~~~~~~~~~~~~~~~~~~~~^
../../daemon/db-cmds.c:881:68: warning: unused parameter ‘client’ [-Wunused-parameter]
  881 | int handle_client_connect(struct db_daemon_data *d, struct client *client) {
      |                                                     ~~~~~~~~~~~~~~~^~~~~~
PASS: F1 core remove rejects empty path
CMD_RM requires a non-empty path
PASS: F1 RM with empty path returns error
PASS: F1 RM exact and directory paths still work
malloc(3) failed
PASS: F5 replace under OOM keeps old value
malloc(3) failed
PASS: F5 insert under OOM leaves no entry
CMD_WATCH shouldn't have data field
PASS: F3 WATCH with body rejected and drained
CMD_UNWATCH shouldn't have data field
PASS: F3 UNWATCH with body rejected and drained
PASS: F3 WATCH/UNWATCH without body accepted
FATAL: OK packet contains some unexpected data
PASS: F3 vchan OK with body is fatal
PASS: F3 vchan OK without body accepted
PASS: F9 NULL zero-length prefill
PASS: F9 partial prefill
invalid message received from client 3
PASS: F10 unterminated path rejected
PASS: F10 63-char terminated path accepted
14/14 passed
~~~

</details>

Both harness builds exit 0 with the same 7 `-Wextra` warnings (`sign-compare` and `unused-parameter`) in unchanged lines of `db-cmds.c`:

~~~
../../daemon/db-cmds.c:287:31: warning: comparison of integer expressions of different signedness: ‘int’ and ‘long unsigned int’ [-Wsign-compare]
../../daemon/db-cmds.c:287:47: warning: operand of ‘?:’ changes signedness from ‘int’ to ‘long unsigned int’ due to unsignedness of other operand [-Wsign-compare]
../../daemon/db-cmds.c:351:20: warning: comparison of integer expressions of different signedness: ‘int’ and ‘size_t’ {aka ‘long unsigned int’} [-Wsign-compare]
../../daemon/db-cmds.c:706:43: warning: comparison of integer expressions of different signedness: ‘int’ and ‘long unsigned int’ [-Wsign-compare]
../../daemon/db-cmds.c:801:18: warning: comparison of integer expressions of different signedness: ‘int’ and ‘long unsigned int’ [-Wsign-compare]
../../daemon/db-cmds.c:881:50: warning: unused parameter ‘d’ [-Wunused-parameter]
../../daemon/db-cmds.c:881:68: warning: unused parameter ‘client’ [-Wunused-parameter]
~~~

The patched `daemon/db-cmds.c` and `daemon/db-core.c` also build with the daemon flags `-g -O2 -Wall -Werror`. The full daemon link was not run, because the host has no pkg-config file for libvchan.

## qubes-linux-utils runs

The tests are in `tests/unit/` (`make -C tests/unit check`). They cover gpt-test, gpt-test-ndebug (`-DNDEBUG`), unpack-test and genfs-test. Each one includes the C file under test and uses hooks for I/O, CRC and libext2fs.

<details>
<summary>Before the fix: the tests of the fix commit, with the sources at main</summary>

~~~
== gpt-test
PASS: valid GPT accepted
FAIL: F1 table read error exits with EXIT_IO (exit 0, expected exit 2)
  check failed at gpt-test.c:107: read_and_check_gpt(fd, 1, TEST_SECTOR_SIZE, TEST_SECTORS, false) == NULL
FAIL: F2 reversed extent rejected (exit 125, expected exit 0)
PASS: F2 single-sector extent accepted
gpt-test: ../../gptfixer/gpt.c:789: create_new_gpt: Assertion `check_gpt_header(&new_gpt->header, sector_to_write, sector_size, sectors, false) != 0' failed.
FAIL: F4 invalid generated GPT not written (signal 6, expected exit 6)
PASS: F4 valid generated GPT written
3/6 passed
== gpt-test-ndebug
PASS: valid GPT accepted
FAIL: F1 table read error exits with EXIT_IO (exit 0, expected exit 2)
  check failed at gpt-test.c:107: read_and_check_gpt(fd, 1, TEST_SECTOR_SIZE, TEST_SECTORS, false) == NULL
FAIL: F2 reversed extent rejected (exit 125, expected exit 0)
PASS: F2 single-sector extent accepted
FAIL: F4 invalid generated GPT not written (exit 99, expected exit 6)
PASS: F4 valid generated GPT written
3/6 passed
== unpack-test
  check failed at unpack-test.c:64: closed_at_fdcwd == 0
FAIL: F6 new top-level directory: no leak, AT_FDCWD not closed (exit 125, expected exit 0)
=================================================================
==41885==ERROR: LeakSanitizer: detected memory leaks
SUMMARY: AddressSanitizer: 13 byte(s) leaked in 1 allocation(s).
  check failed at unpack-test.c:80: __lsan_do_recoverable_leak_check() == 0
FAIL: F6 new nested directory: no leak, no fd leak (exit 125, expected exit 0)
  check failed at unpack-test.c:117: status_for_invalid_name(1, &exit_status) == EILSEQ
FAIL: F7 invalid directory name reports EILSEQ (exit 125, expected exit 0)
PASS: F7 invalid file name reports EILSEQ (control)
1/4 passed
== genfs-test
PASS: exact vmlinuz accepted
PASS: exact initramfs accepted
PASS: exact lost+found accepted
PASS: exact firmware accepted
PASS: exact uname accepted
FAIL: F12 prefix of vmlinuz rejected (exit 42, expected exit 1)
FAIL: F12 prefix of initramfs rejected (exit 42, expected exit 1)
FAIL: F12 prefix of lost+found rejected (exit 42, expected exit 1)
FAIL: F12 prefix of firmware rejected (exit 43, expected exit 1)
FAIL: F12 prefix of uname rejected (exit 43, expected exit 1)
5/10 passed
~~~

</details>

<details>
<summary>After the fix: the committed tree</summary>

~~~
In file included from gpt-test.c:51:
../../gptfixer/gpt.c:193:13: warning: ‘valid_sector_size’ defined but not used [-Wunused-function]
  193 | static bool valid_sector_size(uint32_t sector_size) {
      |             ^~~~~~~~~~~~~~~~~
== gpt-test
PASS: valid GPT accepted
gpt-test: Error reading partition table: Input/output error
PASS: F1 table read error exits with EXIT_IO
gpt-test: Starting LBA 1000 greater than ending LBA 100
PASS: F2 reversed extent rejected
PASS: F2 single-sector extent accepted
gpt-test: Partition table at sector offset 0x7FF has bad CRC
gpt-test: Generated GPT header failed validation, refusing to write it
PASS: F4 invalid generated GPT not written
PASS: F4 valid generated GPT written
6/6 passed
== gpt-test-ndebug
PASS: valid GPT accepted
gpt-test-ndebug: Error reading partition table: Input/output error
PASS: F1 table read error exits with EXIT_IO
gpt-test-ndebug: Starting LBA 1000 greater than ending LBA 100
PASS: F2 reversed extent rejected
PASS: F2 single-sector extent accepted
gpt-test-ndebug: Partition table at sector offset 0x7FF has bad CRC
gpt-test-ndebug: Generated GPT header failed validation, refusing to write it
PASS: F4 invalid generated GPT not written
PASS: F4 valid generated GPT written
6/6 passed
== unpack-test
PASS: F6 new top-level directory: no leak, AT_FDCWD not closed
PASS: F6 new nested directory: no leak, no fd leak
PASS: F7 invalid directory name reports EILSEQ
PASS: F7 invalid file name reports EILSEQ (control)
4/4 passed
== genfs-test
PASS: exact vmlinuz accepted
PASS: exact initramfs accepted
PASS: exact lost+found accepted
PASS: exact firmware accepted
PASS: exact uname accepted
genfs-test: Unexpected inode vmlinu found in root of file system
PASS: F12 prefix of vmlinuz rejected
genfs-test: Unexpected inode init found in root of file system
PASS: F12 prefix of initramfs rejected
genfs-test: Unexpected inode lost found in root of file system
PASS: F12 prefix of lost+found rejected
genfs-test: Unexpected inode firm found in root of file system
PASS: F12 prefix of firmware rejected
genfs-test: Unexpected inode 6.1 found in root of file system
PASS: F12 prefix of uname rejected
10/10 passed
~~~

</details>

The component builds run under `-fsanitize=address,undefined`: the real gptfixer, with asserts and with NDEBUG, qrexec-lib (the shared libraries plus validator-test, which runs), and genfs with its own `-Wall -Wextra -pedantic-errors` flags.

Before the fix:

~~~
gptfixer rc=0
gpt.c:193:13: warning: ‘valid_sector_size’ defined but not used [-Wunused-function]
gptfixer-ndebug rc=0
qrexec-lib+validator-test rc=0
genfs rc=0
~~~

After the fix:

~~~
gptfixer rc=0
gpt.c:193:13: warning: ‘valid_sector_size’ defined but not used [-Wunused-function]
gptfixer-ndebug rc=0
qrexec-lib+validator-test rc=0
genfs rc=0
~~~

Both runs and gpt-test-ndebug show one warning in the NDEBUG build: gptfixer uses `valid_sector_size()` only inside `assert()`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
