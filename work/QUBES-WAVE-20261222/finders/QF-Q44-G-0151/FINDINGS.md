# Security Audit Findings: Chunk Q44-G-0151

## LEAD Q44-G-0151-01 | qubes-core-agent-linux/qubes-rpc/qubes-open:23 | xdg-open ignores DE=generic on Xfce and executes .desktop files sent over qubes.OpenInVM

- **Trust boundary & call chain:** `compromised peer qube -> target AppVM` (cross-qube RPC).
  - Attacker qube invokes `qubes.OpenInVM` (e.g., via `qvm-open-in-vm` / `qrexec-client-vm`) targeting a peer AppVM (`qubes-core-admin/qubes-rpc-policy/90-default.policy:49`: `qubes.OpenInVM * @anyvm @anyvm ask`; or `@dispvm allow` on line 48).
  - Target qube runs `qubes-core-agent-linux/qubes-rpc/qubes.OpenInVM:2` -> `/usr/lib/qubes/vm-file-editor`.
  - `qubes-core-agent-linux/qubes-rpc/vm-file-editor.c:83-138` reads the attacker-controlled filename (allowing `[0-9a-zA-Z._-+@]`, including `.desktop`) and file contents into `/tmp/<QREXEC_REMOTE_DOMAIN>-XXXXXX/<fname>` (mode `0600`, or `0400` if `--view-only`).
  - `qubes-core-agent-linux/qubes-rpc/vm-file-editor.c:203` executes `execl("/usr/bin/qubes-open", "qubes-open", filename, (char*)NULL)`.
  - `qubes-core-agent-linux/qubes-rpc/qubes-open:3-6` sources `/etc/profile.d/qubes-session.sh` (and inherits `XDG_CURRENT_DESKTOP=XFCE` on Xfce templates), then lines 22-23 run `export DE=generic; xdg-open "$@"`.

- **Attacker control, vulnerable code, and failure mode:**
  The attacker controls the basename (including the `.desktop` suffix) and the full file contents of the opened file.

  ```sh
  # qubes-core-agent-linux/qubes-rpc/qubes-open:3-6, 22-26
  if [ -r /etc/profile.d/qubes-session.sh ]; then
      # shellcheck disable=SC1091
      . /etc/profile.d/qubes-session.sh
  fi
  ...
  export DE=generic
  xdg-open "$@"
  XDG_OPEN_EXIT_CODE=$?
  pidwait -A -f "$1"
  exit $XDG_OPEN_EXIT_CODE
  ```

  Inside `xdg-open`, `detectDE()` inspects `XDG_CURRENT_DESKTOP` before honoring `DE`, so on default Qubes Xfce templates `DE=generic` is overwritten with `DE=xfce`, routing to `open_xfce()` -> `exo-open "$1"`. `exo-open` treats `application/x-desktop` files as desktop launchers and executes their `Exec=` command directly as the target qube's user, ignoring non-executable file modes (`0600` and `--view-only` `0400`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Target qube runs an Xfce-based template (default in Qubes OS 4.3/4.4, where `exo-open` handles `xdg-open`).
  - For `peer qube -> target AppVM`, default policy `90-default.policy:49` prompts the user (`ask`), and the confirmation prompt does not display the filename; alternatively, a user policy may allow `qubes.OpenInVM` between two qubes. For `@dispvm`, `90-default.policy:48` allows the call without confirmation, though execution stays inside the newly spawned disposable qube.
  - Note: behavior on KDE/GNOME templates was not re-tested here (existing tracker proof notes `exo-open` on Xfce Fedora 44 and Debian 13 as the affected path).

- **Decisive verification observation:**
  Send a non-executable `.desktop` file with a benign `Exec=` marker command (both editable and `--view-only`) via `qubes.OpenInVM` to an Xfce target qube. Before fix, the `Exec=` command runs as the target qube's user and creates the marker; after refusing `application/x-desktop` (or preventing launcher execution) in `qubes-open`, `qubes-open` exits non-zero, `vm-file-editor` displays the unsupported-mimetype dialog, and no command executes.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Already reported** (still unpatched in `r44` and `r43`). Tracked in `history.tsv` and `ref/tracker/docs/submissions.md` as open PR `QubesOS/qubes-core-agent-linux#715` (`[open/sec:mid] qubes-open: refuse to open desktop entries`), with live proof at `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md`.

- **Comparison with `r43`:**
  **Present in `r43` as well.** `r43/qubes-core-agent-linux/qubes-rpc/qubes-open` is identical to `r44` except for a trailing blank line.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/qubes-open:<script-main>` top hits checked: `qubes-core-agent-linux/qubes-rpc/qvm-open-in-vm` (caller), `vm-file-editor.c` (caller), `qubes.OpenInVM` (wrapper), `qopen-in-vm.c` (sender), `qubes.StartApp` (only launches pre-installed `.desktop` entries from `xdg_data_dirs/applications`), `qubesagent/xdg.py:launch` (launcher helper used by `qubes.StartApp`).
  - `qubesidx.py query "xdg-open desktop file launcher execution OpenInVM"` and cross-repo `rg '\b(xdg-open|exo-open|DE=generic)\b' r44`: only `qubes-open:22-23` invokes `xdg-open` on untrusted cross-qube files/URLs (`app-menu/qubes-open-file-manager.desktop` runs `xdg-open .` locally). Note: Windows sibling `QubesOS/qubes-issues#11364` (`qubes.OpenInVM` batch execution in QWT) is tracked separately in `history.tsv`.

- **Confidence:** `high` — code path confirmed verbatim in `r44` and `r43`, `xdg-open` `detectDE()`/`open_xfce()` behavior verified, and already live-proven on Qubes OS 4.3.2 Xfce templates in `ref/tracker/`.

---

## LEAD Q44-G-0151-02 | qubes-core-agent-linux/qubes-rpc/qubes-open:25 | pidwait -A -f passes untrusted qubes.OpenURL URL as an unescaped POSIX ERE, enabling a cross-qube process/cmdline oracle and persistent hang

- **Trust boundary & call chain:** `compromised peer qube -> target AppVM` (and `untrusted URL -> DisposableVM lifecycle`) via cross-qube RPC `qubes.OpenURL`.
  - Attacker qube invokes `qubes.OpenURL` targeting a peer AppVM (`qubes-core-admin/qubes-rpc-policy/90-default.policy:53`: `qubes.OpenURL * @anyvm @anyvm ask`) or a DisposableVM (`90-default.policy:52`: `qubes.OpenURL * @anyvm @dispvm allow`).
  - Target qube runs `qubes-core-agent-linux/qubes-rpc/qubes.OpenURL:3-9`:
    ```sh
    read -r url

    case "$url" in
        http://*|\
        https://*|\
        ftp://*)
            exec qubes-open "$url"
            ;;
    ```
  - `qubes-core-agent-linux/qubes-rpc/qubes-open:23-25` runs `xdg-open "$@"` and then executes `pidwait -A -f "$1"`.
  - (Also reachable via `qubes.OpenInVM` -> `vm-file-editor.c:203`, where `filename` is constrained to `/tmp/<remote>-XXXXXX/[0-9a-zA-Z._-+@]+`, which still admits unescaped `.` and `+` ERE metacharacters.)

- **Attacker control, vulnerable code, and failure mode:**
  Via `qubes.OpenURL`, the attacker controls the entire `$url` argument (any bytes other than `\n` and NUL) as long as it starts with `http://`, `https://`, or `ftp://`. In particular, URL fragments and query strings may freely contain POSIX Extended Regular Expression metacharacters (`|`, `(`, `)`, `*`, `+`, `?`, `[...]`, `{m,n}`, `.`, `^`, `$`).

  ```sh
  # qubes-core-agent-linux/qubes-rpc/qubes-open:22-26
  export DE=generic
  xdg-open "$@"
  XDG_OPEN_EXIT_CODE=$?
  pidwait -A -f "$1"
  exit $XDG_OPEN_EXIT_CODE
  ```

  `pidwait` (from `procps-ng`, same matching engine as `pgrep`) interprets its operand as a **POSIX Extended Regular Expression** (`regcomp(..., REG_EXTENDED)`), and `-f` matches that regex against `/proc/<pid>/cmdline` for every non-ancestor process (`-A` excludes only `pidwait` and its direct ancestors `qubes-open` -> `qrexec-agent` -> PID 1). Because `/proc/<pid>/cmdline` is world-readable by default on Linux templates (without `hidepid`) and `pidfd_open(2)` does not require matching UID, `pidwait` matches both user and root non-ancestor processes in the target qube.

  This causes two cross-boundary security impacts and one functional failure:
  1. **Cross-qube process & command-line existence/exit-time oracle (`peer qube -> target AppVM`):** When the attacker sends a valid URL with an ERE alternation branch in the fragment (e.g., `https://example.com/#|<regex>` such as `https://example.com/#|keepassxc` or `https://example.com/#|.*secret\.pdf`), and the target AppVM already has a browser running, `xdg-open` delegates the URL to the existing browser instance and returns immediately without any process retaining `$url` in `/proc/<pid>/cmdline`. `pidwait -A -f "$1"` then immediately exits (causing `qubes.OpenURL` to close with EOF and status 0) if no running process matches `<regex>`, or **blocks until all matching processes exit** if any process matches `<regex>`. Even when no browser was already open, `pidwait` stays blocked after the user closes the browser if and only if another process matches `<regex>`. Because the calling qube observes when the `qubes.OpenURL` RPC call terminates, it learns whether arbitrary applications, open document paths passed on argv, or SSH destinations are active in the target qube and when they terminate.
  2. **Persistent RPC hang / DispVM auto-shutdown DoS and regex compilation DoS:** If the attacker appends an alternation matching any long-lived non-ancestor process in the target qube (e.g., `https://example.com/#|qubes-gui`, `|dbus-daemon`, or `|xfwm4`), `pidwait` blocks indefinitely for the lifetime of the qube. Under default `qubes.OpenURL * @anyvm @dispvm allow` (or whenever a user opens a malicious link from a webpage/email in a DisposableVM via `qvm-open-in-dvm`), the DisposableVM never terminates automatically after the user closes the browser, silently holding RAM and VM slots until manually killed. Additionally, crafted nested bounded repetitions (e.g., `{1,255}{1,255}`) can induce high memory/CPU consumption in glibc `regcomp()` inside `pidwait` in the target qube.
  3. **Missing `--` and broken `qubes.OpenInVM` wait (same root cause):** `pidwait -A -f "$1"` omits `--` (mitigated for `qubes.OpenURL` and `vm-file-editor` by scheme/`/tmp/` prefixes, but exposed to direct callers) and treats `+` in `vm-file-editor`-allowed filenames (such as `c++.txt`) as an ERE quantifier, causing `pidwait` to fail with syntax error or miss the viewer process and exit prematurely.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - For the cross-qube process/cmdline oracle (`peer qube -> target AppVM`), `qubes.OpenURL` must be allowed to the target AppVM: under `90-default.policy:53` this requires the user to approve the `qubes.OpenURL` prompt (which does not display the URL) or have a custom `allow` policy (common for mail/chat qube -> browser qube workflows).
  - For the DispVM auto-shutdown DoS, `90-default.policy:52` allows `qubes.OpenURL * @anyvm @dispvm allow` with no prompt (and any user clicking a malicious link configured to open in a DispVM triggers it).
  - Unverified runtime assumptions to confirm on a live Qubes 4.3/4.4 template: (1) confirm target template `procps-ng` `pidwait` version/flags (checked `procps-ng 4.0.4` `pidwait(1)` locally); (2) confirm browser remote-open leaves no `$url` in `/proc/<pid>/cmdline` in default Firefox/Chromium packages on Fedora/Debian templates; (3) confirm `/proc` is mounted without `hidepid` in default Qubes templates (standard Fedora/Debian behavior, not verified live here).

- **Decisive verification observation:**
  In a target AppVM with a browser running and a distinct marker process running (e.g., `sleep 300`), compare two `qubes.OpenURL` calls from a peer qube: one with a fragment alternation matching a nonexistent process name (`https://example.com/#|nonexistent_marker_xyz`) and one matching the running marker (`https://example.com/#|sleep 300`). Before fix, the first `qubes.OpenURL` call returns immediately upon browser tab handoff while the second blocks until `sleep 300` exits; similarly, opening `https://example.com/#|qubes-gui` in a DisposableVM leaves `qubes-open`/`pidwait` hanging and prevents automatic DispVM shutdown after the browser is closed. After escaping ERE metacharacters (or restricting/replacing the `pidwait -f` match so `$1` is matched literally and with `--`), both URLs return identically once the launched viewer/browser exits, and DispVM shutdown is unaffected.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New.** Searching `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `pidwait` returned zero hits; `QubesOS/qubes-core-agent-linux#715` (`qubes-open: refuse to open desktop entries`) only adds an `application/x-desktop` check before `xdg-open` and does not modify `pidwait -A -f "$1"`.

- **Comparison with `r43`:**
  **Present in `r43` as well.** `r43/qubes-core-agent-linux/qubes-rpc/qubes-open:25` has the identical `pidwait -A -f "$1"` line.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/qubes-open:<script-main>`: checked top hits (`qvm-open-in-vm`, `vm-file-editor.c`, `qubes.OpenInVM`, `qopen-in-vm.c`, `qubes.StartApp`, `qubesagent/xdg.py:launch`); `qubesagent/xdg.py` waits using `GLib.child_watch_add` on spawned PIDs / D-Bus `NameOwnerChanged`, not `pidwait`/`pgrep`.
  - `qubesidx.py query "pidwait pgrep pkill untrusted regex process cmdline wait"` and cross-repo `rg '\b(pidwait|pgrep|pkill)\b' r44`: only 6 hits across the entire `r44` tree; the other 4 hits are hardcoded literals in `qubes-core-admin` tests (`pkill socat`, `pkill -f setup-wizard-dist`, `pkill dnsmasq`). No other production code passes untrusted input to `pidwait`/`pgrep`/`pkill`.

- **Confidence:** `high` — both `qubes.OpenURL:3-9` and `qubes-open:25` are verbatim in `r44`/`r43`, `pidwait(1)` explicitly specifies POSIX ERE matching against `/proc/<pid>/cmdline` for all non-ancestor processes, and both the cross-qube oracle and DispVM hang follow directly without special environment tricks.
