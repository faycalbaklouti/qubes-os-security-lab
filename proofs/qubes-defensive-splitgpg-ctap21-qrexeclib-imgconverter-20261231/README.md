# Defensive fixes for split-gpg, split-gpg2, qubes-app-u2f and qubes-linux-utils

### Brief summary

This bundle holds 24 small patches for four Qubes OS repositories. They fix reliability bugs and one confirmation bypass that appears only when a user sets `QUBES_GPG_AUTOACCEPT=0`. Each fix is a separate commit from its tests. No security impact is claimed beyond that bypass.

### Patches

| Repository | Base | Patches | What breaks without them |
|---|---|---|---|
| `qubes-app-linux-split-gpg` | `7cf7339` | 5 | With `QUBES_GPG_AUTOACCEPT=0`, a second request in the same second skips the prompt. `--verify -` sends the signature to the wrong descriptor. Characters from U+100000 up and the `-v` option are refused. |
| `qubes-app-linux-split-gpg2` | `c72f19c` | 4 | `\xHH` escapes in key descriptions are decoded to the wrong byte. A long UID makes every `SIGKEY` fail. A chatty exporter hangs the subkey keyring setup. |
| `qubes-app-u2f` | `c3e581b` | 8 | ClientPIN permissions use the wrong CBOR keys. The last HID frame carries stale bytes. The mux never gives up on a silent device. Check-only Authenticate requests become enforcing. |
| `qubes-linux-utils` | `fc23913` | 7 | The sender prints `Unknown error -84` for an invalid directory name. The receiver leaks memory per directory. The display sanitizer drops a character that fits. An interrupted read aborts `copy_file`. A file name with a colon fails in `get_through_dvm`. |

Patches are in `patches/<repository>/` and apply in order with `git am`. `trees.json` lists the commits and the tree each series produces.

### Sanitizer harnesses

`harnesses/` holds two programs built with AddressSanitizer and UBSan. `splitgpg_harness.py` builds the real client and server of split-gpg and runs them against a fake `gpg2`. It also runs the confirmation script with stubbed helpers. `qrexec_lib_harness.c` links the unpack, copy and sanitizer code of `qubes-linux-utils`. Both fail on the base and pass on the patched tree.

### Verification

`QUBES_REPOS_DIR=<directory with the four repositories> ./verify.sh` clones each repository at its base, applies the series, and compares the tree with `trees.json`. It then runs the tests on the base, on the patched tree, and on the patched tree with only the fixes reverted. The new tests must pass on the patched tree and fail on the reverted one. `verification.log` is the output of one run.

Not covered:

- The dom0 integration tests in `qubes-app-linux-split-gpg` (`tests/splitgpg/tests.py`) need a Qubes test system. The two tests added there were only compiled and checked against the harness.
- The full split-gpg2 suite needs a working `gpg-agent` in the test environment. Only the new tests, `pylint` and `mypy --strict` ran.
- `test_systemd_notify.py` in `qubes-app-u2f` has two failures on the base as well. They are not changed.
- Nothing was tested on a physical FIDO2 token or in a Qubes OS release.

Written with AI assistance: Gemini 4 Neon found the defects, Claude Sonnet 5.5 wrote the patches, tests, harnesses and this README, and Gemini 4 Carbon reviewed the code and this text.
