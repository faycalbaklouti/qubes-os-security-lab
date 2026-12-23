No leads

All 14 functions (676 lines) in chunk `Q44-S-0006` (`qrexec_legacy_convert.py`, `qrexec_policy_graph.py`, `qrexec_policy_restore.py`) were inspected line-by-line in source order and swept across all bug classes:

- **Reachability & trust boundaries:** All three files are manual dom0 CLI utilities installed under `/usr/bin/` with zero qrexec RPC, vchan, QubesDB, XenStore, X11, or network entry points. Under Qubes OS defaults, no untrusted qube, stub domain, USBVM, NetVM, or peer qube controls their inputs or triggers their execution.
- **Bug-class sweep results:**
  - *C memory/integer safety & shared memory/double-fetch:* Pure Python CLI utilities with no C/FFI code and no guest-accessible shared memory or guest-writable file races.
  - *Path/filesystem & command injection:* Zero subprocess/shell/eval calls; all file operations target root-owned `/etc/qubes/policy.d`, `/etc/qubes-rpc/policy`, or admin-supplied CLI paths.
  - *Protocol framing & escaping:* DOT output in `qrexec_policy_graph.py` consumes dom0-trusted policy files and `internal.GetSystemInfo` data (even optional `policy.RegisterArgument` entries are strictly limited to `[A-Za-z0-9._+-]`).
  - *Policy/state machine & error paths:* Several dom0-only functional/reliability bugs exist (e.g., `qrexec_policy_restore.py:73` calls nonexistent `parser.toposort` and lacks `return 1` at line 71; `qrexec_legacy_convert.py:181-190` drops extra input rules in `split_input_rules`, `:115-120` misclassifies parameterized OpenInVM/OpenURL actions, and `:322-330` breaks revert on error/renamed legacy files; `qrexec_policy_graph.py:174` uses `startswith("uuid")` instead of `"uuid:"` and `:213` fails on wildcard `service=None` with `--service`), none of which crosses a Qubes trust boundary or has security impact.
  - *History, r43 delta & cross-repo check:* Checked `history.tsv`, `ref/tracker/`, `r43` diffs (`qrexec_legacy_convert.py` and `qrexec_policy_restore.py` identical; `qrexec_policy_graph.py` only added dom0 label coloring in `r44`), and `qubesidx.py` callers/similar/query; no historical QSB regressions or cross-boundary variants exist in this chunk.
