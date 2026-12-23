No leads

### Why each bug-class sweep came back clean

- **a. C memory & integer safety:** `qubes-core-admin/qvm-tools/qubes-bug-report` (lines 1-228, identical in `r43` and `r44`) is a pure Python 3 CLI tool with no C/native memory management, and `report()` (`:121-133`) formats a static `'{title}\n{content}\n'` template that does not evaluate format tokens inside untrusted strings.
- **b. Shared memory & double-fetch:** No shared memory, grant tables, or QubesDB/XenStore TOCTOU security checks exist; state changes between `is_qube_running()` (`:46`) and `qvm-run` (`:18,:53`) only trigger caught `CalledProcessError` exceptions.
- **c. Path, filename & filesystem safety:** `main()` validates `args.vmname` via `qube_exist()` (`qvm-check --quiet`, `:172,:196`) before building `/var/log/qubes/<prefix>.<qube_name>.log` (`:96-105`) or `~/<qube_name>_bug-report_<HHMMSS>.md` (`:180-186`), confining `qube_name` to valid Qubes VM names (no `/`) inside dom0-owned directories.
- **d. Protocol framing & escaping:**
  - `is_program_installed_in_qube()` (`:18`) invokes `qvm-run` without `--pass-io`, redirecting guest stdio to `DEVNULL`.
  - `get_qube_packages()` (`:53`) invokes `['qvm-run', qube_name, '--pass-io', '--no-color-output', pkg_list_cmd]` over a pipe without `--filter-escape-chars`; however, placing `qube_name` before `--pass-io` causes `qvm-run`'s `argparse.REMAINDER` parser (`qubesadmin/tools/qvm_run.py:175-199`) to parse `VMNAME=None, cmd=qube_name` (`domains=[]`) and exit with status `2` locally in dom0 before contacting `qubesd` or the guest (silently caught at `:57`), so zero guest bytes are read.
  - Per-qube log files read in `get_log_file_content()` / `get_log_file()` (`:94-107,:157-164`) are written by dom0 daemons (`qubes-guid`, `pacat-simple-vchan`, `qubesdb-daemon`, `qrexec-daemon`) that strip control and escape characters from guest-supplied strings before logging.
- **e. Command & option injection:** All `subprocess` calls (`:18,:31,:53,:68,:111,:147,:152,:172`) pass explicit `argv` lists (`shell=False`), guest commands are built strictly from hardcoded dictionary constants (`:17,:44`), and CLI VM names originate from the interactive dom0 user.
- **f. Policy, authorization & state machine:** `qubes-bug-report` is an interactive dom0 user tool (`/usr/bin/qubes-bug-report`) with no automatic callers from `qubesd`, `qrexec`, udev, or systemd.
- **g. Network & firewall:** No networking or firewall rules are touched.
- **h. Error paths & resource exhaustion:** Guest hangs during `is_program_installed_in_qube()` (`:18`) or large log reads in `get_log_file()` (`:162`) affect only the user's manual `qubes-bug-report` process, never wedging `qubesd`, `qrexec-daemon`, or other qubes.
- **i. Historical QSB & duplicate check:** Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `qubesidx.py similar`, and `qubesidx.py query`; no unfixed QSB variants are reachable here.

### Non-security functional / latent-hardening bugs noted

1. **`qubes-bug-report:53-58` (`get_qube_packages`):** Passing `qube_name` before `--pass-io --no-color-output` makes `qvm-run` exit `2` on every invocation (silently ignored by `except subprocess.CalledProcessError: pass`), leaving `## Qubes Packages` always empty. *Hardening note:* if this option order is ever fixed, `--filter-escape-chars` (and an output size/timeout bound) must be added at the same time because piped `qvm-run` defaults `filter_esc` to `False`.
2. **`qubes-bug-report:161-162` (`get_log_file`):** Missing `FileNotFoundError` handling crashes the script whenever any of `guid.<vm>.log`, `pacat.<vm>.log`, `qubesdb.<vm>.log`, or `qrexec.<vm>.log` does not exist (e.g., `sys-net`, `sys-firewall`, or any qube without audio/GUI).
3. **`qubes-bug-report:152-153` (`send_report`):** Calls `qvm-move-to-vm` (not installed in dom0, raising `FileNotFoundError` when `-d <destvm>` is used) and catches misspelled `subprocess.calledProcessError` (`AttributeError`).
