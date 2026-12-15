BLOCKING: none

NON-BLOCKING:
- Smallest fix | Set `read-only=yes` on a copy of the options when a required device reports mode `r`. The three lines at `templates/libvirt/xen.xml:168-170` do only that.
- State ownership | `BlockDevice.mode` owns the backend mode (`qubes/ext/block.py:133-150`). `LocalVM.create_config_file()` renders the startup configuration (`qubes/vm/__init__.py:620-634`). The required-device loop is the only new decision point. The existing checks at `qubes/ext/block.py:547-551` handle dynamic attachment.
- Existing helpers and fixtures | I searched the libvirt templates, block extension, device assignment code and VM tests for mode checks, option handling and assignment fixtures. The patch reuses `TestQubesDB`, `get_vm()` and the existing `block.xml:14-16` rendering rule. The CD-ROM test at `qubes/tests/vm/qubesvm.py:1986-2076` already checks that another option survives the override.
- Deletions | None. `qubes/tests/vm/qubesvm.py:2594-2645` checks rendered XML and stored assignments. The supplied mutation results show distinct failures for a missing override, an override limited to unset options, an unconditional override and an in-place update. No assertion merely exercises a guard.
- Scope | A required mode `r` device now starts read-only even when its assignment says `read-only=no`. Writable devices retain their existing defaults. Dynamic attachment, detach, stored options and existing tests are unchanged. The round-three wording and fixture objections are resolved.
- Reviewed tree | `3fda70f6aa119a23b20da453999032558d4477e1` matches the supplied patch exactly. I inspected the source and supplied test results; I did not rerun the tests or live lab.

CHOICE: n/a

VERDICT: ship
