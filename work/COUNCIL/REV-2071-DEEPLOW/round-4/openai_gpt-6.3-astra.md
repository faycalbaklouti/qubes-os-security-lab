BLOCKING:
- `files/securedrop-submission-key.py:260` | The successful unmount message corrects a separate reporting bug that also affects paths without spaces. Neither the [prefix-check request](https://github.com/freedomofpress/securedrop-workstation/pull/2071#discussion_r4934868978) nor the [ASCII validation request](https://github.com/freedomofpress/securedrop-workstation/pull/2071#discussion_r4935089453) requires it. No new test covers the message. | Drop this hunk and its commit-message paragraph. Keep the directory handling and its tests.

NON-BLOCKING:
- The smallest fix checks the unquoted directory against the existing prefixes and retains shell quoting for commands. The diff goes further. | Keep strict ASCII decoding and printable-character validation because deeplow explicitly proposed both.
- `copy_pub_key_to_usb()` owns the selection. In `files/securedrop-submission-key.py`, lines 221–224 decode and remove the trailing newline, 227–228 reject controls, 231 quotes once, and 232 checks the original path. Lines 238 and 254 reuse the quoted value. | No duplicate validation or quoting to remove.
- I searched the supplied script and tests for `SelectDirectory`, decoding, printable-character checks, `shlex`, path prefixes, copy helpers and module-loading fixtures. The existing `copy_file_to_qube()` at line 143 handles copying, and `SD_ADMIN_PUB_KEY_FILE_NAME` at line 31 supplies the filename. `tests/test_submission_key.py:86` reuses `load_non_standard_module` and `SCRIPT_PATH`; `run_main` at lines 26–39 only exposes CLI execution. | Keep the shared USB fixture. No equivalent directory validator appears in the supplied files.
- `tests/test_submission_key.py:92–98` checks that the destination remains one shell argument. Lines 101–116 check rejection without prompting or copying and prevent terminal escape output. Neither test merely exercises a guard. | Keep both tests and both parameter cases.
- The prefix check now accepts other printable ASCII paths requiring shell quoting, not just spaces. Non-ASCII and control characters now cause an immediate error rather than silent truncation or another selection prompt. | Keep these consequences of the requested validation. The allowed prefixes, overwrite behavior, CLI defaults and existing tests remain unchanged.

CHOICE: n/a

VERDICT: shrink
