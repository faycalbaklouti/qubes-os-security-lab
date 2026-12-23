# Bug-Class Checklist — Chunk Q44-G-0051

Target file: `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession:1-42` (tree `r44`, POSIX `/bin/sh`, 3 entries: `<script-main>`, `wait_self_session`, `main`).

## a. C memory & integer safety
- Checked: `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession:1-42` is a POSIX shell script, so C buffer/integer/UAF/format-string bugs do not directly occur inside the chunk.
- Caller handoff checked: `qubes-core-qrexec/libqrexec/exec.c:931-949` (`exec_wait_for_session` uses `find_file` with bounds check `path_length + name_length + 1 >= buffer_size` at `exec.c:383`), `qubes-core-qrexec/daemon/qrexec-daemon-common.c:372-414`, and `qubes-core-qrexec/agent/qrexec-agent.c:552-591`.
- Result: clean.

## b. Shared memory & double-fetch
- Checked: No Xen grant rings, vchan rings, or X11 shared memory are mapped or accessed by `qubes.WaitForSession:1-42`.
- QubesDB and filesystem polling checked at `qubes.WaitForSession:7` (`qubesdb-read --default=True /qubes-gui-enabled`), `qubes.WaitForSession:9` (`qubesdb-read /default-user`), and `qubes.WaitForSession:10-12` (`while ! test -e "/var/run/qubes/qrexec-server.$user.sock"`). Both QubesDB entries are populated in the local domain's isolated QubesDB by trusted dom0 (`qubes-core-admin/qubes/ext/gui.py:191,227`, `qubes-core-admin/qubes/vm/qubesvm.py:3284`); no remote qube can write them. The `test -e` poll only gates continuation until the local fork-server socket appears and performs no follow-up file open/write on that path.
- Result: clean.

## c. Path, filename & filesystem safety
- Checked:
  - `qubes.WaitForSession:10`: `test -e "/var/run/qubes/qrexec-server.$user.sock"` — path is double-quoted, begins with `/var/run/qubes/` (cannot be parsed as a `test` option), and is read-only (`stat(2)` existence test only; no symlink write, creation, or removal). Even if local QubesDB `/default-user` were modified intra-VM, no cross-boundary impact or file corruption occurs.
  - `qubes.WaitForSession:15-16`: `XDG_RUNTIME_DIR` defaults to `"/run/user/$(id -u)"` and `DBUS_SESSION_BUS_ADDRESS` defaults to `"unix:path=${XDG_RUNTIME_DIR}/bus"`. Neither is controlled by a remote domain over qrexec (qrexec strips/controls `QREXEC_*` and does not forward arbitrary caller environment variables, `libqrexec/exec.c:135-210`).
- Result: clean.

## d. Protocol framing & escaping
- Checked:
  - `qubes.WaitForSession:1-42` never reads `stdin`, never writes to `stdout`, and never prints `$QREXEC_SERVICE_ARGUMENT` or `$QREXEC_REMOTE_DOMAIN`.
  - `qubes.WaitForSession:19,21,38` write `systemctl --user` status, failed unit list (`LC_ALL=C TERM=dumb systemctl --user --failed --legend=no`), or literal `"No argument is allowed"` to `stderr` (`>&2`).
  - Checked where `stderr` goes on every call path:
    - Dom0 `wait-for-session=1` services (`qubes.WindowIconUpdater`, policy `qubes-gui-daemon/common/90-default-gui-daemon.policy:14`): `qrexec-daemon.c:366-380` redirects fd 1 and fd 2 to `/var/log/qubes/qrexec.<vm>.log` before `run_qrexec_to_dom0` -> `wait_for_session_maybe` (`daemon/qrexec-daemon-common.c:532`), so `stderr` never reaches the guest's vchan.
    - VM `wait-for-session=1` services (`agent/qrexec-agent.c:552-591`): `wait_for_session_maybe` inherits `qrexec-agent`'s systemd journal `stderr`, not the peer's vchan.
    - `qubes-app-linux-split-gpg/qubes.Gpg.service:33`: redirects both stdout and stderr to `/dev/null`.
    - Dom0 preload startup (`qubes-core-admin/qubes/vm/dispvm.py:663,689`): dom0 calls `qubes.WaitForSession` inside the DispVM and sanitizes combined output via `qubes.utils.sanitize_stderr_for_log(e.stdout)`.
- Result: clean.

## e. Command & option injection (Shell/C/Python)
- Checked every variable expansion and command invocation across `qubes.WaitForSession:1-42`:
  - Line 2: `set -eu`.
  - Line 6: `! test "$in_dom0" = "true"` — quoted; `$in_dom0` is strictly `""` or `"true"` (lines 28-30).
  - Line 7: `test "$(qubesdb-read --default=True /qubes-gui-enabled)" = "True"` — quoted; 3-argument POSIX `test "$a" = "True"` treats `$a` as a literal string even for `-a`/`!`/`(`.
  - Line 9: `user="$(qubesdb-read /default-user || echo 'user')"` — quoted; safe under `set -e`.
  - Line 10: `while ! test -e "/var/run/qubes/qrexec-server.$user.sock"; do` — quoted; prefixed with `/var/run/qubes/`.
  - Lines 15-17: `true "${XDG_RUNTIME_DIR:="/run/user/$(id -u)"}"`, `true "${DBUS_SESSION_BUS_ADDRESS:="unix:path=${XDG_RUNTIME_DIR}/bus"}"`, `export DBUS_SESSION_BUS_ADDRESS` — quoted; `id -u` is numeric.
  - Lines 19, 21: fixed literal arguments to `systemctl --user`.
  - Lines 20, 23: `"$rc"` is strictly numeric `$?` (0-255).
  - Line 27: `arg="${QREXEC_SERVICE_ARGUMENT-}"` — quoted, safe under `set -u`.
  - Line 29: `command -v qrexec-client >/dev/null` — fixed literal.
  - Lines 32-39: `case "${arg}" in` — does not expand or execute `$arg`; positional `$@` and `$QREXEC_REMOTE_DOMAIN` are completely unused.
  - `PATH` is inherited only from trusted local init/daemon environments (`qubesd`/`runuser`, `qubes-qrexec-agent.service`, PAM login session), never from an untrusted remote VM.
- Result: clean.

## f. Policy, authorization & state machine
- Checked all `.policy` and `*.config` files across `r44`:
  - Direct RPC calls to `qubes.WaitForSession`: no default allow/ask rule exists in `qubes-core-admin/qubes-rpc-policy/90-default.policy`, `qubes-gui-daemon/common/90-default-gui-daemon.policy`, or `qubes-core-qrexec/policy.d/*`. All VM-initiated direct calls to `qubes.WaitForSession` are denied by default.
  - Indirect calls via `wait-for-session=1`:
    - Dom0: only `qubes.WindowIconUpdater` (`qubes-gui-daemon/window-icon-updater/qubes.WindowIconUpdater.config:1`, policy `@anyvm dom0 allow`). Runs in dom0 as the dom0 desktop user (`qubes/vm/qubesvm.py:2572-2579`). `command -v qrexec-client` succeeds (`in_dom0="true"`), skipping lines 6-13.
    - Peer VMs: `qubes.StartApp`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.VMExecGUI`, `qubes.VMShell+WaitForSession` are `allow` only to `@dispvm` (fresh DispVM owned by caller) and `ask` or `deny` to `@anyvm`; `qubes.SelectFile`, `qubes.SelectDirectory`, `qubes.InstallUpdatesGUI`, `qubes.ShowInTerminal` are denied by default.
- Non-security functional observations recorded (not cross-boundary security defects):
  1. `qubes.WaitForSession:36-39` (`main`): when `QREXEC_SERVICE_ARGUMENT` is non-empty, `echo "No argument is allowed" >&2` executes without `exit 1`, so the script exits `0` instead of non-zero. If a peer VM calls `qubes.Gpg+<arg>` (`qubes-app-linux-split-gpg/qubes.Gpg.service:33`, default policy `ask`), `qubes.Gpg.service` inherits `QREXEC_SERVICE_ARGUMENT` when invoking `/etc/qubes-rpc/qubes.WaitForSession >/dev/null 2>/dev/null`, causing it to skip waiting; however, `qubes.Gpg.service` already ignores the exit status and `zenity --question ... || exit 1` fails closed (denying GPG access).
  2. `qubes.WaitForSession:15-21` (`wait_self_session`) when invoked from `qrexec-agent.c:567-577`: `qrexec-agent` runs as UID 0 (`systemd/qubes-qrexec-agent.service`) and does not drop privileges before calling `exec_wait_for_session`, so `id -u` is `0` (`/run/user/0/bus`) rather than the target user's session. After waiting for `qrexec-server.$user.sock`, `systemctl --user` fails immediately as root and `qrexec-agent.c:814-828` proceeds regardless of exit status. `qubes-rpc-config/README:77-79` explicitly documents that services must not rely on `wait-for-session=true` for security.
  3. `qubes.WaitForSession:29-31` (`main`): `command -v qrexec-client` treats any domain with `qubes-core-qrexec-dom0` installed as dom0; cannot be triggered by an untrusted peer.
- Result: clean of cross-boundary security defects.

## g. Network & firewall
- Checked: `qubes.WaitForSession:1-42` performs no network, routing, DNS, or nftables/iptables operations; it interacts only with local QubesDB, local `/var/run/qubes/qrexec-server.$user.sock`, and local user D-Bus `/run/user/<uid>/bus`.
- Result: clean.

## h. Error paths & resource exhaustion
- Checked:
  - `qubes.WaitForSession:10-12`: infinite `while ! test -e "/var/run/qubes/qrexec-server.$user.sock"; do sleep 0.1; done` loop only runs when `! "$in_dom0" = "true"` and `/qubes-gui-enabled` is `"True"`. In dom0 (`in_dom0="true"`), this loop is skipped entirely; `systemctl --user --wait is-system-running` returns immediately once logged in or fails immediately if no user bus exists yet, and dom0 per-VM concurrency is bounded by `qrexec-daemon.c:99` `policy_pending[MAX_CLIENTS]`. In VMs, `qrexec-agent.c:557` coalesces all concurrent `wait-for-session` triggers into a single `wait_for_session_pid` child, and `qubes-rpc-config/README:75-77` documents the intentional absence of a timeout when GUI never starts.
  - `qubes.WaitForSession:15`: `XDG_RUNTIME_DIR` is assigned without `export`, while `DBUS_SESSION_BUS_ADDRESS` is exported on line 17 (which `systemctl --user` / `sd-bus` consults first).
  - `qubes.WaitForSession:21`: `systemctl --user --failed --legend=no >&2` is unguarded under `set -e`, so if the user bus is absent it exits with code 1 (matching `$rc=1` anyway).
  - `qubes-core-admin/qubes/vm/dispvm.py:662`: dom0 wraps its RPC call to a DispVM's `qubes.WaitForSession` with `asyncio.wait_for(..., timeout=timeout)`.
- Result: clean.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-087` (`qubes-secpack/QSBs/qsb-087-2022.txt`, log injection via `qubes.WindowIconUpdater`): `qubes.WaitForSession` never logs attacker-controlled strings (`QREXEC_REMOTE_DOMAIN` and `QREXEC_SERVICE_ARGUMENT` are never printed).
  - `ADV:87-MEDIUM-OPTIN-qubes-ansible-restored-disp-mgmt-qube-gets-root`: references `qubes.WaitForSession` only as an ansible proxy helper, unrelated to `qubes-rpc-base/qubes.WaitForSession`.
  - Prior upstream PRs recorded in `ref/tracker/work/STYLE-QREXEC-IPC/data/maintainer-comments.jsonl`: PR #109 (stdin username unused), PR #153 (`qubes-rpc-config/README` non-security note), PR #217 (`0dc9006`, unified `qubes-rpc-base/qubes.WaitForSession` replacing `r43`'s split `qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession` and `qubes-core-agent-linux/qubes-rpc/qubes.WaitForSession`), PR #229 (`cae12d5`, reporting failure reason to stderr), PR #247 (stdin handling discussion).
  - `r43` comparison: `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession` is absent in `r43`; `r43` had two separate scripts (`qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession` waiting on `guid-running.<ID>`, and `qubes-core-agent-linux/qubes-rpc/qubes.WaitForSession` waiting on `qrexec-server.$user.sock` + `systemctl --user`). The `r44` unification removed the `r43` dom0 infinite wait on `guid-running.<ID>` for headless VMs and introduces no new cross-boundary security regressions.
- Result: clean.
