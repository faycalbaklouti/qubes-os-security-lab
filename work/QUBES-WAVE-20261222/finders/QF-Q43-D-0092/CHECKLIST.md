# Bug-Class Checklist — Chunk `Q43-D-0092`

Target file: `r43/qubes-core-agent-linux/package-managers/qubes-download-dom0-updates.sh` (lines 1–211, function `<script-main>` lines 3–211).
Comparison file: `r44/qubes-core-agent-linux/package-managers/qubes-download-dom0-updates.sh` (lines 1–152), plus split helpers `qubes-download-dom0-updates-init.sh` (1–38) and `qubes-download-dom0-updates-finish.sh` (1–27).

Static checks run:
- `bash -n qubes-download-dom0-updates.sh`: exit 0.
- `shellcheck qubes-download-dom0-updates.sh`: exit 0 (0 warnings).

---

## (a) C memory & integer safety
- **Checked:** Not directly applicable to this bash script (0 C lines in chunk). Checked downstream C binaries invoked by this script on line 202–204:
  - `qubes-core-qrexec/agent/qrexec-client-vm.c:161,255,328-330`: uses `getopt_long(..., "+tTa:p:s:h", ...)` (stops option parsing at `dom0`) and invokes `/usr/lib/qubes/qfile-agent` directly via `execv`.
  - `qubes-core-agent-linux/qubes-rpc/qfile-agent.c:89-125`: parses `--ignore-symlinks` / `--` and iterates `argv[i]` via `dirname`/`basename`/`do_fs_walk`.
- **Result:** Clean.

## (b) Shared memory & double-fetch
- **Checked:** Whole script (`qubes-download-dom0-updates.sh:1-211`). No vchan/Xen grant rings, X11 SHM, or QubesDB/XenStore TOCTOU reads.
- **Result:** Clean.

## (c) Path, filename & filesystem safety
- **Checked:**
  - `qubes-download-dom0-updates.sh:3`: `DOM0_UPDATES_DIR=/var/lib/qubes/dom0-updates` (hardcoded constant). Directory is created with mode `0775` and `chown -R "$user:qubes"` by `qubes-dom0-update` (and packaged `0775 root:qubes` in `rpm_spec/core-agent.spec.in:1121` and `dpkg-statoverride` in `debian/qubes-core-agent.postinst:187-188`). Script itself runs as the UpdateVM's default non-root user (`$user`), so local filesystem tampering under `/var/lib/qubes/dom0-updates` is strictly intra-VM (same trust domain).
  - `qubes-download-dom0-updates.sh:97,101-123`: rpmdb migration (`rm -f --`, `rm -rf --`, `cp -r`, `rpm --root=$DOM0_UPDATES_DIR --rebuilddb`). `DOM0_DBPATH` is hardcoded (`/var/lib/rpm` or `/usr/lib/sysimage/rpm`, with `! [ -L "$DOM0_UPDATES_DIR/usr/lib/sysimage/rpm" ]` check at line 112); `DBPATH` comes from local `rpm --eval '%{_dbpath}'` (`rpm` is a required package dependency in `debian/control:144` and RPM templates). Non-security robustness note: if `rpm` were absent and `DBPATH` expanded to empty string, line 118 would run `rm -rf -- "$DOM0_UPDATES_DIR"`; not reachable under Qubes packaging and no untrusted input controls `DBPATH`.
  - `qubes-download-dom0-updates.sh:128-129`: `rm -f "$DOM0_UPDATES_DIR"/packages/*` and `rm -rf "$DOM0_UPDATES_DIR"/var/cache/*`. Expanded paths always begin with `/var/lib/qubes/dom0-updates/`, never `-`.
  - `qubes-download-dom0-updates.sh:174-175`: `find "$DOM0_UPDATES_DIR/var/cache" -name '*.rpm' -print0 2>/dev/null | xargs -0 -r ln -f -t "$DOM0_UPDATES_DIR/packages/"`. NUL-delimited; paths always begin with `/var/lib/qubes/dom0-updates/var/cache/`; handles arbitrary spaces/newlines/metacharacters in RPM filenames safely. (`find` lacks `-type f`, so a directory matching `*.rpm` would fail `ln -f` and abort under `set -e`, which is benign.)
  - `qubes-download-dom0-updates.sh:177,204`: `"$DOM0_UPDATES_DIR"/packages/*.rpm` expands to absolute paths starting with `/var/lib/qubes/dom0-updates/packages/`. Passed to `qfile-agent`, which transmits only basenames; dom0's `qubes-receive-updates` enforces `qfile-dom0-unpacker --only-regular-files` and `package_regex` (`^[a-zA-Z0-9._+-]+\.rpm$`).
- **Result:** Clean (no cross-boundary security issue).

## (d) Protocol framing & escaping
- **Checked:**
  - `qubes-download-dom0-updates.sh:135,143-144`: `UPDATES_FULL=$($UPDATE_CMD ...)` and `echo "$UPDATES_FULL"` (double-quoted). When invoked by `qubes-dom0-update`, stdout/stderr pass through `qvm-run --quiet --filter-escape-chars --nogui --pass-io`, stripping terminal control/escape sequences before dom0 terminal display.
  - `qubes-download-dom0-updates.sh:149`: `zenity --info --text="No new updates available"` uses a constant string (and `qubes-dom0-update` always passes `--nogui`, setting `GUI=0`).
  - `qubes-download-dom0-updates.sh:188`: `echo "$output" | grep -Pq "$SIGNATURE_REGEX"` is unreachable dead code because line 21 hardcodes `SIGNATURE_REGEX=""`.
  - `qubes-download-dom0-updates.sh:206`: `echo "'$cmd $DOM0_UPDATES_DIR/packages/*.rpm' failed with exit code ${qrexec_exit_code}!" >&2` does not expand remote filenames.
- **Result:** Clean.

## (e) Command & option injection (Shell/C/Python)
- **Checked:**
  - `qubes-download-dom0-updates.sh:35-68`: CLI option parsing loop. All CLI arguments originate from higher-trust `dom0` (`/usr/bin/qubes-dom0-update` via `qvm-run`, single-quoted per element). Options and package names are accumulated into bash arrays (`OPTS`, `PKGLIST`) and expanded with proper quoting (`"${OPTS[@]}"`, `"${PKGLIST[@]}"`, `"${UPDATE_COMMAND[@]}"`, `"${UPDATE_ARGUMENTS[@]}"`, `"${CLEAN_OPTS[@]}"`).
    - Non-security CLI edge cases noted: `while [ -n "$1" ]` (line 35) stops parsing on an empty argument `""`; `--` is not treated as end-of-options (lines 56–59); `$UPDATE_ACTION` on line 135 is unquoted (`# shellcheck disable=SC2086`), reachable only from dom0 CLI args (`--check-only` followed by `--action=...`).
  - `qubes-download-dom0-updates.sh:127,135`: `$UPDATE_CMD` is strictly set to one of the constants `dnf5`, `dnf`, or `yum` (lines 76, 78, 88).
  - `qubes-download-dom0-updates.sh:174-175,177,202-204`: Downloaded `.rpm` filenames from remote repositories cannot cause option injection (`-`-prefixed arg) because every expanded path begins with `/var/lib/qubes/dom0-updates/...`, and cannot cause word splitting or shell execution because `find -print0 | xargs -0` and bash pathname expansion are used without `eval` or unquoted variable expansion. `$cmd` on line 204 is a hardcoded constant string with no wildcards or attacker data.
  - `qubes-download-dom0-updates.sh:80-81`: `--noplugins` is passed to `dnf`/`dnf5` so UpdateVM plugins do not run during dom0 updates.
  - Environment variables: only `LC_ALL=C` is exported (line 33); `SIGNATURE_REGEX=""` is explicitly reset on line 21; no `QREXEC_*` env vars are read (script is not a qrexec RPC handler).
- **Result:** Clean (no untrusted command/option injection).

## (f) Policy, authorization & state machine
- **Checked:**
  - Caller reachability: `rg` across `r43` and `r44` confirms no `qubes-rpc` handler or qrexec policy exposes `/usr/lib/qubes/qubes-download-dom0-updates.sh` to untrusted qubes. Only dom0's `qubes-dom0-update` invokes it inside the configured `updatevm`.
  - `UpdateVM -> dom0` trust boundary: This script executes inside the untrusted UpdateVM. Dom0 never relies on this script for signature checking (`SIGNATURE_REGEX=""` dead code at lines 21 and 178–200; removed in `r44`) or protected-package enforcement (`--setopt=protected_packages=` at line 18). Dom0's `qubes-receive-updates` enforces caller identity (`source == updatevm`), regular-file unpacking, filename regex, `rpmcanon`, and `rpmkeys -K` independently.
  - `qubes-download-dom0-updates.sh:162`: `--downloadonly` heuristic (`"$UPDATE_CMD" "$UPDATE_ACTION" "${OPTS[@]}" --help 2>/dev/null | grep -q downloadonly && UPDATE_COMMAND+=(--downloadonly)`).
    - **Non-security functional bug observed (r43 line 162, also r44 line 139):** Under `dnf5` (Fedora 41 `dnf5-<redacted-ip>` and Fedora 44 `dnf5-<redacted-ip>`, confirmed in tracker `updatevm-equivalence.log`), `dnf5 swap --help` does not match `downloadonly`, so `qubes-dom0-update --switch-audio-server-to=pulseaudio` (which calls `--action=swap pipewire pulseaudio`) runs `fakeroot dnf5 swap` **without** `--downloadonly`. Not a cross-boundary security vulnerability: only dom0 root invokes `--action=swap`, `dnf5` still enforces `gpgcheck=1` against dom0's trusted GPG keys, and non-root `fakeroot` cannot `chroot()` into `--installroot /var/lib/qubes/dom0-updates` (`EPERM`, plus no `/bin/sh` exists in `--installroot`).
  - `qubes-download-dom0-updates.sh:125-130,174-208`: **Non-security functional/state note:** When invoked without `--clean`, previously downloaded `.rpm` files remain in `$DOM0_UPDATES_DIR/packages/` and `var/cache/` and are re-sent to dom0 on subsequent runs (even for remote-only actions like `--action=search` or after changing `--enablerepo`). No cross-boundary security impact because UpdateVM is already untrusted by dom0 and dom0 validates all received RPMs (and rejects unexpected transfers on `main` via `keyring.asc`).
- **Result:** Clean for security; two non-security functional bugs noted above.

## (g) Network & firewall
- **Checked:** `qubes-download-dom0-updates.sh` contains no firewall, routing, nftables, iptables, or proxy configuration rules. Network access is solely outbound `dnf`/`dnf5`/`yum` repository downloads using dom0's copied `/etc/yum.repos.d/*.repo` (`gpgcheck=1`, HTTPS metalinks / Qubes `repo_gpgcheck=1`).
- **Result:** Clean.

## (h) Error paths & resource exhaustion
- **Checked:**
  - `qubes-download-dom0-updates.sh:133-153`: **Non-security error-handling bug observed (r43 lines 137–152, also r44 lines 113–129):** In `--check-only` mode, only exit code `1` triggers `exit 1` and `100` triggers `exit 100`; any other non-zero exit code from `$UPDATE_CMD` (e.g. `2`, `127`, `137`, `139`, `200`) falls into the `else` branch, printing `"No new updates available"` and exiting `0`. Not a security boundary violation: network errors in `dnf`/`dnf5` return exit `1`, and a compromised UpdateVM or upstream NetVM/MITM can already suppress update checks by design (and `qubes-dom0-updates.cron` does not clear `updates-available` on exit `0`).
  - `qubes-download-dom0-updates.sh:123`: `rpm --root=$DOM0_UPDATES_DIR --rebuilddb` runs before `set -e` (line 170), so an rpmdb rebuild error is ignored until `dnf` runs.
  - `qubes-download-dom0-updates.sh:174-175`: Pipeline runs without `set -o pipefail`, so `find` errors are masked (benign; `ls packages/*.rpm` checks for any linked RPMs on line 177).
  - Resource exhaustion: `qfile-dom0-unpacker` in dom0 enforces unpacked size/file limits independently of what UpdateVM sends.
- **Result:** Clean for security; error-handling bug noted above.

## (i) Historical QSB & duplicate check
- **Checked:**
  - Searched `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`.
  - Relevant prior items:
    - `QubesOS/qubes-core-admin-linux#254` (`history.tsv:544`, merged on `main`, `EXP-U1-01`): dom0 `qubes-receive-updates` accepted RPMs signed by any key in dom0's rpmdb (dom0-side fix via `qubes-export-repo-keys` + `keyring.asc` + `flock`).
    - `ADV:12-LOW-backup-restore-gpt-and-salt-update-error-handling` (`history.tsv:154`): error-handling issues in Salt/backup/tar2qfile/qvm-template (none in `qubes-download-dom0-updates.sh`).
    - `EXP-U72` / `EXP-U72-ver` and `ENTRY-UPDATES-20261217` (in `/srv/lanes/qubeswave/ref/tracker/work/`): previously reviewed the UpdateVM scripts (`qubes-download-dom0-updates*.sh`) for the `UpdateVM -> dom0` boundary and confirmed clean. Our independent audit additionally checked the `sys-net/mirror -> UpdateVM` boundary and line-by-line shell safety across all 211 lines of `r43`.
  - Delta between `r43` and `r44`: `r44` splits lines 97–123 into `qubes-download-dom0-updates-init.sh`, splits lines 174–211 into `qubes-download-dom0-updates-finish.sh`, deletes the dead `SIGNATURE_REGEX=""` / `rpmkeys` block (lines 20–21, 178–200), and adds `--color=never` detection for `dnf`/`dnf5`. Neither tree introduces a cross-boundary security vulnerability in this script.
- **Result:** Clean, no unfixed QSB regressions or missed sibling variants found.
