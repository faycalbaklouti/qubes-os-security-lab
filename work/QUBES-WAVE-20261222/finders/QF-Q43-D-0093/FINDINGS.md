# Security Findings: Chunk Q43-D-0093

## LEAD Q43-D-0093-01 | qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:95 | Option injection into `shuf -e` and unquoted expansion of untrusted mirror URLs allows arbitrary file write in UpdateVM

- **Trust boundary & call chain:**
  `untrusted repo metalink/mirrorlist/metadata or compromised upstream NetVM (sys-net, on HTTP/non-TLS repos) -> UpdateVM (sys-firewall by default, or sys-whonix)`
  1. `dom0` `qvm-template` (`qubesadmin/tools/qvm_template.py:728`) invokes `qubes.TemplateDownload` in UpdateVM.
  2. `qubes-core-agent-linux/qubes-rpc/qubes.TemplateDownload:3` runs `exec /usr/lib/qubes/qvm-template-repo-query download`.
  3. `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:91-95` fetches mirror URLs via `dnf5 download --url --allmirrors` (default on Fedora 41+ UpdateVMs), splits on `' '`, and passes the resulting array directly to `shuf -e` inside an unquoted command substitution.

- **Attacker control, vulnerable code, and failure mode:**
  In Qubes OS, `dom0` verifies template RPM signatures via `rpmcanon`, while the UpdateVM (`sys-firewall`, which enforces firewall rules for all AppVMs) fetches untrusted network repository metadata and mirror lists. Even with `repo_gpgcheck=1`, the metalink XML (`repomd.xml.metalink`) itself is not GPG-signed (only `repomd.xml` has a signature), and third-party/community or HTTP/`.onion` mirrorlists/repodata are attacker-controlled by a compromised upstream `sys-net`, rogue mirrorlist server, or malicious template repository.

  Vulnerable code (`qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:91-95`):
  ```bash
    if $DNF5 && $DNF download --help | grep -q allmirrors; then
        # The smartest case. DNF5 on Fedora 41 with --allmirrors patch
        space_separated_urls="$($DNF download "${OPTS[@]}" --url --allmirrors "$SPEC")"
        readarray -d ' ' -t urls <<<"$space_separated_urls"
        urls=( $(shuf -e "${urls[@]}") )
  ```

  Three bugs compound here:
  1. `readarray -d ' ' -t urls` splits `space_separated_urls` on every space (`0x20`). Any mirror URL or package `<location href>` containing spaces produces extra standalone elements in `${urls[@]}` (while preserving tabs `0x09` within a single element).
  2. `shuf -e "${urls[@]}"` omits the `--` end-of-options marker. Any element starting with `-` (for example `-o/home/user/.bashrc`, `--output=/home/user/.profile`, or `--random-source=/path`) is parsed by GNU `shuf` as a command-line option. With `-o/home/user/.bashrc` (or `--output=...`), `shuf` overwrites an arbitrary user-writable file in the UpdateVM (`sys-firewall` / `sys-whonix`) with the remaining attacker-controlled array elements (using tab separators inside an element to emit valid shell commands on their own lines). Because `sys-firewall` ships passwordless root by default, code execution as `user` escalates directly to root in the firewall ProxyVM.
  3. The command substitution `$(shuf -e "${urls[@]}")` is unquoted without `set -f`, causing Bash word splitting and pathname/glob expansion (`*`, `?`, `[...]`) over untrusted mirror URLs.

- **Preconditions & unverified assumptions:**
  - Preconditions: User runs `qvm-template download/install` with a Fedora 41+ UpdateVM running `dnf5` with `--allmirrors`, and an attacker controls either the metalink/mirrorlist response (e.g., compromised mirrorlist server, malicious third-party/community repo, or compromised `sys-net` MITMing a non-TLS repo/mirrorlist) or unsigned `primary.xml` `<location href>` (`repo_gpgcheck=0`).
  - Unverified assumption: Exact whitespace and leading-`-` sanitization performed by Fedora 41/42 `librepo` / `libdnf5` when parsing `<url>` in metalink XML, plain-text `mirrorlist=` files, and `<location href>` in `primary.xml` before printing `dnf5 download --url --allmirrors` needs verification against the shipped `dnf5` binary in a live Qubes 4.3 Fedora UpdateVM.

- **Decisive verification observation:**
  Feed a `dnf5` repository (metalink, mirrorlist, or unsigned `primary.xml`) whose emitted URL list contains a space-separated `-o/tmp/shuf-proof` (or leading `-o/tmp/shuf-proof`) token into `qvm-template-repo-query download` under an unprivileged `user` account; observe `/tmp/shuf-proof` created/overwritten with shuffled URL tokens before `shuf -e --` + `mapfile` fix, and rejected/untouched after the fix.

- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - `ref/tracker/patches/qubes-core-agent-linux.patch` (Patch 08/13, unmerged upstream) wrapped line 95 in `set -f` / `set +f` to block glob expansion only, and **missed** both the missing `--` option injection into `shuf -e` and the unquoted word splitting.
  - Not reported in any QSB or upstream issue/PR in `history.tsv`. **New** (option injection into `shuf -e` and word splitting); globbing aspect previously patched in tracker only (not upstream).

- **Other tree (`r44`) status:**
  **Present (identical vulnerable code)** in `/srv/lanes/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:91-95`.

- **Cross-repo variant check:**
  - `qubesidx.py similar -k 10 r43:qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:<script-main>`: top non-self hits checked were `qubes-core-agent-linux/package-managers/qubes-download-dom0-updates.sh` (does not use `shuf` or `curl`; delegates downloads directly to `dnf`), `qubes-core-agent-linux/qubes-rpc/qvm-open-in-vm` (clean, uses `--`), `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy` (clean).
  - `qubesidx.py query --tree r43 -k 10 'shuf curl download url mirrorlist allmirrors option injection proto'`: top hits were `qvm-template-repo-query`, `qubes-download-dom0-updates.sh`, `qubes.Filecopy`, `qvm-open-in-vm`.
  - Direct `rg '\bshuf\b'` across all of `r43` and `r44`: only other caller is `qubes-core-admin/qubes-rpc/qubes.GetRandomizedTime:27,30,36` (uses fixed `-i0-1 -n1`, `-i0-180 -n1`, `-i0-999999999 -n1` with no untrusted args; clean).

- **Confidence:**
  `medium` — The missing `--` option injection into `shuf -e` and unquoted command substitution are unambiguous code defects in both `r43` and `r44`, and arbitrary file overwrite via `-o<path>` in GNU `shuf` is deterministic once a `-o...` token reaches `${urls[@]}`; confidence is `medium` rather than `high` pending verification of whether Fedora 41/42 `librepo`/`libdnf5` strips or rejects spaces/leading-`-` in metalink `<url>` and `primary.xml` `href` values on default HTTPS metalink repos.

---

## LEAD Q43-D-0093-02 | qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:115 | Unconstrained `curl -L "$url"` without `--` or `--proto`/`--proto-redir` permits scheme/option injection and localhost SSRF in UpdateVM

- **Trust boundary & call chain:**
  `any third-party Qubes template mirror (or compromised upstream NetVM sys-net MITMing an HTTP mirror, or malicious metalink/mirrorlist/repo) -> UpdateVM (sys-firewall / sys-whonix)`
  1. `dom0` `qvm-template` (`qubesadmin/tools/qvm_template.py:728`) invokes `qubes.TemplateDownload` in UpdateVM (`sys-firewall` or `sys-whonix`).
  2. `qubes-core-agent-linux/qubes-rpc/qubes.TemplateDownload:3` runs `exec /usr/lib/qubes/qvm-template-repo-query download`.
  3. `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:93,99,107` collects mirror URLs from `dnf5 download --url [--allmirrors]` or `dnf downloadurl --url --all-mirrors` (which omits `--urlprotocols`, causing `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:141-148` to emit mirrors of any scheme).
  4. `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:112-118` invokes `curl -L "$url"` without `--`, `--proto`, or `--proto-redir`.

- **Attacker control, vulnerable code, and failure mode:**
  Vulnerable code (`qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:106-118`):
  ```bash
        OPTS+=("--setopt=pluginpath=/usr/lib/qubes/dnf-plugins")
        urls="$($DNF downloadurl "${OPTS[@]}" --url --all-mirrors "$SPEC" | shuf)"
        readarray -t urls <<<"$urls"
    fi
    downloaded=0
    status_file="$repodir/download-status.tmp"
    for url in "${urls[@]}"; do
        while true; do
            # pipe data through dd to count bytes for resuming purpose
            if curl --fail --silent --continue-at "$downloaded" -L "$url" -o - |\
                    dd bs=1M 2>"$status_file"; then
                exit 0
            fi
  ```

  Three security gaps occur on this path:
  1. **Unrestricted HTTP redirect SSRF (`curl -L` without `--proto-redir`):** Any single third-party mirror in the official Qubes metalink (or a compromised `sys-net` MITMing any HTTP mirror) can answer `curl -L` with `HTTP/1.1 302 Found` pointing to loopback services inside the UpdateVM (`http://127.0.0.1:8082/...` `tinyproxy` updates-proxy in `sys-firewall`/`sys-whonix`, Tor/Whonix loopback ports in `sys-whonix`, or any other allowed redirect scheme such as `ftp://`).
  2. **Unrestricted initial URL scheme (`curl` without `--proto =http,https` and `dnf downloadurl` without `--urlprotocols`):** In `dnf-plugin-downloadurl.py:141-148`, omitting `--urlprotocols` leaves `schemas` empty so `getMirrors()` emits any scheme (`file:///...`, `gopher://...`, `dict://...`, `tftp://...`). Passing `file:///path` to `curl "$url"` reads arbitrary local files in the UpdateVM and streams them to stdout; passing `gopher://127.0.0.1:...` or `dict://127.0.0.1:...` interacts directly with raw TCP loopback services inside `sys-firewall` or `sys-whonix`.
  3. **Missing `--` option terminator before `"$url"` (and before `"$SPEC"` on lines 79, 81, 93, 99, 107):** If an untrusted mirrorlist/URL element starts with `-`, `curl` parses it as a flag (e.g., `-K`/`--config`, `--trace=/path`, `--stderr=/path`) rather than a URL. Similarly, lines 79/81/93/99/107 pass `"$SPEC"` without `--`, bypassing the lines 11-18 DNF option allowlist, and lines 39-43 write `###!Q!BEGIN-QUBES-WRAPPER!Q!###` key files to `filename="${line:1}"` without verifying containment inside `$repodir/keys/` (affecting UpdateVM if a non-dom0 management qube is granted `qubes.TemplateSearch`/`qubes.TemplateDownload`).

- **Preconditions & unverified assumptions:**
  - For HTTP 302 redirect SSRF to `http://127.0.0.1:...`: default Qubes OS 4.3 installation when the user runs `qvm-template install/download`, and `shuf` selects an attacker-controlled or MITM'd mirror.
  - For initial `file://`/`gopher://` or leading-`-` option injection: attacker controls the metalink/mirrorlist/repo metadata (or `sys-net` MITMs an HTTP repo).
  - Unverified assumptions: (a) exact compile-time default `CURLOPT_REDIR_PROTOCOLS_STR` (whether `gopher`/`dict` redirects are disabled in Fedora 41/42 and Debian 12/13 `curl`), and (b) exact impact of loopback requests against `127.0.0.1:8082` (`tinyproxy`) or `sys-whonix` loopback listeners when responses go to `rpmcanon` in dom0 rather than back to the mirror (blind SSRF).

- **Decisive verification observation:**
  Have a test HTTP mirror return `302 Found` with `Location: http://127.0.0.1:<port>/ssrf` (and test a `file:///etc/hosts` or `-`-prefixed URL in the URL list) to `qvm-template-repo-query download`; observe `curl` issuing the loopback connection / local file read / option parsing before adding `--proto =http,https --proto-redir =http,https --` and `--urlprotocols http --urlprotocols https`, and rejecting non-HTTP(S) schemes and leading `-` after the fix.

- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - **New** for `curl` missing `--`, `--proto`, `--proto-redir` (line 115), `dnf downloadurl` missing `--urlprotocols` (line 107), and missing `--` before `"$SPEC"`.
  - The related stdin wrapper key path traversal at lines 39-43 was previously fixed in `ref/tracker/patches/qubes-core-agent-linux.patch` (Patch 07/13, unmerged in both `r43` and `r44`).

- **Other tree (`r44`) status:**
  **Present (identical vulnerable code)** in `/srv/lanes/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:39-43,79,81,93,99,107,115` and `r44/qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:141-148`.

- **Cross-repo variant check:**
  - `qubesidx.py similar -k 10 r43:qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:<script-main>` and `qubesidx.py query --tree r43 -k 10 'shuf curl download url mirrorlist allmirrors option injection proto'`: checked `qubes-core-agent-linux/package-managers/qubes-download-dom0-updates.sh` (uses `dnf` directly, no `curl`).
  - Direct `rg '\bcurl\b'` across `qubes-core-agent-linux` (`r43` and `r44`): only other `curl` calls are hardcoded Codecov URLs in CI script `ci/codecov-wrapper:7-9` (not built/shipped).

- **Confidence:**
  `medium` — Unrestricted `curl -L` redirect to loopback (`http://127.0.0.1:...`) from any third-party mirror and omission of `--`/`--proto`/`--proto-redir`/`--urlprotocols` are certain from source review; overall security severity is moderated because SSRF responses stream to `rpmcanon` in dom0 (blind SSRF to the mirror) and non-HTTP initial schemes require metalink/mirrorlist control.

---

## LEAD Q43-D-0093-03 | qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:206 | Single-call `MS_BIND` ignores `MS_NODEV|MS_NOEXEC|MS_NOSUID`, `chroot(".")` runs underneath the bind mount, and `r43` lacks mount-concurrency/`MS_PRIVATE` guards

- **Trust boundary & call chain:**
  `compromised peer qube -> target AppVM/VaultVM`
  1. Compromised peer qube invokes `qubes.Filecopy` (or `qubes.Filecopy+allow-all-names`), allowed under `qubes-core-admin/qubes-rpc-policy/90-default.policy:31` (`qubes.Filecopy * @anyvm @anyvm ask`) upon user confirmation or custom `allow` policy.
  2. `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:11` runs `exec /usr/lib/qubes/qfile-unpacker $arg` (installed setuid-root `4755 root:root` per `qubes-core-agent-linux/qubes-rpc/Makefile:67` and `rpm_spec/core-agent.spec.in:1018`).
  3. `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:185-238` sets up `~/QubesIncoming/<remote_domain>`, calls `chdir(incoming_dir)` (line 203), bind-mounts `.` onto `.` (line 206), forks a child that calls `chroot(".")` (line 225) and `do_unpack_ext(flags)` (line 232), and later calls `umount2(".", MNT_DETACH)` (line 237).

- **Attacker control, vulnerable code, and failure mode:**
  Vulnerable code (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:203-238`):
  ```c
    if (chdir(incoming_dir))
        gui_fatal("Error chdir to %s", incoming_dir);

    if (mount(".", ".", NULL, MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL) < 0)
        gui_fatal("Failed to mount a directory %s", incoming_dir);

    /* parse the input in unprivileged child process, parent will hold root
     * access to unmount incoming dir */
    switch (pid=fork()) {
        case -1:
            gui_fatal("Failed to create new process");
        case 0:
            ...
            if (chroot("."))
                gui_fatal("Error chroot to %s", incoming_dir);
            if (setuid(uid) < 0) {
                /* no kdialog inside chroot */
                perror("setuid");
                exit(1);
            }
            return do_unpack_ext(flags);
    }
    if (waitpid(pid, &ret, 0) < 0) {
        gui_fatal("Failed to wait for child process");
    }
    if (umount2(".", MNT_DETACH) < 0)
        gui_fatal("Cannot umount incoming directory");
  ```

  Three distinct defects exist in this sequence:
  1. **Silent loss of `MS_NODEV | MS_NOEXEC | MS_NOSUID` (line 206):** On Linux, `mount(2)` with `MS_BIND` ignores `MS_NODEV`, `MS_NOEXEC`, and `MS_NOSUID`; applying mount flags to a bind mount requires a second `mount(..., MS_BIND | MS_REMOUNT | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL)` syscall. The intended mount-hardening flags are silently dropped on every `qubes.Filecopy` call.
  2. **`chroot(".")` runs underneath the bind mount (lines 203, 206, 225):** `chdir(incoming_dir)` executes before `mount(".", ".", MS_BIND, ...)`. Because `mount()` mounts the new vfsmount on top of the current working directory without moving the process's `pwd` into the new mount, the child's `chroot(".")` locks its root to the underlying mount underneath the bind mount rather than the bind mount itself.
  3. **Missing concurrency locking, error-path cleanup, and `MS_PRIVATE` propagation guard in `r43` (lines 206, 212-213, 237):** Unlike `r44` (which added `flock` + `is_mounted`), `r43` unconditionally stacks `mount(".", ".", MS_BIND)` and calls `umount2(".", MNT_DETACH)` without serialization or `MS_PRIVATE`. Under systemd's default `MS_SHARED` mount propagation on `/rw` and `/home` in Qubes AppVMs, overlapping `qubes.Filecopy` transfers from the same peer qube (e.g., an attacker stalling an open transfer while subsequent transfers run under an `allow` policy or repeated user approvals) multiply self-bind mounts exponentially (`O(2^N)` mounts for `N` overlapping transfers, exhausting Linux's `fs.mount-max` limit of 100,000 and DoSing mount operations in the target VM). Additionally, `fork()` failure (lines 212-213) or parent termination before line 237 leaks the bind mount permanently.
  *(Intra-VM setuid note: `r43` also omits `QREXEC_REMOTE_DOMAIN` validation, `O_NOFOLLOW`, and `st_uid == uid` checks, which affects hardened VMs without passwordless root; outside default Qubes threat model.)*

- **Preconditions & unverified assumptions:**
  - `MS_BIND` ignoring `MS_NODEV|MS_NOEXEC|MS_NOSUID` and `chroot(".")` running underneath the bind mount occur unconditionally on every `qubes.Filecopy` call in default Qubes OS 4.3.
  - Exponential mount multiplication in `r43` requires overlapping `qubes.Filecopy` transfers from the same peer qube (e.g., automated `allow` policy or attacker holding an approved transfer open while additional transfers occur) AND `MS_SHARED` propagation on `/home` / `/rw` (standard under systemd; exact mount propagation flags on Qubes 4.3 AppVM `/home` should be verified via `findmnt -o TARGET,PROPAGATION /home`).

- **Decisive verification observation:**
  1. While a `qubes.Filecopy` transfer is paused in `do_unpack_ext()`, inspect `/proc/self/mountinfo` in the target VM: verify the bind mount on `~/QubesIncoming/<peer>` lacks `noexec,nosuid,nodev` (until a second `MS_BIND | MS_REMOUNT` call is added) and verify `/proc/<child_pid>/root` has the underlying `/home` mount ID rather than the bind mount's ID.
  2. Start `N` overlapping `qubes.Filecopy` transfers from the same peer on an `MS_SHARED` `/home` in `r43` and count `/proc/self/mountinfo` entries for `~/QubesIncoming/<peer>`: observe exponential (`O(2^N)`) mount growth before fixing with `MS_PRIVATE` + concurrency locking, vs bounded single mount after fixing.

- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-014` (2015) originally introduced the bind mount.
  - `ADV:41` (`S6-01`, `ref/tracker/patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-agent-linux-{main,r43}.patch`) and upstream `QubesOS/qubes-issues#8633` covered the intra-VM setuid hardening and (on `main`) `chroot(".")` running underneath the bind mount and cross-device unmount protection.
  - **New / still unfixed even in `S6-01` and `r44`:** (a) single-call `MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID` silently dropping those three flags (both `S6-01` patches and `r44` keep the single `mount()` call without `MS_REMOUNT`), and (b) `r43`'s lack of concurrency locking and `MS_PRIVATE` propagation protection against exponential mount multiplication on overlapping transfers.

- **Other tree (`r44`) status:**
  - **Still present in `r44`:** single-call `MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID` without `MS_REMOUNT` (`r44/qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:247,271`), `chdir()` before `mount()` causing `chroot(".")` to run underneath the bind mount (`r44:229,298`), and missing `MS_PRIVATE`.
  - **Partially addressed in `r44`:** `r44` added `flock` + `is_mounted` (`STATX_MNT_ID`) serialization to avoid stacking duplicate bind mounts across concurrent transfers (though introducing the `S6-01` cross-device unmount and leaked `incoming_dir_parent_fd` regressions noted in `ADV:41`).

- **Cross-repo variant check:**
  - `qubesidx.py similar -k 10 r43:qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:main`: checked `qubes-linux-utils/qrexec-lib/unpack.c` (`do_unpack_ext`, `process_one_file_reg`, `process_one_file_dir` — uses `openat`+`O_NOFOLLOW`; `process_one_file_dir` `path_dup` leak already in `ADV:50`), `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy` (clean).
  - `qubesidx.py query --tree r43 -k 10 'MS_BIND mount chroot umount2 bind mount MS_NODEV MS_NOEXEC MS_NOSUID'`: checked `qubes-core-agent-linux/vm-systemd/bind-dirs.sh` and `mount-dirs.sh` (boot-time root scripts mounting local `/rw/bind-dirs`, not peer-triggered).
  - Direct `rg 'MS_BIND'` across all of `r43` and `r44`: `qfile-unpacker.c` is the sole C caller of `MS_BIND` in both trees.

- **Confidence:**
  `high` — Linux `mount(2)` ignoring `MS_NODEV|MS_NOEXEC|MS_NOSUID` during `MS_BIND`, `chdir` preceding `mount` leaving `chroot(".")` underneath the bind mount, and `r43`'s unconditional `mount`/`umount2` without locking, `MS_PRIVATE`, or `fork()`-error cleanup are all directly confirmed in source (only the exact `/home` `MS_SHARED` propagation state on a default Qubes 4.3 AppVM needs runtime confirmation for the exponential-multiplication DoS factor).
