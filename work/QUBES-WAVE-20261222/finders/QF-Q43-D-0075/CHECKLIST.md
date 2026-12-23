# Whole-Chunk Bug-Class Sweep Checklist — Q43-D-0075

- **Chunk:** `Q43-D-0075` (`r43`, class `R43D`)
- **File:** `qubes-core-admin/qubes/tools/__init__.py:1-596` (596 lines, 29 functions)
- **Reachability summary:** `qubes-core-admin` runs only in dom0. Across the entire `r43` tree, only three dom0 tools use `qubes.tools.QubesArgumentParser`: `qubes/tools/qubesd.py:33,45` (`ExecStart=/usr/bin/qubesd`), `qubes/tools/qmemmand.py:246,264` (`ExecStart=/usr/bin/qmemmand`), and `qubes/tools/qubes_create.py:28,43` (dom0 RPM `%post`: `sg qubes -c 'qubes-create --offline-mode'`). None of them pass `want_force_root=True`, `vmname_nargs`, or any `QubesAction` subclass. `qubes/tools/qubesd_query.py` (the only tool in `qubes/tools/` invoked by `qubes-rpc/*`) uses stdlib `argparse.ArgumentParser` directly and does not import `qubes.tools`. `qubes/dochelpers.py:108,288,314` calls `get_parser_for_command` and references `AliasedSubParsersAction` only during offline Sphinx documentation builds (`doc/conf.py:42`, `doc/skel-manpage.py:22`). All 24 remaining legacy `qvm-*` CLI helper functions/methods (`PropertyAction`, `SinglePropertyAction`, `HelpPropertiesAction`, `VmNameAction`, `RunningVmNameAction`, `VolumeAction`, `PoolsAction`, `error_runtime`, `dont_run_as_root`, `print_error`, `AliasedSubParsersAction.*`, `VmNameGroup`, `print_table`) have zero runtime callers in `r43` and were removed in `r44`.

## Sweep by Bug Class

### a. C memory & integer safety
- **Checked:** Whole file (`qubes/tools/__init__.py:1-596`).
- **Findings:** Pure Python module with no C/ctypes/FFI/struct/memory-buffer operations. One minor Python integer indexing quirk was noted at `qubes/tools/__init__.py:478-480` (`QubesArgumentParser.set_qubes_verbosity`): `verbose = namespace.verbose - namespace.quiet` followed by `levels[min(verbose, 2)]` lacks a lower-bound clamp (`max(0, ...)`), so passing `-qq` on the dom0 CLI yields negative index `-1` (`logging.DEBUG`) and `-qqqq` raises `IndexError` (still present in `r44:107-109`). Purely dom0-local CLI argv; no untrusted qube can pass flags to `qubesd`/`qmemmand`/`qubes-create`. No security defect.

### b. Shared memory & double-fetch
- **Checked:** Whole file (`qubes/tools/__init__.py:1-596`), including `QubesArgumentParser.parse_args:420-446` and `dont_run_as_root:455-469`.
- **Findings:** No Xen grant pages, vchan rings, X11 SHM, QubesDB reads, or XenStore reads occur in this module. No TOCTOU or double-fetch across trust boundaries. Clean.

### c. Path, filename & filesystem safety
- **Checked:**
  - `qubes/tools/__init__.py:381-387` and `425-427`: `--qubesxml FILE` option passed to `qubes.Qubes(namespace.app, offline_mode=namespace.offline_mode)`.
  - `qubes/tools/__init__.py:525-546`: `get_parser_for_command` dynamic module import (`importlib.import_module("." + command.replace("-", "_"), "qubes.tools")`).
- **Findings:** `--qubesxml` is only accepted from trusted dom0 CLI/systemd startup argv (never set by systemd units `linux/systemd/qubesd.service:9` or `linux/systemd/qubes-qmemman.service:6`, and unreachable from any guest or `qubes-rpc/*`). `get_parser_for_command` is called only by `qubes/dochelpers.py:108,288` during offline Sphinx build-time documentation checks on trusted `.rst` sources. No temp files, symlink handling, or guest-controlled paths exist in this module. Clean.

### d. Protocol framing & escaping
- **Checked:**
  - `qubes/tools/__init__.py:68-74` (`PropertyAction.__call__`, `values.split("=", 1)`).
  - `qubes/tools/__init__.py:144-171` (`HelpPropertiesAction.__call__`, docstring formatting with `textwrap`).
  - `qubes/tools/__init__.py:286-310` (`VolumeAction.parse_qubes_app`, `split(":")`).
  - `qubes/tools/__init__.py:448-453` (`error_runtime`, `"{}: error: {}\n".format(...)`).
  - `qubes/tools/__init__.py:576-596` (`print_table`, `chr(31)` unit-separator framing to `column`).
- **Findings:** None of these functions parse or serialize cross-domain protocol frames, XML, desktop files, X11 strings, or regexes from untrusted qubes. All are local CLI argument/output helpers, and all five listed above have zero runtime callers in `r43` (removed in `r44`). Clean.

### e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `qubes/tools/__init__.py:576-596` (`print_table`): spawns `subprocess.Popen(["column", "-t", "-s", chr(31)], stdin=subprocess.PIPE)` (or `cmd + ["-c", "80"]`).
  - `qubes/tools/__init__.py:534-536` (`get_parser_for_command`): `importlib.import_module("." + command.replace("-", "_"), "qubes.tools")`.
  - Entire file checked for `os.system`, `popen`, `shell=True`, `eval`, `exec`, and environment variable smuggling (`QREXEC_*`, `PATH`, `LD_*`).
- **Findings:** `print_table` uses a fixed argv list (no `shell=True`) and passes row text via stdin, never as CLI flags; moreover, `print_table` has zero callers anywhere in `r43` and was removed in `r44`. `get_parser_for_command` is build-time Sphinx tooling only (`qubes/dochelpers.py`). No shell or option injection is reachable from any untrusted qube. Clean.

### f. Policy, authorization & state machine
- **Checked:**
  - `qubes/tools/__init__.py:208-226` (`VmNameAction.parse_qubes_app`): `--all` skips `vm.qid == 0` and excluded names; enforces `--exclude` requires `--all`.
  - `qubes/tools/__init__.py:260-266` (`RunningVmNameAction.parse_qubes_app`): checks `vm.is_running()`.
  - `qubes/tools/__init__.py:420-446` (`QubesArgumentParser.parse_args`): instantiates `qubes.Qubes` and invokes `dont_run_as_root` if `want_force_root` is True.
  - `qubes/tools/__init__.py:455-469` (`dont_run_as_root`): refuses `os.geteuid() == 0` unless `--force-root` is given (local dom0 operator footgun guard, not an access-control boundary).
- **Findings:** No qrexec policy evaluation, `qubesd` Admin API authorization, feature/tag enforcement, or DispVM state transitions occur in this file. `dont_run_as_root` is never enabled (`want_force_root=False` in all three callers). Clean.

### g. Network & firewall
- **Checked:** Whole file (`qubes/tools/__init__.py:1-596`).
- **Findings:** Not applicable; this module contains no networking, routing, nftables/iptables, DNS, proxy, or firewall code. Clean.

### h. Error paths & resource exhaustion
- **Checked:** Every function in `qubes/tools/__init__.py:1-596`.
- **Findings:** No untrusted qube can trigger execution, loops, allocations, subprocesses, or FDs in this module. Non-security functional quirks noted in dead/dom0-only code (none cross-boundary):
  - `qubes/tools/__init__.py:56-66` (`PropertyAction.__init__`) and `82-110` (`SinglePropertyAction.__init__`): accept `required` (and `dest` in `PropertyAction`) without forwarding to `super().__init__`, and pass mutable `default={}`. (Unused in `r43`, removed in `r44`.)
  - `qubes/tools/__init__.py:192` (`VmNameAction.__init__`) and `248` (`RunningVmNameAction.__init__`): `elif nargs > 1:` raises `TypeError` on unexpected string `nargs` instead of reaching `argparse.ArgumentError`. (Unused in `r43`, removed in `r44`.)
  - `qubes/tools/__init__.py:222` (`VmNameAction.parse_qubes_app`): iterating `getattr(namespace, self.dest)` fails if `nargs=argparse.OPTIONAL` (`'?'`) produces `None` or a scalar `str`. (Unused in `r43`, removed in `r44`.)
  - `qubes/tools/__init__.py:299-304` (`VolumeAction.parse_qubes_app`): `assert len(volume) == 1` executes before `if not volume:`, making the `parser.error_runtime` branch unreachable unless Python runs with `-O`. (Unused in `r43`, removed in `r44`.)
  - `qubes/tools/__init__.py:335-336` (`PoolsAction.parse_qubes_app`): `sys.exit(2)` after `parser.error(str(e))` is dead code. (Unused in `r43`, removed in `r44`.)
  - `qubes/tools/__init__.py:410-411` (`QubesArgumentParser.__init__`): passes `self._vmname_nargs` (`'*'` or `'+'`, both truthy strings) as `required` to `VmNameGroup`. (Unused in `r43`, removed in `r44`.)
  - `qubes/tools/__init__.py:478-480` (`QubesArgumentParser.set_qubes_verbosity`): `levels[min(verbose, 2)]` has no lower clamp (`-qq` maps to `DEBUG`, `-qqqq` raises `IndexError`). (Dom0-local CLI only; still present in `r44`.)
  - `qubes/tools/__init__.py:586-592` (`print_table`): in the test redirect branch (`sys.stdout != sys.__stdout__`), writing to `p.stdin.write(...)` before `p.communicate()` can deadlock if `text_table` exceeds the OS pipe buffer (~64 KiB). (Unused in `r43`, removed in `r44`.)

### i. Historical QSB & duplicate check
- **Checked:**
  - Searched `/srv/lanes/qubeswave/history.tsv` (635 records) for `tools/__init__`, every class/function name in the chunk, and `qubes-core-admin` tools (`qubesd`, `qmemmand`, `qubes-create`, `dochelpers`).
  - Searched `/srv/lanes/qubeswave/ref/tracker/` for `qubes/tools/__init__` and symbol names.
  - Diffed `r43` vs `r44` (`qubes-core-admin/qubes/tools/__init__.py`) and ran `qubesidx.py similar` on `QubesArgumentParser.parse_args`, `print_table`, and `get_parser_for_command`.
- **Findings:** No historical QSB or prior tracker advisory affects `qubes-core-admin/qubes/tools/__init__.py`. The single `history.tsv` match mentioning `qmemmand` (`ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`) targets `qubes/qmemman/algo.py` and `qubesdb-daemon`, not CLI argument parsing. The `r43` vs `r44` delta (`+265/-6` normalized lines in `r43` vs `r44`) is solely due to `r44` pruning the 24 dead legacy `qvm-*` CLI helper functions/classes and adding `if namespace.debug:` handling in `set_qubes_verbosity`. Clean.
