# Independent Round-3 Sign-Off Review — Lane E2 (Whonix 18 & Kicksecure)

- **Reviewer:** `gemini/gemini-4-carbon` (independent Round-3 verifier session)
- **Date:** 2026-12-09 (UTC)
- **Reviewed Deliverable Directory:** `/srv/qubes-lab/runs/expansion-20261209/lane-e2-round3/` (strictly read-only)
- **Baseline Round-2 Reviews Cross-Checked:**
  - `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e2-r2/review.md`
  - `/srv/qubes-lab/runs/expansion-20261209/verify-fable-e2-r2/review.md`
- **Isolated Verification Workspace:** `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e2-r3/` (`logs/01-*.log` .. `logs/05-*.log`)
- **Final Round-3 Sign-Off Verdict:** **`15 / 15 PASS` (`SUMMARY.md` `PASS`, `SHA256SUMS.txt` `PASS`, `0` QSBs, `15 / 15` in `02-outside-threat-model-worth-fixing/`)**

---

## 1. Round-3 `15/15` Verdict Ledger

| # | Patch (`patches/<repo>.patch`) | `origin/HEAD` | SHA-256 (`patches/SHA256SUMS.txt`) | R2 -> R3 Status | `git am --whitespace=error` | Round-3 Verification Evidence | Round-3 Verdict |
|---:|---|---|---|---|---|---|---|
| 1 | `apparmor-profile-dist.patch` | `f37b366626b0` | `090704c54cc80beb...` | **Updated (R3)** | Clean | `dpkg-buildpackage` + `lintian` (`rc=0`), traced `postinst` order, live kernel `aa-exec` `02755 -> 02750` (`/home` & Qubes `/rw/home`), 0 `dmesg` `DENIED` noise, 14/14 `uid=1000` denials (`rc=1 -> rc=0`) | **`PASS`** |
| 2 | `live-config-dist.patch` | `c5c5fac9be14` | `84eb152679253404...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 3 | `hardened-kernel.patch` | `f80c55d1e21e` | `4f5aa0ac73050440...` | **Updated (R3)** | Clean | Pre/post suite (`rc=1 -> rc=0`), `.deb` `Depends:` (`gnupg, gpgv, xz-utils`), real Linux `4.19.122` + bundled keys & missing/empty/garbage/unreadable/corrupt/roleswap matrix (`tmp-left=0` across all paths) | **`PASS`** |
| 4 | `corridor.patch` | `a2b49656def8` | `edb7b6b523b1ddb9...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 5 | `kloak.patch` | `bf7ab3569424` | `363e5eca583fb63d...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 6 | `usability-misc.patch` | `a0b49c8aba95` | `36bb13323b9b6b03...` | **Updated (R3)** | Clean | `dist-installer-cli-standalone` untouched (`git diff --exit-code`), host & Debian 13 `wcurl` + `curl 8.14.1` live HTTP / `301 https->http` / HTTPS, keyring & `popd` checks (`rc=1 -> rc=0`) | **`PASS`** |
| 7 | `swap-file-creator.patch` | `ee8159e15a69` | `6a6f71b1bd5cc9a6...` | **Updated (R3)** | Clean | Creation-time mode `0600` under `umask 0022` (`ext4` & `btrfs`), real `calculate-swap-size` (`origin/HEAD`) with uncommented defaults (`HIBERNATION="no"` 4096 MB & `"yes"` 8192 MB) (`rc=1 -> rc=0`) | **`PASS`** |
| 8 | `damngpl.patch` | `be23ff456289` | `5ad6eef3e4cff56c...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 9 | `qubes-template-kicksecure.patch` | `fe18de50024a` | `79bd1ba3f02213ef...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 10 | `qubes-template-whonix.patch` | `8f1826200a56` | `370835e8b0559152...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 11 | `legacy-dist.patch` | `0b4ae9e679d2` | `34d92c770343eac5...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 12 | `ro-mode-init.patch` | `08c4db247926` | `8aac56eccc686ba9...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 13 | `vm-config-dist.patch` | `2e7ac8f4422b` | `979065e2162b261b...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 14 | `initializer-dist.patch` | `c79c9b03db52` | `1890237e9e706834...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 15 | `kicksecure-meta-packages.patch` | `546cf8949d96` | `48b4ec35b3b73a13...` | Byte-identical (`cmp -s`) | Clean | Unanimous R2 dual-`PASS`; byte-identity & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |

---

## 2. Manifest Integrity, Byte-Identity & Application Hygiene (`logs/01-manifest-cmp-and-git-am-15.log`)

1. **`sha256sum -c --strict patches/SHA256SUMS.txt`:** **PASS (`15 / 15` `OK`)** — all 15 patch files in `lane-e2-round3/patches/` match `patches/SHA256SUMS.txt` under `--strict`.
2. **Root `sha256sum -c --strict SHA256SUMS.txt`:** **PASS (`137 / 137` `OK`)** — every file in `lane-e2-round3/` (`SUMMARY.md`, `Containerfile`, `patches/SHA256SUMS.txt`, 15 patches, 36 logs, and 83 test harnesses/fixtures/stubs) verifies cleanly with zero missing or unlisted files.
3. **`cmp -s` Byte-Identity of the 11 Unanimous Dual-`PASS` Round-2 Patches:** **PASS (`11 / 11`)** — `cmp -s` against `lane-e2-round2/patches/` returned `rc=0` for `corridor.patch`, `kloak.patch`, `qubes-template-kicksecure.patch`, `qubes-template-whonix.patch`, `live-config-dist.patch`, `damngpl.patch`, `ro-mode-init.patch`, `legacy-dist.patch`, `vm-config-dist.patch`, `initializer-dist.patch`, and `kicksecure-meta-packages.patch`.
4. **Fresh `--no-hardlinks` `origin/HEAD` Clones & `git am --whitespace=error`:** **PASS (`15 / 15`)** — every patch applied cleanly onto a fresh `git clone --no-hardlinks` clone at `origin/HEAD` with empty `git diff --check`, matching upstream `origin/HEAD` hashes, `Author: faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, and `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.
5. **Deliverable Hygiene:** Zero host IP addresses, cloud instance identifiers, or private key material appear anywhere in `lane-e2-round3/`, and `lane-e2-round3/tests/` contains zero hardcoded `/srv/qubes-lab` paths.

---

## 3. Independent Verification of the 4 Updated Round-3 Patches

### 3.1 `apparmor-profile-dist.patch` — Verdict: `PASS` (`logs/02a-*.log`, `logs/02b-*.log`)
- **Round-2 Defects Resolved:** Incorporates all Round-2 required and recommended changes from both reviewers:
  - Grants write-only directory-inode permissions (`/home/*/ w,`, `@{HOMEDIRS}/*/ w,`, `/rw/home/*/ w,`), `/rw/home/ r,`, and `capability fsetid,` while denying plain files directly under `/home` (`deny /home/* rwlkmx,`, `deny @{HOMEDIRS}/* rwlkmx,`, `deny /rw/home/* rwlkmx,`) and all directory contents (`deny /home/*/** rwlkmx,`, `deny @{HOMEDIRS}/*/** rwlkmx,`, `deny /rw/home/*/** rwlkmx,`), updating the commit message accordingly.
  - Adds `/{,usr/}bin/cat rix,` (for upstream `pam-info` `cat -- /proc/cmdline`), `deny unix,`, `deny /usr/local/lib/python3*/** r,`, and `@{PROC}/@{pid}/loginuid r,`.
  - Adds executable `debian/apparmor-profile-dist.postinst` (`0755`) placing `#DEBHELPER#` first and reloading loaded caller profiles via `/lib/apparmor/apparmor.systemd reload` (or `/usr/lib/apparmor/apparmor.systemd reload`) on `configure` when `[ -d /run/systemd/system ]` and `aa-enabled --quiet` succeed.
- **Debian 13 (`debian:trixie`) Packaging & `postinst` Execution Order (`logs/02a-apparmor-dpkg-and-lintian.log`):**
  - `dpkg-buildpackage -us -uc -b` succeeded (`rc=0`), producing `apparmor-profile-dist_10.7-1_all.deb`.
  - `lintian --display-info --fail-on error,warning` passed (`rc=0`, zero errors, zero warnings, zero info tags).
  - `DEBIAN/conffiles` registers both `/etc/apparmor.d/abstractions/base.d/kicksecure` and `/etc/apparmor.d/usr.libexec.security-misc.pam-helpers`.
  - `dpkg` install/remove/purge succeeded as a safe no-op in a container without `/run/systemd/system`. With `/run/systemd/system` present and traced `aa-enabled` / `apparmor_parser` / `apparmor.systemd`, `dpkg` `postinst configure` executed `apparmor_parser -r -T -W /etc/apparmor.d/usr.libexec.security-misc.pam-helpers` **first** (`dh_apparmor`) and `apparmor.systemd reload` **second**, proving zero fail-closed window during live package upgrades.
- **Live Kernel `aa-exec` Verification (`logs/02b-apparmor-live-kernel.log`):**
  - Lane suite verified `pre-fix rc=1 -> post-fix rc=0`.
  - Independent kernel `aa-exec` harness against real upstream `security-misc` (`origin/HEAD`), `helper-scripts` (`origin/HEAD`), and caller profiles (`home.tor-browser.firefox`, `usr.bin.hexchat`, `usr.bin.systemcheck`) confirmed:
    1. **Live upgrade transition:** Helper label read from `/proc/<pid>/attr/apparmor/current` was `unconfined` before caller reload and immediately switched to `..._helpers (enforce)` once caller profiles reloaded.
    2. **`permission-lockdown` (`02755 -> 02750`):** Locked `/home/user` and `/home/alice` from `02755 -> 02750` (preserving `S_ISGID`) with empty stderr and wrote `/var/cache/security-misc/state-files/*` across all 3 caller profiles; also locked Qubes-style bind-mounted `/rw/home/user` (`mount --bind /rw/home /home`) from `02755 -> 02750` cleanly.
    3. **Zero audit-log noise:** Legitimate PAM runs (`pam-info` with `faillock` records, `pam-abort-on-locked-password`, `pam_only_if_login`, `pam_faillock_not_if_x`, and `permission-lockdown`) produced **zero** `apparmor="DENIED"` records in kernel `dmesg`.
    4. **Adversarial `uid=1000` confinement:** Confirmed `EACCES` denial across all 14 probes: `opendir` on `/home/user` and `/rw/home/user`, read/write inside `/home/user/*` and `/rw/home/user/*`, read and `chmod` on a plain file `/home/top.txt` directly under `/home`, writes to `/tmp`, `/var/tmp`, `/dev/shm`, and `/run/user/1000`, `AF_INET` and `AF_UNIX` socket creation, and execution of unlisted binaries (`/usr/bin/env`). Zero temporary test profiles remained in `/sys/kernel/security/apparmor/profiles` on exit.

### 3.2 `hardened-kernel.patch` — Verdict: `PASS` (`logs/03-hardened-kernel.log`)
- **Round-2 Defect Resolved:** Guards `gpg --batch --dearmor` (plus `[ ! -r ... ]` and `[ ! -s ... ]`), `xz --decompress`, and `tar -xf` under `set -o errexit` so every failure path prints a clear `ERROR:` message, cleans up `${gpg_tmp_dir}` and `${uncompressed_tar}` via `safe-rm`, and returns `1` with `tmp-left=0`.
- **Independent Verification:**
  - Lane suite verified `pre-fix rc=1 -> post-fix rc=0`.
  - Built `.deb` verified `Depends:` includes `gnupg, gpgv, xz-utils`.
  - Tested against the genuine upstream Linux `4.19.122` archive, `sha256sums.asc`, `linux-4.19.122.tar.sign`, and `linux-hardened-4.19.122.a.patch.sig` with the real bundled keys:
    - Missing, empty, garbage-corrupt, and unreadable (`chmod 000`) key files all exited `rc=1` with `tar_ran=0`, `tmp-left=0`, and `ERROR: Missing or empty trusted OpenPGP key(s)...`.
    - Role-swapped keys (`autosigner` substituted for `kernel` developer key) exited `rc=1` with `tar_ran=0` and `tmp-left=0`.
    - Genuine upstream `4.19.122` run (`HOME=/nonexistent`) verified all three OpenPGP roles and SHA-256, extracted and patched cleanly (`rc=0`, `tar_ran=1`), and left `tmp-left=0`.

### 3.3 `swap-file-creator.patch` — Verdict: `PASS` (`logs/04-swap-file-creator.log`)
- **Round-2 Defect Resolved:** Restores `#HIBERNATION="no"` and `## Pass 'yes' to create a swap file large enough for hibernation.` in `etc/default/swap-file-creator` (and updates the commit message) to match `calculate-swap-size` from `helper-scripts`, while keeping `( umask 0077 && ... )` swapfile creation and `SWAPFILE_SIZE_CUSTOM_MB` / `VERBOSE` / `DO_PRE_CHECK` alignment.
- **Independent Verification:**
  - Confirmed `tests/fixtures/helper-scripts/usr/bin/calculate-swap-size` is byte-identical (`cmp -s`) to `/srv/qubes-lab/repos/helper-scripts` `origin/HEAD`.
  - Lane suite verified `pre-fix rc=1 -> post-fix rc=0`.
  - Independent `do_start` execution against the real `calculate-swap-size` script under `umask 0022` using the uncommented settings extracted directly from patched `etc/default/swap-file-creator` (`VERBOSE="false"`, `HIBERNATION="no"`, `DO_PRE_CHECK="true"`) succeeded (`rc=0`, 4096 MB swapfile for 4096 MB RAM, creation-time mode `600` at `mkswap` on `ext4`), and with `HIBERNATION="yes"` on `btrfs` succeeded (`rc=0`, 8192 MB swapfile, creation-time mode `600` at `btrfs filesystem mkswapfile`).

### 3.4 `usability-misc.patch` — Verdict: `PASS` (`logs/05-usability-misc.log`)
- **Round-2 Defect Resolved:** Drops both hand-edited hunks in `usr/share/usability-misc/dist-installer-cli-standalone` (`AUTOGENERATED CODE! DO NOT MODIFY` per header and `AGENTS.md`), touching only `usr/bin/dist-installer-cli` and `usr/bin/scurl-download`.
- **Independent Verification:**
  - `git diff --name-only origin/HEAD..HEAD` lists exclusively `usr/bin/dist-installer-cli` and `usr/bin/scurl-download`, and `git diff --exit-code origin/HEAD..HEAD -- usr/share/usability-misc/dist-installer-cli-standalone` is empty (`rc=0`).
  - Confirmed `debian/usability-misc.links` maps `/usr/bin/scurlget -> /usr/bin/scurl-download`.
  - Pre/post suite verified `rc=1 -> rc=0` on both the build host and inside Debian 13 (`trixie`) using `/usr/bin/wcurl` and `curl 8.14.1`: direct `http://` and live `301 https:// -> http://` downgrade redirects fail closed (`rc=1`, `Protocol "http" disabled`) with zero files written, direct `https://` succeeds (`rc=0`), `dist-installer-cli` checks `/usr/share/keyrings/oracle-virtualbox-2016.asc`, and `check_hash()` restores `PWD` via `popd` on failure.

---

## 4. `SUMMARY.md`, Threat-Model Placement & Round-1 Withdrawal Audit — Verdict: `PASS`

1. **Threat-Model Placement (`0` QSBs / `15` Non-QSB):**
   - Accurately places **`0 / 15`** patches in `01-in-qubes-threat-model-qsb/` and **`15 / 15`** in `02-outside-threat-model-worth-fixing/`.
   - None crosses a Qubes VM/hypervisor isolation boundary (`apparmor-profile-dist` is intra-VM AppArmor confinement hardening; `live-config-dist`, `hardened-kernel`, `corridor`, `kloak`, and `ro-mode-init` are Host Live ISO, optional non-default, or non-Qubes packages; `swap-file-creator` skips Xen by default; `usability-misc` and `damngpl` harden standalone CLI utilities; and patches 9–15 are build-time chroot path, upgrade, rendering, SBOM, and `postinst` marker fixes explicitly labeled `"no security impact demonstrated"`).
2. **`apparmor-profile-torbrowser.patch` Withdrawal Note:**
   - Explicitly and accurately records the Round-1 withdrawal of `apparmor-profile-torbrowser.patch` and `test_apparmor-profile-torbrowser.sh`: Linux `fs/proc/base.c:environ_read` (`PTRACE_MODE_READ_FSCREDS` -> AppArmor `ptrace (read)` mediation against `<abstractions/base>`'s `ptrace (read) peer=@{profile_name},`) already blocks cross-domain `/proc/<pid>/environ` reads pre-patch, while `@{pid}` expands at compile time to a numeric PID regex that does not isolate same-profile sibling processes.
3. **All Round-2 `SUMMARY.md` Calibrations Verified:**
   - Every Round-2 calibration item from both `verify-carbon-e2-r2/review.md` and `verify-fable-e2-r2/review.md` is accurately reflected and backed by verbatim artifacts in `lane-e2-round3/`: `Containerfile` and self-contained `tests/fixtures/helper-scripts/` are shipped; `logs/apparmor-profile-dist-dpkg-buildpackage.log`, `logs/hardened-kernel-real-artifacts-matrix.log`, `logs/trixie-container-rerun.log` (full per-suite traces), and `logs/usability-misc-trixie-live.log` match their textual claims; `/etc/shadow` DAC vs root `passwd -S` access, TCP denial probing, `/{,usr/}bin/python3*`, `permission-lockdown` `02755 -> 02750` parity, `/etc/pam-info-debug` stderr behavior, unprivileged container offline/unit paths, `corridor` Round-1 sysctl history and restart/stopped-state boundaries, `kloak` non-Qubes meta-package scope and mocked-`/proc` / systemd-vs-AppArmor attribution, `usability-misc` `scurlget` alias and untouched autogenerated standalone file, `swap-file-creator` `HIBERNATION` `'yes'`/`'no'`, and `qubes-template-whonix` line `214` (upstream) / `216` (patched) are all exact.
