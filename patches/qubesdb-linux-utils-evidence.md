# QubesDB and qubes-linux-utils hardening: verification evidence

> **Second review pass (30 November 2026):** this file describes the first-pass versions. The first `qubes-core-qubesdb.patch` was withdrawn: its limits were shared between a qube's writes and dom0's own writes, and the QubesDB harness below was built without `-Werror`. The rebuilt patch and its evidence: [second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md). `qubes-linux-utils.patch` is unchanged in the second pass and was not re-tested in it; it still applies to current upstream with `git am` ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)).

Generated 2026-11-29T22:05:21Z on the AWS lab host with gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0.
Sanitizer flags: `-Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer`. Every test case runs in its own forked process, so a sanitizer abort fails only that case.
Raw logs: `/srv/qubes-lab/patches/logs/`.

## Commits

| Repository | Branch | Base (main) | Fix commit | Patch | Patch SHA-256 |
|---|---|---|---|---|---|
| qubes-core-qubesdb | fix/security-hardening | `0e21ba358084e873812e14065633cbc4d3cf6971` | `8364db1f4987341fd3e391598c6da961f27ec367` | `/srv/qubes-lab/patches/qubes-core-qubesdb.patch` (22278 bytes) | `40c2640079deb0fed39b38919cf890dd599b23b5167b5a9d63446fd2361ff4e6` |
| qubes-linux-utils | fix/security-hardening | `a760ba7cd959279a9644a47e62c958d10375d600` | `6541d3f7c21e00f97aac08117e0e45edb1191962` | `/srv/qubes-lab/patches/qubes-linux-utils.patch` (25373 bytes) | `fe04f017a28b7124a84344d8260d3c5e38e7a899c4461fac95426a00fe243e58` |

Author `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, trailer `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`. Both patches pass `git apply --check` against `main`.

## Defect to fix to test map

| Repo | Finding | Fix | Test case(s) | Pre-fix result | Post-fix |
|---|---|---|---|---|---|
| qubesdb | F1 empty RM path | `qubesdb_remove()` returns 0 for empty path; `handle_rm()` answers QDB_RESP_ERROR | F1 core remove rejects empty path; F1 RM with empty path returns error | ASan heap-buffer-overflow at db-core.c:165; NOENT instead of ERROR | PASS |
| qubesdb | F5 OOM in value replace | new value allocated and copied before old value is freed; NULL returns 0, DB unchanged | F5 replace/insert under OOM | UBSan null pointer passed to memcpy at db-core.c:145 | PASS |
| qubesdb | F3 bodies on WATCH/UNWATCH/OK | client WATCH/UNWATCH with data drained and answered QDB_RESP_ERROR; vchan OK with data is fatal | F3 WATCH/UNWATCH with body; F3 vchan OK with body | OK response, watch mutated, 4 bytes left unread; vchan returned 1 | PASS |
| qubesdb | F9 memcpy(NULL, 0) | prefill copied only when data_len > 0 | F9 NULL zero-length prefill | UBSan null pointer passed as argument 2 at db-cmds.c:796 | PASS |
| qubesdb | F10 unterminated path | `verify_hdr()` rejects a path without NUL instead of truncating | F10 unterminated path rejected | truncated key written, OK response | PASS |
| linux-utils | F1 table read error exit 0 | `err(EXIT_IO, ...)` | F1 table read error exits with EXIT_IO | exit 0 | PASS (exit 2) |
| linux-utils | F2 reversed extents | reject `StartingLBA > EndingLBA` | F2 reversed extent rejected | GPT accepted | PASS |
| linux-utils | F4 check inside assert() | `check_gpt_header()` evaluated unconditionally, `errx(EXIT_CONSTRAINT)` before any write | F4 invalid generated GPT not written (assert and NDEBUG builds) | SIGABRT (asserts) / write attempted (NDEBUG) | PASS (exit 6, no write) |
| linux-utils | F6 dir leak / close(AT_FDCWD) | free `path_dup`; close only when `safe_dirfd != AT_FDCWD` | F6 top-level and nested directory | close(AT_FDCWD); LeakSanitizer 13-byte leak | PASS |
| linux-utils | F7 negative errno | `do_exit(-rc, ...)` | F7 invalid directory name reports EILSEQ | wire status was not EILSEQ | PASS |
| linux-utils | F12 prefix root names | exact length plus memcmp via `dirent_name_is()` | F12 prefix of vmlinuz/initramfs/lost+found/firmware/uname | all five prefixes accepted | PASS |

Control cases (valid RM, WATCH/UNWATCH without body, vchan OK without body, partial prefill, 63-character key, valid and single-sector GPT, valid generated GPT, regular-file EILSEQ, exact root names) pass both before and after the fix.

## qubes-core-qubesdb

Harness: `tests/regression/` (`make -C tests/regression check`). It links daemon/db-cmds.c, db-core.c and buffer.c with a scripted vchan stub, a socketpair client, and `-Wl,--wrap=malloc` for failure injection.

### Pre-fix run (tests at fix commit, daemon sources at main)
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

### Post-fix run (committed tree)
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

### Compiler output

Harness build: exit 0 before and after the fix. It has the same 7 pre-existing -Wextra warnings in unmodified db-cmds.c lines (sign-compare, unused-parameter), so the fix adds no new warnings:
~~~
../../daemon/db-cmds.c:287:31: warning: comparison of integer expressions of different signedness: ‘int’ and ‘long unsigned int’ [-Wsign-compare]
../../daemon/db-cmds.c:287:47: warning: operand of ‘?:’ changes signedness from ‘int’ to ‘long unsigned int’ due to unsignedness of other operand [-Wsign-compare]
../../daemon/db-cmds.c:351:20: warning: comparison of integer expressions of different signedness: ‘int’ and ‘size_t’ {aka ‘long unsigned int’} [-Wsign-compare]
../../daemon/db-cmds.c:706:43: warning: comparison of integer expressions of different signedness: ‘int’ and ‘long unsigned int’ [-Wsign-compare]
../../daemon/db-cmds.c:801:18: warning: comparison of integer expressions of different signedness: ‘int’ and ‘long unsigned int’ [-Wsign-compare]
../../daemon/db-cmds.c:881:50: warning: unused parameter ‘d’ [-Wunused-parameter]
../../daemon/db-cmds.c:881:68: warning: unused parameter ‘client’ [-Wunused-parameter]
~~~
Daemon flags (`-g -O2 -Wall -Werror`) on the patched daemon/db-cmds.c and daemon/db-core.c: OK. The full daemon link was not run: the host has no libvchan pkg-config.

## qubes-linux-utils

Tests: `tests/unit/` (`make -C tests/unit check`). They cover gpt-test, gpt-test-ndebug (`-DNDEBUG`), unpack-test and genfs-test; each includes the C file under test and uses I/O/CRC/libext2fs hooks.

### Pre-fix run (tests at fix commit, sources at main)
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

### Post-fix run (committed tree)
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

### Compiler output: component builds under sanitizers

These are the real gptfixer (asserts and NDEBUG), qrexec-lib (shared libraries plus validator-test, which runs) and genfs (its own -Wall -Wextra -pedantic-errors flags) builds, with `-fsanitize=address,undefined`.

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
The single warning comes only from the NDEBUG gptfixer build: `valid_sector_size()` is used only inside assert(). It is identical before and after the fix, so the fix adds no new warnings. The unit-test build shows the same single warning for gpt-test-ndebug.
