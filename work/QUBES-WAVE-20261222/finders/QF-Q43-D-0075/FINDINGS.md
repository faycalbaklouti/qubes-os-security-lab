No leads

All 29 functions across lines 1-596 of `qubes-core-admin/qubes/tools/__init__.py` (`r43`) were reviewed in source order and swept across every bug class. No cross-boundary security defects exist in this chunk:

- **No untrusted reachability across any Qubes OS trust boundary:** `qubes-core-admin` runs solely in dom0. Across the entire `r43` source tree, the only runtime callers of `qubes.tools` are the startup CLI parsers of `qubesd` (`qubes/tools/qubesd.py:33,45`, started via `ExecStart=/usr/bin/qubesd`), `qmemmand` (`qubes/tools/qmemmand.py:246,264`, started via `ExecStart=/usr/bin/qmemmand`), and `qubes-create` (`qubes/tools/qubes_create.py:28,43`, run during dom0 installation). None of these accept arguments, environment variables, or stdin from untrusted qubes, stub domains, USBVM, NetVM, or peer qubes. (`qubes/tools/qubesd_query.py`, which is invoked by `qubes-rpc/*`, uses stdlib `argparse.ArgumentParser` directly and does not import `qubes.tools`.) `get_parser_for_command` is invoked only by `qubes/dochelpers.py:108,288` during offline Sphinx documentation builds. The remaining 24 legacy `qvm-*` CLI helper methods/functions have zero runtime callers in `r43` and were deleted in `r44`.
- **Bug-class sweep results:**
  - *C memory & integer safety (a):* Pure Python; no memory-safety surface. The missing lower-bound clamp on `levels[min(verbose, 2)]` in `set_qubes_verbosity` (`qubes/tools/__init__.py:478-480`) is a purely dom0-local CLI quirk.
  - *Shared memory & double-fetch (b):* No shared memory, Xen grants, vchan, QubesDB, or XenStore access.
  - *Path, filename & filesystem safety (c):* `--qubesxml` and `get_parser_for_command` take only trusted dom0 CLI or build-time Sphinx inputs.
  - *Protocol framing & escaping (d):* No cross-boundary protocol parsing or serialization; all string-splitting/formatting actions are uncalled legacy CLI helpers.
  - *Command & option injection (e):* `print_table` passes a fixed argv list (`["column", "-t", "-s", "\x1f"]`) with `shell=False` and feeds data via stdin, and has zero callers in `r43`.
  - *Policy, authorization & state machine (f):* No qrexec/Admin API authorization logic; `dont_run_as_root` is a disabled dom0 operator footgun guard.
  - *Network & firewall (g):* Not applicable (no networking or firewall logic).
  - *Error paths & resource exhaustion (h):* No untrusted input can trigger work or resource allocation; minor non-security quirks in dead/dom0-local code are recorded in `CHECKLIST.md`.
  - *Historical QSB & duplicate check (i):* No historical QSBs or prior advisories implicate `qubes/tools/__init__.py`.
