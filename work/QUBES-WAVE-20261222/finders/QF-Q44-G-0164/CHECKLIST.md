# Chunk Q44-G-0164 Bug-Class Audit Checklist

Chunk scope (`r44`, class `G`, 416 lines, 7 functions):
- `qubes-app-linux-split-gpg/gpg-client-wrapper:1-342` (`<script-main>`, `set_output`, `check_charset`)
- `qubes-app-linux-split-gpg/gpg-import-key:1-32` (`<script-main>`)
- `qubes-app-linux-split-gpg/qubes.Gpg.service:1-40` (`unit`, `<script-main>`)
- `qubes-app-linux-split-gpg/qubes.GpgImportKey.service:1-2` (`<script-main>`)

## a. C memory & integer safety
- Checked all 4 files: all are POSIX `sh` or `bash` scripts; there is no C code, pointer arithmetic, buffer allocation, or manual memory management in this chunk.
- Checked shell arithmetic expressions:
  - `qubes.Gpg.service:24-27,32`: POSIX `$(( ... ))` arithmetic on VaultVM-local `$QUBES_GPG_AUTOACCEPT` (default `300`) and 1-second integer epoch values from `stat -c %Y` / `date +%s`. **Finding (`LEAD Q44-G-0164-02`)**: line 32 uses `-lt` (`[ $(($stat_time + $QUBES_GPG_AUTOACCEPT)) -lt "$now" ]`) with 1-second granularity, causing an off-by-one bypass when `QUBES_GPG_AUTOACCEPT=0` (same-second requests satisfy `stat_time + 0 == now`, skipping `zenity`).
  - `gpg-client-wrapper:12,26,27,225,279,287,291,294,297,320,336`: `(( ... ))` operates only on script-controlled integers (`output`, `eoo`, `special_filenames`, `$#`, `${#BASH_REMATCH[...]}`). No attacker-controlled arithmetic evaluation.

## b. Shared memory & double-fetch
- Checked all 4 files: no vchan/Xen grant rings, X11 SHM, QubesDB, or XenStore reads.
- Checked filesystem/clock TOCTOU on `qubes.Gpg.service:29-40`:
  - **Finding (`LEAD Q44-G-0164-01`)**: `qubes.Gpg.service:30-37` validates `stat_file` mtime once at RPC setup, emits `notify-send --expire-time=1000` at line 39, and spawns `gpg-server` at line 40. `src/gpg-server.c:39` (`read(0, &untrusted_hdr, sizeof(untrusted_hdr))`) and `src/multiplex.c:91` (`process_in`) block indefinitely with no timeout (`libqrexec/process_io.c:301` also has no idle disconnect) and no re-check of `stat_file`. A client can open parked connections during one approval window and execute private-key operations hours later with no prompt and no notification.
  - **Finding (`LEAD Q44-G-0164-02`)**: `qubes.Gpg.service:30-32` compares `stat -c %Y` against non-monotonic wall clock `date +%s` without checking `stat_time <= now`; a backward VaultVM clock step leaves `stat_time + QUBES_GPG_AUTOACCEPT >= now` true until wall time catches up.
  - Non-security concurrency race at `qubes.Gpg.service:30-37`: no lock around check + `zenity` + `touch`, so simultaneous first requests pop up multiple prompts; fails closed if user declines.

## c. Path, filename & filesystem safety
- `qubes.Gpg.service:29,30,37`: `stat_file="/var/run/qubes-gpg-split/stat.$QREXEC_REMOTE_DOMAIN"` inside `/run/qubes-gpg-split` (`0775 root:qubes` per `qubes-gpg-split.tmpfiles:1`). `QREXEC_REMOTE_DOMAIN` is set by dom0/qrexec from validated Qubes VM names (`qubes-core-admin/qubes/vm/__init__.py:50-97`: `^[a-zA-Z][a-zA-Z0-9_.-]{0,30}$`, no `/`, no leading `.`/`-`). Path traversal is prevented by VM name validation.
- `gpg-client-wrapper:320-321`: after `--` (`eoo=1`), when `--enable-special-filenames` was passed, `if ((special_filenames)) && [[ "$1" = "-&"* ]]; then options+=("/proc/self/fd/${1#-&}"); fi` does not validate that `${1#-&}` is digits-only (`^[0-9]+$`). A relative path containing `../` (e.g., `-&../../../etc/passwd`) would traverse out of `/proc/self/fd/`. Noted as an intra-VM hardening defect only (no cross-qube `qubes-rpc/*` caller invokes `gpg-client-wrapper`, and single filenames on POSIX cannot contain `/`).
- `gpg-client-wrapper:187,198,337`: `--log-file` (`exec {fd_for_logfile}>...`) truncates the target file immediately during argument parsing (even if a later `--help`/`--no-default-keyring` sets `localgpg=1`); `--output` (`exec > "$target"`) opens `"$target"` quoted. Both run inside the frontend AppVM on caller-supplied paths.

## d. Protocol framing & escaping
- `qubes.Gpg.service:34-36,39`: `$QREXEC_REMOTE_DOMAIN` is interpolated into `zenity --question --no-wrap --text "$msg_text"` (without `--no-markup`) and `notify-send "Keyring access from domain: $QREXEC_REMOTE_DOMAIN"`. Safe under Qubes VM name validation (`^[a-zA-Z][a-zA-Z0-9_.-]{0,30}$` excludes `<`, `>`, `&`, quotes, whitespace, and leading `-`), though adding `--no-markup` and `--` before text would improve defense-in-depth.
- `gpg-client-wrapper:21,61,77,94,107,113,145,159,193,211,240,301`: all `printf` format strings are single-quoted literals; line 21 uses `%q` (minor bug: prints to stdout instead of stderr).
- `qubes.GpgImportKey.service:2`: feeds untrusted OpenPGP packet stream on stdin to `/usr/bin/gpg2 --no-tty --import` without `--batch`, allowing an attacker-controlled User ID inside an encrypted secret key packet to be rendered inside a VaultVM-bordered GUI `pinentry` dialog (`LEAD Q44-G-0164-03`).

## e. Command & option injection (Shell/C/Python)
- `qubes.GpgImportKey.service:2`: executes `/usr/bin/gpg2 --no-tty --import` with fixed arguments (ignores `$@` / `QREXEC_SERVICE_ARGUMENT`), but omits `--batch`, `--disable-dirmngr`, and `--photo-viewer=/bin/true` that `src/gpg-server.c:72-78` enforces (`LEAD Q44-G-0164-03`).
- `qubes.Gpg.service:33`: `echo "$USER" | /etc/qubes-rpc/qubes.WaitForSession >/dev/null 2>/dev/null` inherits `QREXEC_SERVICE_ARGUMENT`. If a frontend invokes `qubes.Gpg+<arg>` under a wildcard policy (`qubes.Gpg * ...`), `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession:31-35` sees a non-empty argument, prints `"No argument is allowed"` (discarded), and exits 0 without waiting for the session. Fails closed at line 36 (`zenity ... || exit 1`), so this is a minor functional/self-DoS bug, not a bypass.
- `qubes.Gpg.service:40`: properly quotes `"$QREXEC_REMOTE_DOMAIN"` when invoking `gpg-server`; `gpg-server` never shells out.
- `gpg-client-wrapper:244-277`: `--default-key` (`src/gpg-common.h:236`) and `--export-options` (`src/gpg-common.h:257`) both take a mandatory argument in `qubes-gpg-client` and GnuPG, but are absent from the `shift 2` list in `gpg-client-wrapper`. An argument passed after either option is parsed as a top-level wrapper option (e.g., `--log-file=...`, `--output=...`, `--import`, `--no-default-keyring`). Also `--command-fd` is duplicated at line 248 (dead code; already stripped at line 91). Noted as an intra-VM parser bug (not cross-boundary: compromised frontend bypasses wrapper directly, and `--default-key`/`--export-options` values are normally local/hardcoded).
- `gpg-client-wrapper:44-48`: `--import` executes `shift; exec qubes-gpg-import-key "$@"` without stripping trailing options (contradicting line 45 comment) and before sourcing `/etc/profile.d/qubes-gpg.sh` (line 334). Trailing flags reach `/bin/cat` in `gpg-import-key:29` (functional/output-corruption bug only; GNU `cat` has no code-exec or file-write options).
- `gpg-client-wrapper:286-308`: short option regexes `^-[bacdekKnqst]*[NrRu]$` and `^(-[bacdekKnqst]*)o(.*)$` accurately match `gpg_short_options` (`+bacdekKnN:o:qr:R:stu:`) and do not misparse attached `-r`/`-R`/`-N`/`-u` arguments containing `o`.
- `gpg-import-key:29,31`: `$QUBES_GPG_DOMAIN` is unquoted (word splitting/globbing/option injection into `qrexec-client-vm` if local frontend env is malformed), and line 29 passes `"$@"` to `/bin/cat` without `--` (filename starting with `-` parsed as a `cat` flag). Line 31 single-quotes `'cat /proc/self/fd/$SAVED_FD_0'`, and `qrexec-client-vm.c:316` unconditionally sets `SAVED_FD_0` to an integer fd via `putenv`. Both quoting issues are intra-VM only.

## f. Policy, authorization & state machine
- **Finding (`LEAD Q44-G-0164-01`)**: `qubes.Gpg.service:29-40` binds user authorization and desktop notification to RPC connection open rather than command receipt / key operation, enabling pre-authorized parked `gpg-server` sessions to bypass the 5-minute `QUBES_GPG_AUTOACCEPT` window and notification timing indefinitely.
- **Finding (`LEAD Q44-G-0164-02`)**: `qubes.Gpg.service:30-37` breaks `QUBES_GPG_AUTOACCEPT=0` (same-second `-lt` off-by-one) and trusts wall-clock `date +%s` against future mtimes. Also note `qubes.Gpg.service:36` omits `--timeout` on `zenity` (unlike `split-gpg2`'s `--timeout 30`), allowing an unattended prompt to remain open indefinitely.
- **Finding (`LEAD Q44-G-0164-03`)**: `qubes.GpgImportKey.service:2` accepts untrusted OpenPGP streams without `--batch`, `--disable-dirmngr`, `--photo-viewer=/bin/true`, or secret-key filtering, allowing VaultVM-bordered `pinentry` UI spoofing and silent secret-key injection into VaultVM on any approved import.
- `gpg-client-wrapper:275`: still forwards `--trusted-key`; the actual cross-boundary VaultVM trust-poisoning flaw lives in backend `src/gpg-common.h:209` (already tracked as `QubesOS/qubes-issues#11398` / PR `#125`).

## g. Network & firewall
- Not applicable: none of the 4 files configure or touch networking, routing, DNS, sockets, or firewall rules (`qubes.Gpg` and `qubes.GpgImportKey` communicate solely over qrexec vchan). Note that `qubes.GpgImportKey.service:2` omits `--disable-dirmngr` (VaultVM is normally networkless, though `gpg-server.c:74` still disables `dirmngr` explicitly).

## h. Error paths & resource exhaustion
- `qubes.Gpg.service:36`: `zenity ... || exit 1` fails closed on user cancel, signal, or X11 failure. Failure of `touch "$stat_file"` at line 37 leaves `stat_time` old/0 (fail-closed on next request).
- `qubes.Gpg.service:33-40`: no lock or concurrency throttle; under `allow` policy, a compromised frontend can spawn concurrent `qubes.Gpg` calls up to `qrexec-agent`'s `MAX_FDS` limit, spawning matching `/bin/sh` + `zenity` (when expired) or `/bin/sh` + `gpg-server` (when approved; line 40 also omits `exec`, retaining a parent `/bin/sh` per live connection).
- `qubes.GpgImportKey.service:2`: no stdin size cap or `--import-options self-sigs-only` / `import-clean`, so an approved import can flood VaultVM's keyring (`pubring.kbx`) with bulk keys or third-party signatures (per-keyblock capped at 5 MiB by modern GnuPG).
- `gpg-client-wrapper:164,177,187,198`: `exec {fd}>...` allocates FDs within the frontend wrapper before `exec qubes-gpg-client`; all error paths exit 1 cleanly.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/qsb-{071,084,124}-*.txt`, and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-037` (2018): speculative execution (unrelated).
  - `QSB-071` (2021): backend option-definition mismatches in `src/gpg-common.h`/`src/gpg-common.c`. Client-side `gpg-client-wrapper:244-277` has a minor sibling omission (`--default-key`, `--export-options`), which does not bypass backend filtering.
  - `QSB-084` (2022): `--command-fd` and repeated `--*-fd` bugs in `src/gpg-common.c`/`src/gpg-server.c`. Its remediation added `--batch`, `--disable-dirmngr`, and `--photo-viewer=/bin/true` to `src/gpg-server.c:72-78`, but did **not** apply those flags to `qubes.GpgImportKey.service:2` (`LEAD Q44-G-0164-03` — incomplete sibling hardening).
  - `QSB-124` (2026): split-gpg2 Assuan line-length overflow causing VaultVM `pinentry` spoofing and passphrase exfiltration (different repo `qubes-app-linux-split-gpg2`).
  - `ADV:07-LOW-split-gpg-vault-crash-and-trust-poisoning` / `QubesOS/qubes-issues#11398` / `QubesOS/qubes-app-linux-split-gpg#125`: `--trusted-key` in `src/gpg-common.h:209` (client wrapper line 275 also forwards it, but client wrapper is untrusted).
  - `ADV:88-LOW-OPTIN-qubes-ansible-collections-split-gpg-import-without-prompt`: `qubesos.setup` Ansible playbook writing `allow` for `qubes.GpgImportKey` (external repo policy misconfiguration; distinct from `LEAD Q44-G-0164-03`).
  - None of `LEAD Q44-G-0164-01`, `LEAD Q44-G-0164-02`, or `LEAD Q44-G-0164-03` appears in `history.tsv` or `ref/tracker/` (all three are new).
