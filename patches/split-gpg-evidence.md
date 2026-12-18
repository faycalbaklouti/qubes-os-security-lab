# split-gpg, split-gpg2 and gpg-sign: first-pass test evidence

The three first-pass patches fix F1 to F8 in Split GPG services that let a qube use keys held in another qube. The tests ran on the lab host, not on a running Qubes OS system.

## Patch status

| Patch | State |
|---|---|
| [`qubes-app-linux-split-gpg.patch`](qubes-app-linux-split-gpg.patch) | Rebuilt on upstream 2.0.88 in the second review pass on 30 November 2026, after upstream fixed the header-read bug of F1 itself. It now holds only the trust-option change of F2 ([second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md)). The `--trusted-key` change was later sent as [qubes-app-linux-split-gpg#125](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/125), which is open. |
| [`qubes-app-linux-split-gpg2.patch`](qubes-app-linux-split-gpg2.patch) | Neither changed nor retested in the second pass. It still applied with `git am` on 30 November 2026 ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)). |
| [`qubes-app-linux-gpg-sign.patch`](qubes-app-linux-gpg-sign.patch) | Neither changed nor retested in the second pass. It still applied with `git am` on 30 November 2026. |

## What was tested

The lab host used gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, Python 3.12.3 and gpg (GnuPG) 2.4.4. F1 to F8 come from the first-pass [source report](../audit/phase2/split-gpg.md). The raw logs stayed on the lab host and are not in this repository.

Each fix is a commit on the branch `fix/security-hardening`, and each patch was checked with `git apply --check` against a clean checkout of `main`:

- qubes-app-linux-split-gpg, F1 and F2: commit `6707eea8b21d5c6da1b5abf404c5ec5ab512e494` on base `36bffc2`
- qubes-app-linux-split-gpg2, F3 to F7: commit `dcb9db5681dd5a138f44cfd93b47ddc1b3741daf` on base `506ed5d`
- qubes-app-linux-gpg-sign, F8: commit `af069f396488e739f3c3ecf977318c05c520795b` on base `22cf787`

## qubes-app-linux-split-gpg

F1 adds an EINTR-safe `read_all()` helper with a byte pointer for frame headers and data in `src/multiplex.c`, and changes `%d` to `%u`. F2 removes `opt_trusted_key` from `gpg_allowed_options[]` and from `gpg-client-wrapper`, and limits `--trust-model` to always, pgp, classic, direct and auto in `src/gpg-common.c`.

The tests run with `make -C src check`. `src/test-multiplex.c` is built with `-Wall -Wextra -Werror -fsanitize=address,undefined -U_FORTIFY_SOURCE`, and uses a SOCK_SEQPACKET socketpair, with the header split at k=1..7 and a different payload length for each frame. `src/test-trust-options.sh` runs the real gpg-client and gpg-server through a stub qrexec client, using `QREXEC_CLIENT_PATH` and a temporary `GNUPGHOME` for the backend.

<details>
<summary>F1 before the fix: ASan, with multiplex.c at main</summary>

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

</details>

<details>
<summary>F2 before the fix: gpg-common.c at main</summary>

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

</details>

<details>
<summary>After the fix: make -C src check</summary>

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

</details>

Both builds had 0 warnings after the fix. The regular build uses `-Werror`, and the test build uses `-Wall -Wextra -Werror`.

## qubes-app-linux-split-gpg2

All five fixes are in `splitgpg2/__init__.py`:

- F3 uses `char[1:3]` in `estream_unescape`.
- F4 checks the curve allow-list before the early return for `nocomp`.
- F5 calls `await self.client_writer.drain()` after each command and after each D or S line that is passed through.
- F6 sets a `closed` flag in `close()`, and the command loop stops on it.
- F7 adds `truncate_escaped()`, which shortens the UID on a UTF-8 boundary and marks it with '...'. The escaped SETKEYDESC line then stays within MAX_LINE_LENGTH with the fingerprints intact, and the length guard is kept.

The tests are in `splitgpg2/test_hardening.py`, which needs no agent. test_002 is a positive control and passes in both runs.

<details>
<summary>Before the fix: test_hardening.py against __init__.py at main</summary>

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

</details>

<details>
<summary>Baseline: full suite at main</summary>

~~~
.........s.................                                              [100%]
26 passed, 1 skipped in 9.40s
~~~

</details>

<details>
<summary>After the fix: the full suite, python3 -m pytest -v -W error::RuntimeWarning splitgpg2/</summary>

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

</details>

Both runs skipped test_009_genkey_with_pinentry, a skip that predates this change. The patched run had 0 warnings.

## qubes-app-linux-gpg-sign

F8: `qubes-gpg-signer.c` no longer folds the case of a to f. Any character outside [0-9A-F] exits with 16 before gpg runs, and the README documents that the fingerprint must be upper case.

The tests run with `make check`. It builds the signer with `-Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=undefined`, and runs `test-signer.sh`, which puts a stub gpg first in `PATH` and calls the signer as qubes.GpgBinarySign.

<details>
<summary>Before the fix: qubes-gpg-signer.c at main</summary>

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

</details>

<details>
<summary>After the fix</summary>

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

</details>

Before and after the fix, upstream `make` prints one note: the Makefile flags redefine `_FORTIFY_SOURCE` on Ubuntu gcc. The sanitizer test build has no warnings under `-Werror`.

~~~
<command-line>: warning: "_FORTIFY_SOURCE" redefined
~~~

## Left out of scope

- `src/gpg-server.c:38` still reads the 1028-byte command header with a single read(2), without a loop. It fails closed on a short read, but it could use the same loop for exact reads.
- Other minor observations from the report: the 0xF4 UTF-8 branch of `gpg-common.c`, the SIGCHLD handling, and the digit range at 0x40 in split-gpg2.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
