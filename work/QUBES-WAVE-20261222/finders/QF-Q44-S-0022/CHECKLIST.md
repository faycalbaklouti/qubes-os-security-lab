# Whole-Chunk Bug-Class Sweep — Q44-S-0022 (`qubes-core-admin/qvm-tools/qubes-bug-report:1-228`)

## a. C memory & integer safety
- **Checked:** `qubes-core-admin/qvm-tools/qubes-bug-report:1-228` (pure Python 3 script; no C code, ctypes, C extensions, or binary struct packing). Also checked Python format-string safety at `qubes-bug-report:121-133` (`template.format(title=title_text, content=content_text)`).
- **Found:** Clean. `template` is a hardcoded literal (`'{title}\n{content}\n'`) so `str.format()` does not parse format placeholders inside `title_text` or `content_text`.

## b. Shared memory & double-fetch
- **Checked:** VM existence and running-state checks across `qubes-bug-report:196-198` (`qube_exist`), `:46` and `:145` (`is_qube_running` via `virsh -c xen:/// domstate`), and subsequent `qvm-prefs` / `qvm-run` / `qvm-start` calls (`:18`, `:53`, `:111`, `:147`).
- **Found:** Clean. No Xen grant rings, vchan shared memory, or QubesDB/XenStore TOCTOU races exist. A VM stopping between `is_qube_running` (`:46`) and `qvm-run` (`:18,:53`) only causes `qvm-run` to return non-zero, caught by `except subprocess.CalledProcessError:` at `:20` and `:57`.

## c. Path, filename & filesystem safety
- **Checked:**
  - `get_log_file_content` (`qubes-bug-report:94-107`) and `get_log_file` (`:157-164`): reads `/var/log/qubes/{guid,pacat,qubesdb,qrexec}.<qube_name>.log`.
  - `get_report_file_path` (`:180-186`) and `write_report` (`:138-140`): writes `expanduser("~") + "/" + qube_name + "_bug-report_" + time.strftime("%H%M%S") + ".md"`.
- **Found:** Clean for cross-boundary security. `main` validates `args.vmname` via `qube_exist` (`qvm-check --quiet`, `:172,:196`) before constructing any path, restricting `qube_name` to existing Qubes VM names (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, containing no `/`). Both `/var/log/qubes` and the dom0 user's `$HOME` are root/dom0-owned directories inaccessible to guests, so no guest-controlled symlink/hardlink race or `..` traversal is possible. (Non-security reliability bug: `get_log_file` at `:161` does not catch `FileNotFoundError` when one of the four log files is absent, e.g., `pacat.<vm>.log` on a headless/no-audio qube.)

## d. Protocol framing & escaping
- **Checked:**
  - Markdown wrapping in `wrap_code` (`qubes-bug-report:75-78`) and headings in `create_heading` (`:80-90`).
  - Terminal escape-sequence exposure in `get_qube_packages` (`:53`), `get_log_file` (`:161-162`), and `main` (`:204`, `print(report_content)` under `-p`/`--print-report`).
- **Found:** Clean under Qubes OS R4.3/R4.4 defaults (with one latent masked defect noted):
  1. At `qubes-bug-report:53`, `subprocess.check_output(['qvm-run', qube_name, '--pass-io', '--no-color-output', pkg_list_cmd], stderr=open(os.devnull, 'w'))` omits `--filter-escape-chars` while piping `stdout` (`isatty(1) == False`, where `qvm-run` sets `filter_esc=False`). However, because `qube_name` is placed *before* `--pass-io` and `--no-color-output`, `qvm-run`'s `argparse.REMAINDER` parser (`qubesadmin/tools/qvm_run.py:175-199`) parses `VMNAME=None`, `cmd=qube_name`, `cmd_args=['--pass-io', '--no-color-output', pkg_list_cmd]` and exits with code `2` locally in dom0 before contacting `qubesd` or the guest; `:57` silently catches `CalledProcessError`. Zero guest bytes ever return from `get_qube_packages`.
  2. For `/var/log/qubes/{guid,pacat,qubesdb,qrexec}.<qube_name>.log` read at `:99-105,:161-162`, all four dom0 daemons sanitize guest-supplied strings before logging (`xside.c:3450` `sanitize_string_from_vm`, `db-cmds.c:37` `verify_path`, `qrexec-daemon.c:1399-1525` `validate_request_id`/`sanitize_name`, `pacat-simple-vchan.c` logs no guest strings, and `QubesLocal.run_service` defaults `stderr=subprocess.PIPE` so dom0 RPC subcalls do not write raw guest stderr into `qrexec.<vm>.log`).

## e. Command & option injection (Shell/C/Python)
- **Checked:** Every `subprocess` invocation in `qubes-bug-report`:
  - `:18`: `['qvm-run', '--no-color-output', qube_name, command]` (`command` is `'command -v ' + program` where `program` is from hardcoded keys `'dpkg'`, `'pacman'`, `'rpm'` at `:44`).
  - `:31`: `["virsh", "-c", "xen:///", "domstate", qube_name]`
  - `:53`: `['qvm-run', qube_name, '--pass-io', '--no-color-output', pkg_list_cmd]` (`pkg_list_cmd` from constant dict at `:44`).
  - `:68`: `["rpm", "-qa", "qubes-*"]`
  - `:111`: `["qvm-prefs", qube_name]`
  - `:147`: `["qvm-start", dest_qube]`
  - `:152`: `["qvm-move-to-vm", dest_qube, file_path]`
  - `:172`: `["qvm-check", "--quiet", qube_name]`
- **Found:** Clean. Every external command uses an explicit argument list with `shell=False`. Commands executed *inside* the target guest (`command -v ...` and `pkg_cmd[...]`) are built solely from hardcoded constants (`:17,:44`). `qube_exist` (`:172`) lacks `--` before `qube_name`, but `qube_name` and `dest_qube` come exclusively from the dom0 user's local CLI `sys.argv`, and valid Qubes VM names always start with `[a-zA-Z]`.

## f. Policy, authorization & state machine
- **Checked:** Script installation (`qubes-core-admin/Makefile:174` -> `/usr/bin/qubes-bug-report`, `rpm_spec/core-dom0.spec.in:343`) and all callers across `r44` (`grep -rn qubes-bug-report` and `qubesidx.py callers`).
- **Found:** Clean. `qubes-bug-report` is never invoked by `qubesd`, `qrexec-daemon`, `/etc/qubes-rpc/*`, udev, or systemd; it runs only when manually invoked by a dom0 user. When `-d <destvm>` is passed (`:212-214`), exporting the report to `<destvm>` is explicit user-requested behavior (and currently fails locally because `qvm-move-to-vm` is not installed in dom0).

## g. Network & firewall
- **Checked:** `qubes-bug-report:1-228`.
- **Found:** Clean (no network, routing, nftables/iptables, DNS, or proxy logic exists in this file).

## h. Error paths & resource exhaustion
- **Checked:**
  - Unclosed `open(os.devnull, 'w')` handles at `qubes-bug-report:18` and `:53` (at most 6 FDs per short-lived CLI run).
  - Guest stalling `qvm-run --no-color-output <qube_name> 'command -v ...'` at `:18` (no `timeout=` parameter; affects only the user's interactive `qubes-bug-report` process, not `qubesd` or other qubes).
  - Unbounded `log.read()` at `:162` on `/var/log/qubes/{guid,pacat,qubesdb,qrexec}.<qube_name>.log` (reads existing dom0 log files into the short-lived CLI's memory).
  - Exception handling bugs in `get_log_file` (`:161`, uncaught `FileNotFoundError`) and `send_report` (`:152-153`, `qvm-move-to-vm` missing in dom0 -> uncaught `FileNotFoundError`, plus typo `except subprocess.calledProcessError:` -> `AttributeError`).
- **Found:** Clean for cross-boundary security (no persistent dom0/daemon denial of service; functional bugs only affect the manual CLI invocation).

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ALL-LEADS.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, and `diff -u` against `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qvm-tools/qubes-bug-report` (identical between `r43` and `r44`). Checked QSB-118 (`qvm-copy-to-vm` error reporting in dom0) and `AUDIT:exp-u62-2026-12-15` / `AUDIT:exp-u48-2026-12-14` (`qvm-run` `--filter-escape-chars` behavior when piped vs TTY). Also compared sibling `qubes-core-admin/qvm-tools/qubes-hcl-report:515,520` (which explicitly passes `--filter-escape-chars --`).
- **Found:** No historical QSBs or prior security leads target `qubes-bug-report`, and no exploitable cross-boundary security defect is reachable under Qubes OS defaults.
