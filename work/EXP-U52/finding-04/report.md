# EXP-U52-04: unman's `qubes-task` and `3isec-dom0.repo` — Unrestricted dom0 repo scope, unsigned repodata, stale vulnerable `shaker` RPMs on `qubes.3isec.org`, and CLI/GUI bugs

- **Target:** `unman/qubes-task` (`master` `39e88bd8748708b88b3189c0fd3dcb3fb9fe4318`), `unman/qubes.3isec.org` (`main` `8f1a0b3814bbf557ff25281398812ad6a9ac3a3b`), live repo `https://qubes.3isec.org/rpm/r4.3/current/dom0/fc41/`, forum topics #13064 and #37071.
- **Classification:** **Tracker-only (trust-model analysis, hardening, and non-security CLI/GUI bugs)**. No duplicate filing of `unman/shaker` issues already tracked in Advisory 56 / `unman/shaker#36-#38`.

## What `qubes-task` changes and whose code it trusts

- **dom0 files installed by setup (`https://qubes.3isec.org/tasks.html`):**
  - `/etc/pki/rpm-gpg/RPM-GPG-KEY-unman` imported globally into dom0's RPM keyring (`sudo rpm --import`), fingerprint `4B1F 400D F256 51B5 3C41 41B3 8B3F 30F9 C8C0 C2EF` (`unman (Qubes OS signing key) <unman@thirdeyesecurity.org>`, signing subkey `4731b36c`, expires `2027-06-30`).
  - `/etc/yum.repos.d/3isec-dom0.repo` (`enabled = 1`, `gpgcheck = 1`, `baseurl = https://qubes.3isec.org/rpm/r$releasever/current/dom0/fc41`).
  - `3isec-qubes-task-manager-2.0-1.x86_64.rpm` (`/usr/bin/qubes-task`, `/usr/bin/qubes-task-gui`, `/usr/share/qubes-task/*.txt`).
- **What task packages change in dom0 and templates:** Each `3isec-qubes-*` RPM installs Salt states under `/srv/salt/` and runs `qubesctl state.apply ...` **inside its RPM `%post` scriptlet as root in dom0** (`poc/3isec-rpms-audit.txt`), creating qubes, writing `/etc/qubes/policy.d/` policies (e.g., `3isec-qubes-admin` writes `10-admin.policy`; `3isec-qubes-cacher` prepends rules to `50-config-updates.policy` and runs `cacher.change_templates` across every template to rewrite `https://` -> `http://HTTPS///`).
- **Trust boundary:** Installing `3isec-dom0.repo` and running `3isec-qubes-*` packages grants unman's personal GPG signing key full root code execution in dom0 (explicitly acknowledged by unman on Forum #37071 Post 8).

## Observations verified live on Qubes OS 4.3.2 (`aws4` `lab1`, `boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, KSM on at L0)

1. **Unrestricted dom0 repository scope (`includepkgs` absent) and global RPM key import:**
   - Verified via live `3isec-dom0.repo` inspection (`poc/qubes-task-live.log`): `enabled = 1` with no `includepkgs=3isec-*` filter, paired with global `rpm --import` in dom0. Any package signed by unman's key in `3isec-dom0-current` can shadow or replace core Fedora/Qubes dom0 packages (`kernel`, `xen`, `qubes-core-dom0`, etc.) during routine `qubes-dom0-update` runs.
2. **Unsigned repository metadata (`repomd.xml.asc` returns HTTP 404; `repo_gpgcheck` unset) with old versions retained:**
   - Live fetch confirmed `https://qubes.3isec.org/rpm/r4.3/current/dom0/fc41/repodata/repomd.xml.asc` returns `HTTP 404 Not Found` (same for `/rpm/r4.3/templates/repodata/repomd.xml.asc`). Meanwhile the repo retains older signed versions alongside newer ones (`3isec-qubes-admin-1-3` & `1-4`, `3isec-qubes-mullvad-vpn-2025.9-1` & `2025.9-2`, `3isec-qubes-syncthing-1.4-1` & `1.4-2`, `3isec-qubes-task-manager-1.0-1` & `2.0-1`). A compromised UpdateVM or network MITM can feed forged `repomd.xml` to freeze or roll back `3isec-*` installations to older signed RPMs. (Note: stock Qubes dom0 repos also omit `repo_gpgcheck=1`, relying on `metalink` HTTPS in UpdateVM + RPM signatures in dom0.)
3. **Live `qubes.3isec.org` R4.3 repo still ships pre-fix `shaker` packages (cross-reference only, no duplicate filing):**
   - Unpacking the live RPMs downloaded from `https://qubes.3isec.org/rpm/r4.3/current/dom0/fc41/` on 2026-12-14 confirmed that `3isec-qubes-git-1.04-1.fc41.x86_64.rpm` still ships the vulnerable `qubes.Git` that ignores `QREXEC_SERVICE_ARGUMENT` (already reported in `unman/shaker#36`) and `3isec-qubes-mullvad-vpn-2025.9-2.fc41.x86_64.rpm` still ships `update_dns.nft` without `create chain` guards (already documented in Advisory 56).
4. **Live-confirmed CLI/GUI bugs and overly broad `qubes-dom0-update` flags in `3isec-qubes-task-manager-2.0-1`:**
   - `qubes-task:21`: error path references undefined `result.stderr` instead of `available_result.stderr`. Confirmed live on `aws4` `lab1` (`poc/qubes-task-live.log`): when `qubes-dom0-update` failed, `qubes-task list` crashed with `Failed to list tasks: name 'result' is not defined` (exit 1).
   - `qubes-task:40`: `task_install()` executes `sudo qubes-dom0-update --quiet --assumeyes --allowerasing <package>` with no validation that `<package>` starts with `3isec-` and no `--` separator; `--assumeyes --allowerasing` in dom0 silently erases conflicting dom0 packages without confirmation.
   - `qubes-task-gui:38`: `Worker.install()` references undefined `packages` (`self.packagesInstalled.emit(packages)`) on success, raising `NameError` after every GUI install; `WorkerThread.install()` (line 55) invokes `self.worker.install(package)` synchronously on the GUI thread before `self.start()`; `Worker.run()` (line 24) slices `split('\n')[0:-1]`, dropping the last listed package (`3isec-qubes-sys-multimedia`).

## Patch (tracker-only)

- `patch/0001-qubes-task-fix-nameerrors-and-restrict-install.patch` (verified with `python3 -m py_compile` and `git apply --check` against `39e88bd`).
- Recommended `/etc/yum.repos.d/3isec-dom0.repo` hardening: add `includepkgs=3isec-*` (and `repo_gpgcheck=1` once `repomd.xml.asc` is signed on the server).
