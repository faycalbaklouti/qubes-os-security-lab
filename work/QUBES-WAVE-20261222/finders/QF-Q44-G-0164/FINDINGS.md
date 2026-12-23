## LEAD Q44-G-0164-01 | qubes-app-linux-split-gpg/qubes.Gpg.service:32 | Parked pre-authorized qubes.Gpg connections bypass QUBES_GPG_AUTOACCEPT timeout and defer private-key use past notification expiry

- **Trust boundary & call chain**:
  - Boundary: `guest (frontend AppVM) -> VaultVM`.
  - Call chain: Frontend AppVM invokes `/usr/lib/qubes/qrexec-client-vm <vault> qubes.Gpg` (directly or via `qubes-gpg-client`) -> dom0 qrexec policy (`allow` for `qubes.Gpg`, the documented Split GPG policy since VaultVM prompts) -> VaultVM `qrexec-agent` -> `libqrexec/exec.c:188-203` / `qubes-rpc-multiplexer:63` -> `/etc/qubes-rpc/qubes.Gpg` (`qubes-app-linux-split-gpg/qubes.Gpg.service:20-40`) -> `/usr/lib/qubes-gpg-split/gpg-server /usr/bin/gpg2 "$QREXEC_REMOTE_DOMAIN"` (`qubes-app-linux-split-gpg/src/gpg-server.c:39`) -> `prepare_pipes_and_run` (`src/gpg-common.c:556`) -> `process_io` / `process_in` (`src/multiplex.c:91`).

- **Attacker control, vulnerable code, and failure mode**:
  - The compromised frontend AppVM controls when it opens `qubes.Gpg` connections, how many concurrent connections it opens (up to qrexec's `MAX_FDS` slot limit), and when it writes `struct command_hdr` and payload data to each connection's stdin.
  - Vulnerable code (`qubes-app-linux-split-gpg/qubes.Gpg.service:29-40`):
    ```sh
    stat_file="/var/run/qubes-gpg-split/stat.$QREXEC_REMOTE_DOMAIN"
    stat_time=$(stat -c %Y "$stat_file" 2>/dev/null || echo 0)
    now=$(date +%s)
    if [ $(($stat_time + $QUBES_GPG_AUTOACCEPT)) -lt "$now" ]; then
        echo "$USER" | /etc/qubes-rpc/qubes.WaitForSession >/dev/null 2>/dev/null
        msg_text="Do you allow VM '$QREXEC_REMOTE_DOMAIN' to access your GPG keys"
        msg_text="$msg_text\n(now and for the following $(unit $days)$(unit $hours)$(unit $minutes)$(unit $seconds))?"
        zenity --question --no-wrap --text "$msg_text" 2>/dev/null </dev/null >/dev/null || exit 1
        touch "$stat_file"
    fi
    notify-send "Keyring access from domain: $QREXEC_REMOTE_DOMAIN" --expire-time=1000 </dev/null >/dev/null 2>/dev/null &
    /usr/lib/qubes-gpg-split/gpg-server /usr/bin/gpg2 "$QREXEC_REMOTE_DOMAIN"
    ```
  - `qubes.Gpg.service` checks the auto-accept timestamp (`line 32`) and fires the transient 1-second `notify-send` banner (`line 39`) once at connection setup, before `gpg-server` reads any request header or data. Neither `qubes.Gpg.service:40`, `src/gpg-server.c:39` (`read(0, &untrusted_hdr, sizeof(untrusted_hdr))`), `src/multiplex.c:91` (`process_in`), nor `qubes-core-qrexec/libqrexec/process_io.c:301` enforces an idle timeout or re-checks `stat_file` once `command_hdr` or stdin payload arrives.
  - During a single legitimate 5-minute approval window (default `QUBES_GPG_AUTOACCEPT=300`, or within the same second under `QUBES_GPG_AUTOACCEPT=0` via `LEAD Q44-G-0164-02`), a compromised frontend opens multiple `qubes.Gpg` connections and leaves stdin open without sending `command_hdr` (or sends `--sign`/`--decrypt` and delays stdin frames). Each connection passes line 32 without prompting, fires `notify-send` immediately while legitimate GPG activity is expected, and parks indefinitely in `gpg-server`. Hours or days later — long after the 5-minute authorization window has expired — the frontend writes an arbitrary `command_hdr` (e.g., `-s` or `-d`) and newly arrived ciphertext or message to a parked connection and receives a valid private-key signature or decryption with zero confirmation prompt and zero desktop notification.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Classic Split GPG (`qubes-gpg-split`) configured between a frontend AppVM and a VaultVM with the documented `qubes.Gpg * <client> @default allow target=<vault>` policy (note: Qubes OS 4.3/4.4 no longer ships a default `qubes.Gpg` policy file, so Split GPG is opt-in, and its documentation and test suite `tests/splitgpg/tests.py:71` use `allow` because `qubes.Gpg.service` provides the VaultVM prompt).
  - The user approves at least one legitimate GPG access from the compromised frontend AppVM while the VaultVM remains running.
  - Note: even under a dom0 `ask` policy, a single approved connection can be parked to delay the actual private-key operation indefinitely past notification/user attention, though `allow` permits banking many future operations from a single 5-minute window.
  - Unverified assumption: exact maximum concurrent parked connections in a live VaultVM before hitting `qrexec-agent` `MAX_FDS` or desktop notification coalescing behavior.

- **Decisive verification observation**:
  - Approve one `qubes.Gpg` request from frontend to VaultVM (with a short `QUBES_GPG_AUTOACCEPT`, e.g., 5 seconds), open a second `qubes.Gpg` RPC connection during the window without writing `command_hdr`, wait until well past `QUBES_GPG_AUTOACCEPT` expiry (confirming a brand-new `qubes.Gpg` connection now triggers a `zenity` prompt), and then write a signing or decryption `command_hdr` + payload into the parked connection. Observe that the parked connection returns a valid signature/decryption with exit status 0, zero `zenity` prompt, and zero `notify-send` invocation at execution time.

- **Duplicate check**:
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`QSB-071`, `QSB-084`, `QSB-124`, `ADV:07`, `ADV:88`, `qubes-issues#11398`, `qubes-app-linux-split-gpg#125`). None cover parked `qubes.Gpg` connections bypassing `QUBES_GPG_AUTOACCEPT` and notification timing. **New**.

- **Other tree (`r43`) check**:
  - `/srv/lanes/qubeswave/trees/r43/` does not include `qubes-app-linux-split-gpg` (confirmed by directory listing and `r43-delta.tsv`), so `r43` comparison is not present in the local mirror.

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-app-linux-split-gpg/qubes.Gpg.service:<script-main>` and `qubesidx.py query --tree r44 "zenity question confirmation autoaccept timestamp stat mtime timeout"`:
    - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.request_timer` (lines 615-641, called from `command_PKDECRYPT:953` and `command_PKSIGN:989`): **not vulnerable** to parked-connection bypass because `split-gpg2` checks `request_timer()` and fires `notify-send` at the moment each `PKSIGN`/`PKDECRYPT` command is executed, not once at connection open, and passes `--timeout 30` to `zenity`.
    - `qubes-core-agent-linux/qubes-rpc/qubes.SelectFile` and `qubes.SelectDirectory`: interactive one-shot file pickers with no auto-accept timer (not applicable).
    - `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:confirm_rpc`: dom0 policy prompt runs per RPC invocation with no auto-accept timer (not applicable).

- **Confidence**: `high` — every step from `qubes.Gpg.service:29-40` through `src/gpg-server.c:39`, `src/multiplex.c:91`, and `libqrexec/process_io.c:301` was verified directly in source; zero timeouts or post-header authorization checks exist anywhere in the call chain.

---

## LEAD Q44-G-0164-02 | qubes-app-linux-split-gpg/qubes.Gpg.service:32 | Off-by-one `-lt` timestamp check and non-monotonic wall clock bypass `QUBES_GPG_AUTOACCEPT=0`

- **Trust boundary & call chain**:
  - Boundary: `guest (frontend AppVM) -> VaultVM`.
  - Call chain: Frontend AppVM invokes `qrexec-client-vm <vault> qubes.Gpg` -> VaultVM `qrexec-agent` -> `qubes-rpc-multiplexer` -> `/etc/qubes-rpc/qubes.Gpg` (`qubes-app-linux-split-gpg/qubes.Gpg.service:20-38`).

- **Attacker control, vulnerable code, and failure mode**:
  - The compromised frontend AppVM controls the timing and burst rate of `qubes.Gpg` RPC calls immediately following any user-approved GPG operation.
  - Vulnerable code (`qubes-app-linux-split-gpg/qubes.Gpg.service:20-38`):
    ```sh
    if [ -z "$QUBES_GPG_AUTOACCEPT" ]; then
        QUBES_GPG_AUTOACCEPT=300
    fi
    ...
    stat_file="/var/run/qubes-gpg-split/stat.$QREXEC_REMOTE_DOMAIN"
    stat_time=$(stat -c %Y "$stat_file" 2>/dev/null || echo 0)
    now=$(date +%s)
    if [ $(($stat_time + $QUBES_GPG_AUTOACCEPT)) -lt "$now" ]; then
        echo "$USER" | /etc/qubes-rpc/qubes.WaitForSession >/dev/null 2>/dev/null
        msg_text="Do you allow VM '$QREXEC_REMOTE_DOMAIN' to access your GPG keys"
        msg_text="$msg_text\n(now and for the following $(unit $days)$(unit $hours)$(unit $minutes)$(unit $seconds))?"
        zenity --question --no-wrap --text "$msg_text" 2>/dev/null </dev/null >/dev/null || exit 1
        touch "$stat_file"
    fi
    ```
  - Two flaws in line 32 defeat per-request prompting and time-bounding:
    1. **Same-second bypass when `QUBES_GPG_AUTOACCEPT=0`**: Line 20 leaves `QUBES_GPG_AUTOACCEPT=0` intact (the documented env variable in `/etc/profile.d/qubes-gpg.sh:16` for configuring remember-duration in seconds). After Request 1 is approved at wall-clock second `T`, line 37 runs `touch "$stat_file"`, setting mtime to integer second `T`. Any subsequent `qubes.Gpg` requests arriving in the remainder of second `T` (up to ~999 ms) compute `stat_time=T`, `now=T`, and `[ $((T + 0)) -lt "$T" ]`, which evaluates to **false** and skips `zenity` completely (verified with `/bin/sh`). Combined with `LEAD Q44-G-0164-01`, a single approval under `QUBES_GPG_AUTOACCEPT=0` allows the frontend to immediately execute unprompted operations and open parked connections for indefinite later use.
    2. **Backward wall-clock step extension (any `QUBES_GPG_AUTOACCEPT`)**: Line 32 compares `stat -c %Y` against non-monotonic wall clock `date +%s` without checking `stat_time <= now`. If the VaultVM clock steps backward (e.g., via `qvm-sync-clock` / `qubes.SetDateTime` or Whonix `sdwdate`), `stat_time + QUBES_GPG_AUTOACCEPT < now` stays false for the entire duration of the backward shift, suppressing prompts even with `QUBES_GPG_AUTOACCEPT=0` or extending the 300-second window.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Classic Split GPG configured with `qubes.Gpg` allowed from frontend to VaultVM.
  - For the same-second bypass: VaultVM configured with `QUBES_GPG_AUTOACCEPT=0` (opt-in hardening configuration; default is `300`).
  - For the backward clock step: VaultVM clock stepped backward after a prior approval (also affects default `QUBES_GPG_AUTOACCEPT=300`).
  - Unverified assumption: whether a frontend can reliably detect approval completion of Request 1 and land Request 2 within the same wall-clock second over qrexec in a live VM (typical qrexec RTT is a few milliseconds, so on average ~500 ms remain in second `T`).

- **Decisive verification observation**:
  - With `QUBES_GPG_AUTOACCEPT=0` set in VaultVM, trigger Request 1 (`qubes.Gpg`), approve the single `zenity` prompt, and immediately upon receiving the first byte/completion from Request 1 (within the same wall-clock second) send Request 2 (`--sign` or `--list-keys`). Observe that Request 2 completes without invoking `zenity` (`stat -c %Y "$stat_file"` equals `date +%s`). Separately, set `stat_file` mtime 60 seconds ahead of `date +%s` (simulating a backward clock step) and observe that `qubes.Gpg` skips `zenity` even with `QUBES_GPG_AUTOACCEPT=0`.

- **Duplicate check**:
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `AUTOACCEPT`, `stat.`, `qubes.Gpg.service`, and `zenity`. No prior report or advisory found. **New**.

- **Other tree (`r43`) check**:
  - `/srv/lanes/qubeswave/trees/r43/` does not include `qubes-app-linux-split-gpg`.

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-app-linux-split-gpg/qubes.Gpg.service:<script-main>` and `qubesidx.py query --tree r44 "zenity question confirmation autoaccept timestamp stat mtime timeout"`:
    - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.request_timer` (lines 615-630): **not vulnerable** to the `delay=0` same-second bypass because it uses strict `>` (`if mtime + delay > now`) with float `time.time()`/`st_mtime` and uses `None` (`autoaccept = no`) to unconditionally prompt. However, `splitgpg2` **shares the secondary backward-clock-step variant** because `mtime + delay > now` at line 625 also compares `st_mtime` against non-monotonic `time.time()` without verifying `mtime <= now`.

- **Confidence**: `high` — the `-lt` off-by-one and missing `stat_time <= now` check are directly visible at `qubes.Gpg.service:30-32` and mechanically confirmed in `/bin/sh`.

---

## LEAD Q44-G-0164-03 | qubes-app-linux-split-gpg/qubes.GpgImportKey.service:2 | Unhardened `gpg2 --no-tty --import` allows VaultVM `pinentry` UI spoofing, silent secret-key injection, and misses `gpg-server.c` hardening flags

- **Trust boundary & call chain**:
  - Boundary: `guest (frontend AppVM) -> VaultVM`.
  - Call chain: Frontend AppVM invokes `qubes-gpg-import-key` / `qubes-gpg-client-wrapper --import` / raw `qrexec-client-vm <vault> qubes.GpgImportKey` -> dom0 qrexec policy (`ask` prompt approved by user, or `allow`) -> VaultVM `qrexec-agent` -> `qubes-rpc-multiplexer` -> `/etc/qubes-rpc/qubes.GpgImportKey` (`qubes-app-linux-split-gpg/qubes.GpgImportKey.service:2`) -> `/usr/bin/gpg2 --no-tty --import` reading attacker-controlled stdin.

- **Attacker control, vulnerable code, and failure mode**:
  - Once the user approves a single `qubes.GpgImportKey` prompt in dom0 (for example, to import a colleague's public key from an untrusted mail or browser qube), the compromised frontend controls the entire OpenPGP byte stream fed to stdin of `gpg2` in VaultVM.
  - Vulnerable code (`qubes-app-linux-split-gpg/qubes.GpgImportKey.service:1-2`):
    ```sh
    #!/bin/sh
    /usr/bin/gpg2 --no-tty --import
    ```
  - Compare with sibling VaultVM handler `qubes-app-linux-split-gpg/src/gpg-server.c:71-81`, which explicitly adds `--no-tty`, `--disable-dirmngr`, `--photo-viewer=/bin/true`, `--batch`, and `--exit-on-status-write-error` (hardened in QSB-084 / 2.0.63). `qubes.GpgImportKey.service:2` passes only `--no-tty --import`, causing three defects on untrusted OpenPGP input:
    1. **Interactive VaultVM `pinentry` UI spoofing (missing `--batch` / `--pinentry-mode=cancel`)**: `--no-tty` only suppresses `/dev/tty` prompts from `gpg2` itself; `--pinentry-mode` defaults to `ask` (`man gpg`). If the frontend includes a passphrase-protected OpenPGP secret key packet (RFC 4880 tag 5) with a crafted User ID string, `gpg2 --no-tty --import` delegates unwrapping to `gpg-agent`, which displays a VaultVM-bordered GUI `pinentry` dialog containing the attacker-controlled User ID text. (Note: unlike QSB-124 in `split-gpg2`, `gpg2 --import` does not return the entered passphrase directly to the client, though stderr reports success/failure back to the client.)
    2. **Silent secret-key injection into VaultVM's private keyring**: `gpg2 --import` unconditionally imports unprotected OpenPGP secret keys into `~/.gnupg/private-keys-v1.d/` alongside any legitimate public key in the same stream. Other honest qubes sharing VaultVM then see the attacker's key via `qubes-gpg-client-wrapper -K --with-colons` (Thunderbird/Evolution secret-key discovery) and can be confused into selecting an attacker-known key when no matching legitimate key is present.
    3. **Missing `--photo-viewer=/bin/true` and `--disable-dirmngr` (plus `--import-options` flood hardening)**: Under non-default VaultVM `~/.gnupg/gpg.conf` enabling `import-options import-show` with `show-photos`, an untrusted Photo ID packet triggers `xloadimage`/`display`/`xdg-open` inside VaultVM; missing `--disable-dirmngr` permits `dirmngr` startup; missing `--import-options self-sigs-only` / `import-clean` permits merging third-party signature floods onto existing keyring entries (up to GnuPG's 5 MiB keyblock cap).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Classic Split GPG configured with a `qubes.GpgImportKey` policy rule (opt-in on Qubes OS 4.3/4.4 since `qubes.GpgImportKey.policy` is not packaged by default) and the user approves one `qubes.GpgImportKey` request from the compromised frontend (or policy is `allow`, as in `ADV:88`).
  - Photo-viewer execution additionally requires non-default `import-show` + `show-photos` in VaultVM's `gpg.conf`.
  - Unverified assumption: verify on target Fedora/Debian GnuPG 2.4 in a graphical VaultVM session that `gpg2 --no-tty --import` launches GUI `pinentry` on a passphrase-protected secret key and that adding `--batch --pinentry-mode=cancel` suppresses it cleanly while keeping normal public-key import working.

- **Decisive verification observation**:
  - Pipe a passphrase-protected secret key with a recognizable User ID into `/usr/bin/gpg2 --no-tty --import` inside a VaultVM with a running graphical session / `gpg-agent` and observe a VaultVM-bordered `pinentry` dialog displaying the attacker-chosen User ID (whereas adding `--batch --pinentry-mode=cancel` rejects it without popping up `pinentry`). Separately, pipe an unprotected secret key alongside a public key into `qubes.GpgImportKey` and observe that `gpg2 --list-secret-keys` in VaultVM now contains the attacker's secret key.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - `ADV:88-LOW-OPTIN-qubes-ansible-collections-split-gpg-import-without-prompt` covers an external Ansible playbook writing `allow` instead of `ask` for `qubes.GpgImportKey` (policy misconfiguration), not the missing `--batch`/`--disable-dirmngr`/`--photo-viewer` flags or secret-key/pinentry behavior inside `qubes.GpgImportKey.service`.
  - `QSB-084` added `--batch`, `--disable-dirmngr`, and `--photo-viewer=/bin/true` to `src/gpg-server.c` (2.0.63) but missed `qubes.GpgImportKey.service`. **New** (incomplete QSB-084 sibling hardening).

- **Other tree (`r43`) check**:
  - `/srv/lanes/qubeswave/trees/r43/` does not include `qubes-app-linux-split-gpg`.

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-app-linux-split-gpg/qubes.GpgImportKey.service:<script-main>` and `qubesidx.py query --tree r44 "gpg2 import no-tty batch photo-viewer dirmngr keyring"`:
    - `qubes-app-linux-split-gpg/src/gpg-server.c:main` (lines 71-81): already hardened with `--no-tty`, `--disable-dirmngr`, `--photo-viewer=/bin/true`, `--batch`, `--exit-on-status-write-error`.
    - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.setup_subkey_keyring` (lines 332-333): already passes `--no-armor --batch --with-colons --no-tty --disable-dirmngr` (and operates only on trusted local VaultVM keyring).
    - `qubes-app-linux-split-gpg2/qubes.Gpg2.service`: does not invoke `gpg2 --import` on client stdin (not affected).

- **Confidence**: `medium` — missing hardening flags relative to `src/gpg-server.c:72-78` and GnuPG's default `--pinentry-mode=ask` + secret-key import behavior are verified from source and `man gpg`, while GUI `pinentry` triggering on a live VaultVM session remains to be confirmed dynamically and exploitation requires an approved `qubes.GpgImportKey` invocation.
