BLOCKING: none

NON-BLOCKING:
- Smallest fix | Check the unquoted path against the existing USB prefixes, retain shell quoting for commands, and correct the successful unmount message. Both symptoms are in [#2070](https://github.com/freedomofpress/securedrop-workstation/issues/2070). ([github.com](https://github.com/freedomofpress/securedrop-workstation/issues/2070))
- State ownership | `copy_pub_key_to_usb()` in `files/securedrop-submission-key.py:207` owns selection at line 218, decoding at 221–224, printable ASCII validation at 226–228, quoting at 231 and prefix filtering at 232. Lines 238–245 and 254 consume the quoted path. No duplicate filtering or scheduling.
- Existing helpers | Searched `SelectDirectory`, `/run/media/`, `isprintable`, `0x7E`, `copy_file_to_qube` and `load_non_standard_module`. No shared path validator exists. The patch reuses `copy_file_to_qube()` at line 143, `SD_ADMIN_PUB_KEY_FILE_NAME` at line 31 and `tests/conftest.py:160`.
- Deletions and tests | Delete nothing. `tests/test_submission_key.py:92–98` checks that the destination remains one shell word. Lines 101–116 check that invalid paths cause neither a retry prompt nor a copy, and that the escape character never reaches stdout. Neither test merely exercises a guard.
- Scope | Strict ASCII decoding and rejection of control characters change behavior beyond the original symptoms. Both follow [deeplow’s proposed checks](https://github.com/freedomofpress/securedrop-workstation/pull/2071#discussion_r4935089453). Keep them. The existing prefixes, overwrite behavior, privilege settings, unmount failure warning, CLI defaults and existing tests remain unchanged. ([github.com](https://github.com/freedomofpress/securedrop-workstation/pull/2071))

CHOICE: n/a

VERDICT: ship
