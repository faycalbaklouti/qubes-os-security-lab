BLOCKING: none

NON-BLOCKING:
- Smallest fix | Pass the refused symlink’s path instead of its target to `do_exit()` at `qrexec-lib/unpack.c:318`. The diff does only that.
- State ownership | `process_one_file_link()` owns the choice of filename on validation failure. Line 318 is the only changed site. No computation, filtering or scheduling is duplicated.
- Existing helpers | I checked `unpack.c` and `pack.c` for validation, error reporting and filename handling. The patch reuses `qubes_pure_validate_symbolic_link_v2()` at `unpack.c:314`, `do_exit()` at `:48` and `send_status_and_crc()` at `:102`. The sender already sanitizes the filename at `pack.c:99` and expects the link path at `:113-118`.
- Deletions and tests | Nothing to delete. No tests were added or changed. The existing `validator-test.c` fixture covers validation, not the filename returned on failure. The stock, fixed and reverted runs exercise the displayed error and successful relative-link copy.
- Behavior beyond the report | All symlink validation failures now identify the link, including `EILSEQ` and `EINVAL`. The runs confirm the filename change for `ENOLINK` and `EILSEQ`, with exit statuses 67 and 84 unchanged. `EINVAL` follows from the code. No operators, defaults, validation rules, message templates or protocol layout changed.

CHOICE: n/a

VERDICT: ship
