BLOCKING: none

NON-BLOCKING:
- The smallest fix is to refuse desktop entries before handing them to `xdg-open`. The diff does that once, but the refusal applies to every desktop environment, not just Xfce. | Keep the single check. The supplied live results cover Fedora and Debian Xfce only.
- `qubes-rpc/qubes-open:11-14` owns the dispatch decision. Line 11 is the only new MIME lookup and filter, up from zero on the base. Neither `qubes-rpc/vm-file-editor.c:203` nor `qubes-rpc/qubes.OpenURL:9` duplicates it. | Keep the check in the shared opener.
- I searched both trees for `application/x-desktop`, `query filetype`, `xdg-mime`, `qubes-open` and the RPC callers. `misc/set-default-text-editor:3` queries the default application, not a file's type. `qubesagent/test_xdg.py` tests desktop entry parsing and drop-ins, not dispatch. | No existing classifier, constant or fixture to reuse. No hunks, branches or tests to delete. No guard-only tests.
- `qubes-rpc/qubes-open:11` also queries URLs. An empty result or failed lookup falls through to the existing opener. The URL check ran in a container, not through the live RPC service. | Limit the claim to files identified as `application/x-desktop`. No existing operators, defaults, viewer selection, waiting logic or tests changed.

CHOICE: n/a

VERDICT: ship
