# Chunk Q44-G-0148 Whole-Chunk Bug-Class Sweep Checklist

Chunk: `Q44-G-0148` (`r44`, class `G`, 664 lines, 22 functions across 5 files in `qubes-core-agent-linux/package-managers/`)

Files covered:
1. `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py` (1-344)
2. `qubes-core-agent-linux/package-managers/dnf-qubes-hooks.py` (1-103)
3. `qubes-core-agent-linux/package-managers/qubes-download-dom0-updates-finish.sh` (1-27)
4. `qubes-core-agent-linux/package-managers/qubes-download-dom0-updates-init.sh` (1-38)
5. `qubes-core-agent-linux/package-managers/qubes-download-dom0-updates.sh` (1-152)

## (a) C memory & integer safety
- **Checked:** All 5 files in this chunk are Python (`.py`) and Bash (`.sh`); there is no C/C++ source code in `Q44-G-0148`.
- **Checked integer/type conversions in Python:** `dnf-plugin-downloadurl.py:228,255` (`int(pkg.epoch)` on hawkey package objects), `dnf-qubes-hooks.py:75,99` (`str(len(updates))` integer passed to `qubes.NotifyUpdates`).
- **Findings:** None (no C memory/integer defects).

## (b) Shared memory & double-fetch
- **Checked:** No vchan rings, Xen grant pages, X11 SHM, QubesDB reads, or XenStore keys are accessed directly in these 5 files.
- **Checked local filesystem TOCTOU:**
  - `dnf-plugin-downloadurl.py:188-190`: `os.path.exists(dst) and os.path.samefile(src, dst)` before `shutil.copy(src, self.base.conf.destdir)` only executes when `--url` is omitted (never reached via `qvm-template-repo-query` which always passes `--url`, and runs only locally inside the UpdateVM).
  - `qubes-download-dom0-updates-init.sh:14-36`: checks `-e`/`-nt` and `! -L` on `/var/lib/qubes/dom0-updates/usr/lib/sysimage/rpm` before `rm -rf`/`cp -r`/`rpm --rebuilddb`. All scripts run inside the UpdateVM as default user (`user`, group `qubes`) under `fakeroot` (not as root across a privilege boundary), and `/var/lib/qubes/dom0-updates` is `0775 root:qubes` (intra-VM).
  - `qubes-download-dom0-updates-finish.sh:14-20`: links `.rpm` files from `var/cache` into `packages/` and invokes `qfile-agent` to `dom0` `qubes.ReceiveUpdates`. Dom0 treats the entire UpdateVM as untrusted and validates every received file name in `qfile-unpacker` (`qubes_pure_validate_file_name_v2`) and every RPM signature against the enabled repo keyring in `qubes-receive-updates`.
- **Findings:** None crossing a Qubes trust boundary.

## (c) Path, filename & filesystem safety
- **Checked:**
  - `dnf-plugin-downloadurl.py:148`: `os.path.join(mirror, pkg.location.lstrip('/'))` strips leading `/` from `pkg.location` so `os.path.join` cannot discard `mirror` via an absolute path, **but** does not strip or reject newlines (`\n`/`\r`) or validate URL schemes (see (d) and (e) below and `LEAD Q44-G-0148-01`).
  - `dnf-plugin-downloadurl.py:186-191`: `os.path.basename(src)` restricts `dst` to `self.base.conf.destdir` in `_do_downloads` (local manual CLI path only).
  - `dnf-plugin-downloadurl.py:318-322`: `_get_query` calls `self.base.add_remote_rpms([pkg_spec])` when `pkg_spec` has an `http`/`https`/`ftp`/`file` scheme or ends with `.rpm` and is an existing local file; in Qubes OS `qvm-template-repo-query` receives `SPEC` only from trusted `dom0` (`qvm-template`, which restricts template names to `[A-Za-z0-9._+][A-Za-z0-9._+-]*` or admin CLI input) and default qrexec policy denies peer qubes access to `qubes.TemplateDownload`.
  - `qubes-download-dom0-updates-init.sh:10,16,20,30-36`: `DOM0_UPDATES_DIR` is hardcoded (`/var/lib/qubes/dom0-updates`), `DOM0_DBPATH` is hardcoded (`/var/lib/rpm` or `/usr/lib/sysimage/rpm`), and `DBPATH` comes from local `rpm --eval '%{_dbpath}'`. All `rm` calls use `--`. Runs as unprivileged user in UpdateVM.
  - `qubes-download-dom0-updates-finish.sh:14-20`: `find "$DOM0_UPDATES_DIR/var/cache" -name '*.rpm' -print0 | xargs -0 -r ln -f -t "$DOM0_UPDATES_DIR/packages/"` handles spaces and special characters safely via NUL delimiters; every path printed by `find` starts with `/var/lib/qubes/dom0-updates/...` (never `-`). `ln -f` overwrites same-basename collisions in `packages/`, which has no security impact because dom0 cryptographically verifies all RPMs in `qubes-receive-updates`.
  - `qubes-download-dom0-updates.sh:104-105`: `rm -f "$DOM0_UPDATES_DIR"/packages/*` and `rm -rf "$DOM0_UPDATES_DIR"/var/cache/*` operate on constant prefix paths inside the UpdateVM.
- **Findings:** No path traversal across a trust boundary; newline/scheme injection in `dnf-plugin-downloadurl.py:144-148` tracked under (d)/(e).

## (d) Protocol framing & escaping
- **Checked:**
  - `dnf-plugin-downloadurl.py:140-153` (`DownloadCommand.run`): Prints one URL per line to stdout (`print(os.path.join(mirror, pkg.location.lstrip('/')))` at line 148, and fallback `print(url)` at line 153). Caller `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:107-115` splits stdout strictly on newlines (`readarray -t urls <<<"$urls"`) and passes each line to `curl --fail --silent --continue-at "$downloaded" -L "$url" -o -`.
    - **Defect (`LEAD Q44-G-0148-01`):** `DownloadCommand.run` performs **no newline/control-character check** and **no default URL scheme allow-list** on `mirror` (from `pkg.repo._repo.getMirrors()`) or `pkg.location` (from repository `primary.xml` `<location href="..."/>`). If either contains a newline (`\n`, legal in XML attributes as `&#10;`), line 148 emits extra attacker-controlled lines that start at column 0—injecting arbitrary schemes (`file:///...`, `gopher://127.0.0.1:...`, `http://127.0.0.1:...`) or curl CLI options (`-K...`, `--config=...`) directly into `curl` in the UpdateVM (including `sys-whonix` and Debian 12/13 UpdateVMs, which use DNF4). Furthermore, when `--urlprotocols` IS supplied, line 146 (`urllib.parse.urlparse(mirror)[0]`) raises `NameError: name 'urllib' is not defined` because `urllib.parse` is never imported in `dnf-plugin-downloadurl.py`.
  - `dnf-qubes-hooks.py:70-76,94-100`: Sends `str(len(updates))` (strictly ASCII digits) to dom0 `qubes.NotifyUpdates`, where `qubes/api/misc.py:141-144` enforces `untrusted_update_count.isdigit()`.
  - `qubes-download-dom0-updates.sh:113-122`: Prints `$UPDATES_FULL` from `dnf check-update` back to `dom0` stdout; `qubes-dom0-update` invokes `qvm-run` with terminal escape filtering enabled (verified in `tracker/docs/audits/exp-u62-2026-12-15.md`).
- **Findings:** 1 lead (`LEAD Q44-G-0148-01` at `dnf-plugin-downloadurl.py:140-148`).

## (e) Command & option injection (Shell/C/Python)
- **Checked:**
  - `dnf-plugin-downloadurl.py:140-148` + `qvm-template-repo-query:107-115`: Newline injection in `pkg.location` or a crafted `mirror` entry starting with `-` propagates into `curl ... -L "$url" -o -` without `--` option terminator (`LEAD Q44-G-0148-01`). Tested with curl 8.5.0: a single option argument such as `-K<path>` (`--config`) is parsed as a curl option and executes config directives.
  - `dnf-qubes-hooks.py:48,70-76,94-103`: All `subprocess.call([...])` calls use explicit argv lists without `shell=True`; arguments are hardcoded strings or `str(len(updates))`. Note `systemctl` at line 48 relies on `PATH` (same intra-VM root context as `dnf` itself).
  - `qubes-download-dom0-updates-finish.sh:14-20`: `cmd="/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent"` is intentionally word-split on `$cmd` (hardcoded constant string), and `"$DOM0_UPDATES_DIR"/packages/*.rpm` expands after word-splitting with absolute prefix `/var/lib/qubes/dom0-updates/packages/`, so filenames with spaces or leading dashes cannot split or be parsed as options by `qfile-agent` (`qfile-agent.c:83-94`).
  - `qubes-download-dom0-updates-init.sh:10,36`: `$DOM0_UPDATES_DIR` is unquoted on lines 10 and 36 (`mkdir -p $DOM0_UPDATES_DIR/etc`, `rpm --root=$DOM0_UPDATES_DIR --rebuilddb`), but `DOM0_UPDATES_DIR` is a hardcoded constant path without whitespace or metacharacters.
  - `qubes-download-dom0-updates.sh:34-65,79-81,103,113,133,139,149`: Array expansions `"${OPTS[@]}"`, `"${PKGLIST[@]}"`, `"${UPDATE_ARGUMENTS[@]}"`, `"${UPDATE_COMMAND[@]}"` are properly quoted. On line 113 `$UPDATE_CMD $UPDATE_ACTION` is unquoted (and line 51 accepts arbitrary `--action=*`), which would allow word-splitting if `--action=...` came from an untrusted caller; however `qubes-download-dom0-updates.sh` is invoked by trusted `dom0` (`qubes-dom0-update`) inside the untrusted UpdateVM (no privilege boundary from attacker to UpdateVM). Note also `shellcheck -a -S info` returned 0 warnings across all three `.sh` scripts.
- **Findings:** `LEAD Q44-G-0148-01` (`dnf-plugin-downloadurl.py:140-148` feeding `qvm-template-repo-query:107-115`).

## (f) Policy, authorization & state machine
- **Checked:**
  - `qubes-core-admin/qubes-rpc-policy/90-default.policy`:
    - `qubes.NotifyUpdates * @anyvm dom0 allow`: called by `dnf-qubes-hooks.py:73,97`. Dom0 handler `qubes/api/misc.py:132-176` enforces `isdigit()` and restricts non-updateable AppVMs to only hinting `updates-available=True` when the template is stopped and volumes are not outdated. Note `dnf-qubes-hooks.py` does not check `/run/qubes/persistent-full` before calling `qubes.NotifyUpdates` (unlike `upgrades-status-notify:9`), which is benign because `qubes/api/misc.py` enforces updateable vs template policy in dom0.
    - `qubes.TemplateSearch` / `qubes.TemplateDownload`: not allowed for peer VMs in `90-default.policy` (invoked only by `dom0` via `qvm-template`).
    - `qubes.ReceiveUpdates`: invoked from UpdateVM by `qubes-download-dom0-updates-finish.sh:18`; dom0 (`qubes-receive-updates`) verifies enabled-repo GPG signatures and holds an exclusive lock (fixed in `qubes-core-admin-linux#254`).
    - `qubes.PostInstall`: invoked locally by `dnf-qubes-hooks.py:103`; runs `/etc/qubes/post-install.d/*.sh` inside the same VM and submits feature/appmenu requests to dom0, which dom0 validates.
  - `dnf-plugin-downloadurl.py:124-132`: dead nested function `schemes_filter` (unreachable).
- **Findings:** None beyond `LEAD Q44-G-0148-01`.

## (g) Network & firewall
- **Checked:** No `nftables`/`iptables`/routing/interface rules exist in this chunk.
- **Checked network trust boundaries:**
  - `dnf-plugin-downloadurl.py:140-153` processes network-fetched repository metadata (`metalink`, `mirrorlist`, `primary.xml`) inside the UpdateVM (`sys-firewall`, `sys-whonix`, or Debian UpdateVM) and feeds URLs to `curl` in `qvm-template-repo-query:114`. When a compromised upstream NetVM (`sys-net`) or malicious repository/mirror controls HTTP/mirrorlist/repodata responses, unvalidated schemes (`file://`, `gopher://`, `http://127.0.0.1:...`) and newline-injected lines reach `curl` inside the UpdateVM (where `sys-whonix` and `sys-firewall` expose loopback services such as `127.0.0.1:8082` tinyproxy and `127.0.0.1:9050` Tor SOCKS proxy). Covered in `LEAD Q44-G-0148-01`.
  - `qubes-download-dom0-updates.sh` runs `dnf`/`yum` inside the UpdateVM; any malicious network/mirror traffic stays inside the untrusted UpdateVM and downloaded RPMs are verified by `rpmkeys` in dom0 before installation.
- **Findings:** Covered by `LEAD Q44-G-0148-01`.

## (h) Error paths & resource exhaustion
- **Checked:**
  - `dnf-plugin-downloadurl.py:146`: Unhandled `NameError: name 'urllib' is not defined` if `--urlprotocols` is passed alongside `--url --all-mirrors` (functional/hardening bug reinforcing `LEAD Q44-G-0148-01`).
  - `qubes-download-dom0-updates-init.sh:1-38`: Missing `set -e` combined with trailing `exit 0` at line 38 masks failures from `cp -r` (line 32) or `rpm --root=$DOM0_UPDATES_DIR --rebuilddb` (line 36), defeating the `$RETCODE` failure check in `qubes-download-dom0-updates.sh:96-100`. Non-security reliability bug (intra-UpdateVM, no trust-boundary bypass; dom0 still verifies all packages).
  - `qubes-download-dom0-updates-finish.sh:12-23`: Uses `set -e`, captures `qrexec_exit_code`, and exits non-zero on `qfile-agent`/`qubes.ReceiveUpdates` failure.
  - `qubes-download-dom0-updates.sh:113-118`: Checks `$check_update_retcode -eq 1` explicitly (`100` means updates available); wait—if `$UPDATE_CMD check-update` fails with an exit code other than `1` or `100` (e.g. `127`, `137`, `200` on dnf5), lines 115-128 fall through into `else` and report `"No new updates available"` with exit `0`! Non-security functional/reliability bug (in UpdateVM; dom0 `qubes-dom0-update --check-only` would falsely see no updates if dnf crashes with exit code != 1 and != 100, whereas a compromised UpdateVM could already lie about check-only updates).
  - `dnf-qubes-hooks.py:60-103`: Ignores `subprocess.call` exit codes (acceptable for best-effort notification hooks; cannot wedge dom0).
- **Findings:** No cross-boundary resource exhaustion; two minor intra-UpdateVM error-handling reliability defects noted (`qubes-download-dom0-updates-init.sh:36-38` and `qubes-download-dom0-updates.sh:114-128`), plus `NameError` in `dnf-plugin-downloadurl.py:146`.

## (i) Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - Checked all QSBs and advisories touching `qubes-core-agent-linux`, `qubes-dom0-update`, `qubes.ReceiveUpdates`, `qubes.NotifyUpdates`, `qvm-template`, and `qvm-template-repo-query`.
  - Related prior items (distinct from this chunk's code):
    - `QubesOS/qubes-core-admin-linux#254` (merged): dom0 `qubes-receive-updates` enabled-repo keyring verification and exclusive lock.
    - `QubesOS/qubes-core-admin-client#546` (merged) and `ADV:25-LOW` (`H08-01`): dom0 `qvm-template` disabled-repo GPG key trust and non-regular archive members.
    - `tracker/audit/phase1/core-agent.md` F10 (`patches/qubes-core-agent-linux.patch` commits 07-08): `qvm-template-repo-query` wrapper key path confinement and DNF5 `urls=( $(shuf ...) )` glob expansion.
    - `tracker/docs/audits/exp-u62-2026-12-15.md`: confirmed `qvm-run` escape filtering blocks non-printable bytes from UpdateVM to dom0 updater.
  - **Not previously reported:** No entry in `history.tsv`, `ALL-LEADS.tsv`, or `ref/tracker/` reports the missing `urllib.parse` import (`NameError`), dead `schemes_filter`, or unvalidated mirror/newline/scheme output in `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:140-148`.
- **Findings:** `LEAD Q44-G-0148-01` is new (no duplicate in `history.tsv` or `ref/tracker/`).
