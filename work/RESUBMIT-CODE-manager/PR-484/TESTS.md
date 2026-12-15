# PR-484 draft: test results (internal, for reviewers)

Draft branch `fix/dom0-clipboard-limits-and-metadata` on `main` 55a87fe7ae5d: commit 7abd66a2bf16 (size limit)
and commit 0ae109fe3164 (metadata), final tree aec8375d4a19. Commands are the ones in `.gitlab-ci.yml`
(`checks:pylint`, `checks:tests`) in a Fedora 44 container with core-admin-client `main` (`run-ci.sh`).

| Tree | pylint | `make ui res` + `xvfb-run ./run-tests.sh` | Screenshot case (needs `SCREENSHOT_DIR`) |
| --- | --- | --- | --- |
| `main` 55a87fe | 10.00/10 | 422 passed, 1 skipped | passed |
| 7abd66a | 10.00/10 | 425 passed, 1 skipped | passed |
| 0ae109f | 10.00/10 | 426 passed, 1 skipped | passed |

Coverage: 71% on all three. `clipboard.py` had no test before.

Negative controls, with the draft's `test_clipboard.py` unchanged:

- On `main`: 4 errors at fixture setup (`clipboard` has no `CLIPBOARD_IMAGE`).
- Draft with only `copy_text_to_qubes_clipboard()` reverted (constants kept): 3 failed, 1 passed. The
  exact-limit copy passes, both oversize copies are written, and the image test finds the old image and
  no dom0 metadata.

Package: an RPM from `release4.3` 15f8d8e (4.3.25) with the draft's `clipboard.py` and test file built in
a Fedora 41 container (`rpmbuild` exit 0); `main` needs desktop-linux-common 4.4.0, which 4.3 doesn't have.

Format check: qubes-guid's `save_clipboard_metadata()` (qubes-gui-daemon `main` 4d8c2519, `xside.c` 861-895)
writes the same 16 keys in the same order and layout as `DOM0_COPY_METADATA`; its reader
`load_clipboard_metadata()` parses one `"key":value` per line and needs balanced braces. qui-clipboard
(`qui/clipboard.py` 223-270, desktop-linux-manager `main` 364dc8a9) reads it with `json.loads` and indexes
`vmname`, `successful`, `copy_action`, `paste_action`, `malformed_request`, `oversized_request`, `cleared`,
`qrexec_clipboard`, `sent_size`, `buffer_size` and `protocol_version_xside` directly; its own dom0 writer
`write_metadata()` writes all 16 keys.

Live run on bare-metal Qubes OS 4.3.2: pending (`live484.sh`, waiting for the lab's package lock).
