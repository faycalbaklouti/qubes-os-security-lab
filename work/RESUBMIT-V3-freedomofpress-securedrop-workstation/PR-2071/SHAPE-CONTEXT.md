# Shape round context: freedomofpress/securedrop-workstation#2071

Final tree: a5cf1f564d0ad6edf29944f74209f4f3981983dc (git rev-parse HEAD^{tree}), two commits on base b7f8edbd553f:
- e91eca8 "Accept USB paths with spaces in submission key export" (files/securedrop-submission-key.py, 13+/4-)
- ad9a2c5 "Add tests for the USB export folder checks" (tests/test_submission_key.py, 38+)
The tree is byte-identical to the PR head 73e75e3; only the commit layout changed (tests moved into their own commit, user rule of 15 Dec).

Scope of the PR, from its sources:
- Issue #2070 (the PR says Fixes #2070), title: "copy_pub_key_to_usb rejects USB drive labels containing spaces and logs unmount error on success". legoktm asked on #2070 for a PR with the proposed patch, which included the unmount message.
- deeplow's review (r4934868978): keep the shlex.quote / startswith fix. His follow-up (r4935089453) gave the strict ASCII decode and the printable-ASCII check, which are in the diff as he wrote them, including the two SubmissionKeyException messages and his comment.
- Live run (bare-metal Qubes OS 4.3.2, proof page) on main after a successful export and unmount of USBDISK:
    Public key successfully exported to USB device
    Failed to unmount drive
  and on this tree:
    Public key successfully exported to USB device
    USB drive unmounted
  (vault-verify.sh confirmed the drive was unmounted in both).
- The 15 Dec shape round asked to drop the unmount line because "neither comment requires it"; the issue the PR fixes names it, so it is in scope of #2070, not beyond the bug.

Owner: copy_pub_key_to_usb() in files/securedrop-submission-key.py is the only dom0 consumer of qubes.SelectDirectory output (grep run_service_for_stdio / SelectDirectory). Tests use conftest's load_non_standard_module, as the existing tests in the same file do.
