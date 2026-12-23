# Bug-Class Sweep Checklist — Chunk Q44-S-0021

Chunk: `Q44-S-0021` (`r44`, class `S`, 188 lines, 5 functions)
Files:
- `qubes-core-admin/qubes/tools/__init__.py:1-131`
- `qubes-core-admin/qubes/tools/qubes_create.py:1-57`

## a. C memory & integer safety
- **Checked**: Full line-by-line read of `qubes/tools/__init__.py:1-131` and `qubes/tools/qubes_create.py:1-57`.
- **Result**: Clean (no C code, `ctypes`, FFI, or raw buffer/allocation logic).
- **Non-security note**: In Python arithmetic at `qubes/tools/__init__.py:104-106` (`QubesArgumentParser.set_qubes_verbosity`), `verbose = namespace.verbose - namespace.quiet` is only clamped from above (`levels[min(verbose, 2)]`), not from below at `0`. Passing `-qq` makes `verbose = -1` and wraps to `levels[-1]` (`logging.DEBUG`), while 5+ `-q` flags raise `IndexError`. Additionally `levels[0]` is `logging.NOTSET` (`0`), which enables all records on the root logger rather than suppressing output. Reachable only from dom0 startup argv (`qubesd.service` runs `/usr/bin/qubesd` with no flags), so no cross-boundary security impact.

## b. Shared memory & double-fetch
- **Checked**: All imports, calls, and callees in both files (`qubes/tools/__init__.py:23-131`, `qubes/tools/qubes_create.py:23-57`), plus `qubes/app.py:1696-1706` (`create_empty_store`) and `qubes/app.py:1533-1655` (`save`, `_acquire_lock`).
- **Result**: Clean. Neither file touches Xen grant tables, vchan rings, X11 SHM, QubesDB, or XenStore. `create_empty_store` runs only during dom0 store initialization (`rpm_spec/core-dom0.spec.in:154` or dom0 admin CLI) with no untrusted domain present or able to race filesystem state.

## c. Path, filename & filesystem safety
- **Checked**:
  - `qubes/tools/__init__.py:52-58,82-84`: `--qubesxml` (`dest="app"`) passed to `qubes.Qubes(namespace.app, offline_mode=namespace.offline_mode)`.
  - `qubes/tools/qubes_create.py:42,49-51`: `args.app` passed to `qubes.Qubes.create_empty_store(args.app, offline_mode=args.offline_mode)`.
  - Callee verification in `qubes/app.py:1368-1378,1551-1563,1696-1706` and `qubes/utils.py:225-264` (`replace_file`): uses `tempfile.NamedTemporaryFile(dir=tmp_dir, prefix=prefix, delete=False)` (`O_EXCL`), `os.fchmod(0o660)`, `os.fchown(-1, qubes_gid)`, `os.fsync`, and atomic `os.rename`; RPM `%post` (`rpm_spec/core-dom0.spec.in:154`) also sets `umask 007` and executes under `sg qubes`.
- **Result**: Clean. Neither file opens paths directly, and `--qubesxml` / `QUBES_XML_PATH` come solely from dom0 administration or packaging, never from an untrusted qube.

## d. Protocol framing & escaping
- **Checked**: Both files in full (`qubes/tools/__init__.py:1-131`, `qubes/tools/qubes_create.py:1-57`).
- **Result**: Clean. No wire protocol framing, escaping, XML/desktop-file/X11/regex/glob construction, or untrusted string parsing occurs in this chunk.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - Verified zero `subprocess`, `os.system`, `popen`, `eval`, or `exec` calls in `r44` (`r43`'s `print_table` using `subprocess.Popen(["column", ...])` at `r43:qubes/tools/__init__.py:576-596` was removed in `r44`).
  - Audited dynamic import at `qubes/tools/__init__.py:119-121` (`get_parser_for_command`): `importlib.import_module("." + command.replace("-", "_"), "qubes.tools")`. Although `command` is not checked against leading dots (e.g. `.config` resolving to `..config`), verified across all 14 `r44` repositories via `rg` and `qubesidx.py` that the only callers are build-time Sphinx helpers `qubes/dochelpers.py:105` (`prepare_manpage`, called by `doc/skel-manpage.py:22`) and `qubes/dochelpers.py:285` (`ManpageCheckVisitor.__init__`, called by `check_man_args` at `qubes/dochelpers.py:339` on `doc/manpages/*.rst`). Zero runtime or cross-boundary callers exist.
  - Verified `/usr/bin/qubes-create` wrapper generation (`setup.py:12-37`), systemd units (`linux/systemd/qubesd.service:9`, `qubes-qmemman.service:6`), and all dom0 `qubes-rpc/*` handlers (`qubes-rpc/*` invoke `qubesd-query`, which uses stdlib `argparse.ArgumentParser` at `qubes/tools/qubesd_query.py:12`, not `QubesArgumentParser`).
- **Result**: Clean. No untrusted input reaches command arguments, environment variables, or `import_module`.

## f. Policy, authorization & state machine
- **Checked**:
  - All callers of `QubesArgumentParser` in `r44`: `qubes/tools/qubesd.py:33,60`, `qubes/tools/qmemmand.py:258,275`, `qubes/tools/qubes_create.py:28,42`.
  - Confirmed `qubesd.service:9` launches `/usr/bin/qubesd` with no flags, so `--debug` defaults to `False` (`qubes/tools/qubesd.py:36`) and Admin API tracebacks are not sent to clients.
  - Confirmed no `qubes/api/*` or `qubes/ext/*` module imports or calls `qubes.tools`.
- **Result**: Clean for cross-boundary security.
- **Non-security notes**:
  1. `qubes/tools/__init__.py:95` reads `namespace.debug` directly without `getattr(namespace, "debug", False)` (unlike `enable_debug_libvirt` at lines 98-100), even though `QubesArgumentParser.__init__` does not define `--debug` or a `debug` default; currently safe for all 3 callers because `qubesd.py:34` defines `--debug` while `qmemmand.py` (`want_app=False`) and `qubes_create.py` (`want_app_no_instance=True`) skip `set_qubes_verbosity`.
  2. `qubes/tools/qubes_create.py:28-32` passes `want_app_no_instance=True`, so `parse_args` (`__init__.py:80`) skips `set_qubes_verbosity` and `-v`/`-q` flags on `qubes-create` have no effect; additionally `doc/manpages/qubes-create.rst:12` and `qubes/tests/integ/tools/qubes_create.py:38-46` still pass `--property`, which `qubes_create.py` does not define.

## g. Network & firewall
- **Checked**: Both files in full.
- **Result**: Clean. Not applicable; neither file handles network interfaces, routing, conntrack, DNS, proxies, or firewall rules.

## h. Error paths & resource exhaustion
- **Checked**:
  - `qubes/tools/__init__.py:77-86`: `super().parse_args` exits cleanly via `argparse` on invalid flags; exceptions from `qubes.Qubes(...)` propagate to `qubesd.py:60-63` where `loop.close()` runs in the `except:` block.
  - `qubes/tools/__init__.py:88-107`: `levels[min(verbose, 2)]` can raise `IndexError` on 5+ `-q` flags (dom0-local startup only).
  - `qubes/tools/__init__.py:123-129`: `AttributeError` caught when falling back from `module.parser` to `module.get_parser()`, raising clean `AttributeError` if absent.
  - `qubes/tools/qubes_create.py:44-52`: Explicit event loop creation for Python 3.14+ (`get_event_loop` / `new_event_loop` / `set_event_loop` / `run_until_complete`) does not call `loop.close()` before returning `0` (unlike `r43`'s `asyncio.run(...)`), which is harmless for CLI exit and unreachable from any untrusted domain.
- **Result**: Clean. No untrusted domain can trigger exceptions, leaks, or unbounded resource consumption through either file.

## i. Historical QSB & duplicate check
- **Checked**:
  - Searched `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/` for `tools/__init__`, `qubes_create`, `qubes-create`, `QubesArgumentParser`, `set_qubes_verbosity`, `get_parser_for_command`, and `create_empty_store`.
  - Compared `r44` against `r43` (`/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/tools/__init__.py` and `qubes_create.py`, plus `r43-delta.tsv`).
  - Checked cross-repo semantic neighbors via `qubesidx.py similar` and `qubesidx.py query`.
- **Result**: Clean. Zero historical QSBs or prior audit advisories target either file. The `r43` -> `r44` delta removed legacy CLI helpers from `qubes/tools/__init__.py` (596 -> 131 lines), added the `namespace.debug` branch to `set_qubes_verbosity`, and replaced `asyncio.run` with explicit loop setup in `qubes_create.py`. None of those changes introduced a cross-boundary security defect.
