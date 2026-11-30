# split-gpg / split-gpg2 / gpg-sign hardening: verification evidence

> **Second review pass (30 November 2026):** this file describes the first-pass versions. `qubes-app-linux-split-gpg.patch` was rebuilt on upstream 2.0.88, after upstream fixed the header-read bug itself, and now holds only the trust-option change ([second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md)). `qubes-app-linux-split-gpg2.patch` and `qubes-app-linux-gpg-sign.patch` are unchanged in the second pass and were not re-tested in it; they still apply with `git am` ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)).

Source report: /srv/qubes-lab/reports/phase2/split-gpg.md (F1-F8). Host: <redacted-ip>, gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, Python 3.12.3, gpg (GnuPG) 2.4.4.
Raw logs: /srv/qubes-lab/patches/logs/.

## Commits (branch fix/security-hardening)

| Repository | Base (main) | Fix commit | Findings | Patch |
|---|---|---|---|---|
| qubes-app-linux-split-gpg | 36bffc2 | 6707eea8b21d5c6da1b5abf404c5ec5ab512e494 | F1, F2 | /srv/qubes-lab/patches/qubes-app-linux-split-gpg.patch |
| qubes-app-linux-split-gpg2 | 506ed5d | dcb9db5681dd5a138f44cfd93b47ddc1b3741daf | F3-F7 | /srv/qubes-lab/patches/qubes-app-linux-split-gpg2.patch |
| qubes-app-linux-gpg-sign | 22cf787 | af069f396488e739f3c3ecf977318c05c520795b | F8 | /srv/qubes-lab/patches/qubes-app-linux-gpg-sign.patch |

Each patch was checked with `git apply --check` against a clean checkout of main.

## qubes-app-linux-split-gpg

Fixes: F1, an EINTR-safe `read_all()` byte-pointer helper for frame headers and data in `src/multiplex.c`, plus `%d` -> `%u`. F2, `opt_trusted_key` removed from `gpg_allowed_options[]` and from `gpg-client-wrapper`, and `--trust-model` limited to always|pgp|classic|direct|auto in `src/gpg-common.c`.

Tests: `make -C src check` runs `src/test-multiplex.c` (built with `-Wall -Wextra -Werror -fsanitize=address,undefined -U_FORTIFY_SOURCE`; SOCK_SEQPACKET socketpair, header split at k=1..7, different payload lengths per frame) and `src/test-trust-options.sh` (real gpg-client/gpg-server through a stub qrexec client using QREXEC_CLIENT_PATH and a temporary backend GNUPGHOME).

### F1 pre-fix (ASan, multiplex.c at main)
~~~
==61869==ERROR: AddressSanitizer: stack-buffer-overflow on address 0x7dddeedff028 at pc 0x7dddf3a79d69 bp 0x7dddef9fdc00 sp 0x7dddef9fd3b8
WRITE of size 7 at 0x7dddeedff028 thread T1
    #1 0x61bee4c3682a in process_in /srv/qubes-lab/repos/qubes-app-linux-split-gpg/src/multiplex.c:91
    [32, 40) 'untrusted_hdr' (line 83) <== Memory access at offset 40 overflows this variable
SUMMARY: AddressSanitizer: stack-buffer-overflow ../../../../src/libsanitizer/sanitizer_common/sanitizer_common_interceptors.inc:978 in read
FAIL: process_in did not exit cleanly (status 0x100)
FAIL: payload mismatch (expected 889 bytes, got 0)
exit=1
~~~

### F2 pre-fix (gpg-common.c at main)
~~~
PASS: third-party signature is TRUST_UNDEFINED before any trust option
FAIL: --trusted-key not rejected (exit 0): gpg: key 8AEF7ECECB6ED2FA marked as ultimately trusted
FAIL: --trusted-key= not rejected (exit 0): 
FAIL: third-party signature is 'TRUST_ULTIMATE' after --trusted-key attempts, expected TRUST_UNDEFINED
FAIL: --trust-model tofu not rejected (exit 0): 
FAIL: --trust-model=tofu+pgp not rejected (exit 0): 
FAIL: backend tofu.db was created
PASS: --trust-model always accepted
PASS: --trust-model pgp accepted
PASS: --trust-model classic accepted
PASS: --trust-model direct accepted
PASS: --trust-model auto accepted
PASS: third-party signature is TRUST_UNDEFINED at end of test
6 check(s) failed
exit=1
~~~

### Post-fix: make -C src check
~~~
cc -Wall -Wextra -Werror -O -g -fPIC -pthread   -c -o gpg-client.o gpg-client.c
cc -Wall -Wextra -Werror -O -g -fPIC -pthread   -c -o multiplex.o multiplex.c
cc -Wall -Wextra -Werror -O -g -fPIC -pthread   -c -o gpg-common.o gpg-common.c
cc -Wall -Wextra -Werror -O -g -fPIC -pthread   -c -o gpg-list-options.o gpg-list-options.c
cc   gpg-client.o multiplex.o gpg-common.o gpg-list-options.o  -pthread -fPIC -o gpg-client
cc -Wall -Wextra -Werror -O -g -fPIC -pthread   -c -o gpg-server.o gpg-server.c
cc   gpg-server.o multiplex.o gpg-common.o gpg-list-options.o  -pthread -fPIC -o gpg-server
cc -Wall -Wextra -Werror -O1 -g -U_FORTIFY_SOURCE -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=undefined -pthread -o test-multiplex test-multiplex.c multiplex.c
./test-multiplex
EOF
PASS: 7 frames with headers split at k=1..7 delivered intact
./test-trust-options.sh
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
PASS: third-party signature is TRUST_UNDEFINED before any trust option
PASS: --trusted-key rejected (exit 1)
PASS: --trusted-key= rejected (exit 1)
PASS: third-party signature is TRUST_UNDEFINED after --trusted-key attempts
PASS: --trust-model tofu rejected (exit 1)
PASS: --trust-model=tofu+pgp rejected (exit 1)
PASS: backend tofu.db not created
PASS: --trust-model always accepted
PASS: --trust-model pgp accepted
PASS: --trust-model classic accepted
PASS: --trust-model direct accepted
PASS: --trust-model auto accepted
PASS: third-party signature is TRUST_UNDEFINED at end of test
all trust-option checks passed
exit=0
~~~

Warnings in post-fix build and test build: 0. The regular build uses -Werror and the test build uses -Wall -Wextra -Werror.

## qubes-app-linux-split-gpg2

Fixes in `splitgpg2/__init__.py`: F3, `char[1:3]` in `estream_unescape`. F4, curve allow-list checked before the `nocomp` early return. F5, `await self.client_writer.drain()` after each command and each passed-through D/S line. F6, a `closed` flag set in `close()`, with the command loop stopping on it. F7, `truncate_escaped()` shortens the UID on a UTF-8 boundary, marked with '...', so the escaped SETKEYDESC line stays at most MAX_LINE_LENGTH with the fingerprints intact; the length guard is kept.

Tests: `splitgpg2/test_hardening.py` (no agent needed; test_002 is a positive control and passes in both runs).

### Pre-fix (test_hardening.py against __init__.py at main)
~~~
splitgpg2/test_hardening.py::TC_Hardening::test_000_estream_unescape FAILED [ 16%]
splitgpg2/test_hardening.py::TC_Hardening::test_001_keygen_nocomp_unknown_curve FAILED [ 33%]
splitgpg2/test_hardening.py::TC_Hardening::test_002_keygen_nocomp_known_curve PASSED [ 50%]
splitgpg2/test_hardening.py::TC_Hardening::test_003_client_write_backpressure FAILED [ 66%]
splitgpg2/test_hardening.py::TC_Hardening::test_004_no_commands_after_filtered FAILED [ 83%]
splitgpg2/test_hardening.py::TC_Hardening::test_005_setkeydesc_long_uid FAILED [100%]
E               AssertionError: b'work\x03 ops' != b'work: ops'
E               AssertionError: Filtered not raised
E       AssertionError: 84480 not less than or equal to 16387
E           AssertionError: Expected 'request_timer' to not have been called. Called 2 times.
E           AssertionError: BUG: About to send too long line to agent!
========================= 5 failed, 1 passed in 0.18s ==========================
exit=1
~~~

### Baseline full suite at main (before the change)
~~~
.........s.................                                              [100%]
26 passed, 1 skipped in 9.40s
~~~

### Post-fix full suite: python3 -m pytest -v -W error::RuntimeWarning splitgpg2/
~~~
splitgpg2/test_hardening.py::TC_Hardening::test_000_estream_unescape PASSED [  3%]
splitgpg2/test_hardening.py::TC_Hardening::test_001_keygen_nocomp_unknown_curve PASSED [  6%]
splitgpg2/test_hardening.py::TC_Hardening::test_002_keygen_nocomp_known_curve PASSED [  9%]
splitgpg2/test_hardening.py::TC_Hardening::test_003_client_write_backpressure PASSED [ 12%]
splitgpg2/test_hardening.py::TC_Hardening::test_004_no_commands_after_filtered PASSED [ 15%]
splitgpg2/test_hardening.py::TC_Hardening::test_005_setkeydesc_long_uid PASSED [ 18%]
splitgpg2/test_server.py::TC_Server::test_000_handshake PASSED           [ 21%]
splitgpg2/test_server.py::TC_Server::test_001_genkey PASSED              [ 24%]
splitgpg2/test_server.py::TC_Server::test_002_list_keys PASSED           [ 27%]
splitgpg2/test_server.py::TC_Server::test_003_gen_and_list PASSED        [ 30%]
splitgpg2/test_server.py::TC_Server::test_004_sign PASSED                [ 33%]
splitgpg2/test_server.py::TC_Server::test_005_decrypt PASSED             [ 36%]
splitgpg2/test_server.py::TC_Server::test_006_sign_encrypt PASSED        [ 39%]
splitgpg2/test_server.py::TC_Server::test_007_sign_detached PASSED       [ 42%]
splitgpg2/test_server.py::TC_Server::test_008_export_secret_deny PASSED  [ 45%]
splitgpg2/test_server.py::TC_Server::test_009_genkey_with_pinentry SKIPPED [ 48%]
splitgpg2/test_server.py::TC_Server::test_010_genkey_deny PASSED         [ 51%]
splitgpg2/test_server.py::TC_Server::test_011_genkey_passphrase_empty PASSED [ 54%]
splitgpg2/test_server.py::TC_Server::test_012_genkey_passphrase_non_empty PASSED [ 57%]
splitgpg2/test_server.py::TC_Server::test_013_genkey_bad_algorithm PASSED [ 60%]
splitgpg2/test_server.py::TC_Server::test_014_option_xauthority_allowed PASSED [ 63%]
splitgpg2/test_server.py::TC_Config::test_000_basic PASSED               [ 66%]
splitgpg2/test_server.py::TC_Config::test_001_per_client_gpghome PASSED  [ 69%]
splitgpg2/test_server.py::TC_Config::test_002_invalid PASSED             [ 72%]
splitgpg2/test_server.py::TC_Config::test_003_option_typo PASSED         [ 75%]
splitgpg2/test_server.py::TC_Config::test_004_multiple_files PASSED      [ 78%]
splitgpg2/test_server.py::TC_Config::test_010_gpghome PASSED             [ 81%]
splitgpg2/test_server.py::TC_Config::test_013_primary_key_not_exported PASSED [ 84%]
splitgpg2/test_termination.py::TC_Termination::test_000_bye PASSED       [ 87%]
splitgpg2/test_termination.py::TC_Termination::test_001_close PASSED     [ 90%]
splitgpg2/test_termination.py::TC_Termination::test_002_filterd PASSED   [ 93%]
splitgpg2/test_termination.py::TC_Termination::test_003_agent_kill PASSED [ 96%]
splitgpg2/test_termination.py::TC_Termination::test_004_test_self_test PASSED [100%]
======================== 32 passed, 1 skipped in 10.65s ========================
exit=0
~~~

test_009_genkey_with_pinentry is skipped in both the baseline and post-fix runs; the skip predates this change. Warnings in the post-fix run: 0.

## qubes-app-linux-gpg-sign

Fix: F8. `qubes-gpg-signer.c` no longer case-folds a-f; any non-[0-9A-F] character exits 16 before gpg runs. README documents the upper-case requirement.

Tests: `make check` builds the signer with `-Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=undefined` and runs `test-signer.sh`, which uses a stub gpg first in PATH and invokes the signer as qubes.GpgBinarySign.

### Pre-fix (qubes-gpg-signer.c at main)
~~~
mkdir -p -m 0700 -- _build/test
cc -Wall -Wextra -Werror -O1 -g -D_GNU_SOURCE -fno-omit-frame-pointer \
	-fsanitize=address,undefined -fno-sanitize-recover=undefined -o _build/test/qubes-gpg-signer qubes-gpg-signer.c
./test-signer.sh _build/test/qubes-gpg-signer
PASS: upper-case fingerprint accepted, gpg called with --local-user 0123456789ABCDEF0123456789ABCDEF01234567!
FAIL: 0123456789abcdef0123456789abcdef01234567 gave exit 0, gpg was executed
FAIL: 0123456789ABCDEf0123456789ABCDEF01234567 gave exit 0, gpg was executed
FAIL: 0123456789aBcDeF0123456789AbCdEf01234567 gave exit 0, gpg was executed
3 check(s) failed
make: *** [Makefile:38: check] Error 1
exit=2
~~~

### Post-fix
~~~
mkdir -p -m 0700 -- _build/test
cc -Wall -Wextra -Werror -O1 -g -D_GNU_SOURCE -fno-omit-frame-pointer \
	-fsanitize=address,undefined -fno-sanitize-recover=undefined -o _build/test/qubes-gpg-signer qubes-gpg-signer.c
./test-signer.sh _build/test/qubes-gpg-signer
PASS: upper-case fingerprint accepted, gpg called with --local-user 0123456789ABCDEF0123456789ABCDEF01234567!
PASS: 0123456789abcdef0123456789abcdef01234567 rejected with exit 16
PASS: 0123456789ABCDEf0123456789ABCDEF01234567 rejected with exit 16
PASS: 0123456789aBcDeF0123456789AbCdEf01234567 rejected with exit 16
all signer checks passed
exit=0
~~~

Upstream `make` warnings before and after the change are identical: one pre-existing `_FORTIFY_SOURCE` redefinition note from the Makefile's own flags on Ubuntu gcc. The sanitizer test build has no warnings under -Werror.
~~~
<command-line>: warning: "_FORTIFY_SOURCE" redefined
~~~

## Follow-ups (outside F1-F8 scope, not changed)

- `src/gpg-server.c:38` still reads the 1028-byte command header with one unlooped read(2). It fails closed on a short read, but could use the same exact-read loop.
- Minor observations in the report (gpg-common.c 0xF4 UTF-8 branch, SIGCHLD handling, split-gpg2 digit range at 0x40) were left unchanged.
