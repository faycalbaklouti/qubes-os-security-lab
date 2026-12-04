# Hostile Opposite-Model-Family Patch & Regression Review: `qubes-fwupd`, `qubes-app-linux-input-proxy`, `qubes-core-admin-linux` (`qubes-pciback.sh`)

- **Reviewer:** `gemini/gemini-4-carbon` (opposite model family to `claude-opus-5-5` / `claude-fable-5-2`)
- **Date:** 2026-12-03
- **Target series:** `/srv/qubes-lab/runs/frontiers-20261203/build-fwupd-input-pciback/` (`SUMMARY.md`, `patches/`, `tests/`, `logs/`, git branches)
- **Cross-checked against:** `verify-opus-123/report.md`, `verify-opus-56/report.md`, upstream `qubes-core-admin`, `qubes-core-admin-client`, `qubes-core-qrexec`, `qubes-desktop-linux-manager`, `fwupd` 2.0.16 (`data/remotes.d/lvfs*.conf`), and Fedora 41 (`dracut` 103, `openssl` 3.2.6, `libjcat` 0.2.5, `glibc` `getopt_long`)
- **Isolation & safety:** No contact with `dom0`, `/srv/qubes-lab/vm`, local `/tmp`, or any `virtgpu*` image/container. All empirical reproductions ran in throwaway `podman run --rm` containers on `aws` (`localhost/bfip-fc41`) or host bash, with logs saved in `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-fwupd-input-pciback/`.

---

## Executive Summary

Across the 3 repositories (**21 distinct commits**; 30 total branch commits counting `qubes-fwupd` wrapper commits and the `qubes-core-admin-linux` `release4.3` cherry-picks), **14 commits `PASS`** and **7 commits require `FIX`** before upstream submission or GitHub publication:

| Repository / Branch | Commits Reviewed | `PASS` | `FIX` | Key Blocking Regressions / Defects Found |
|---|---:|---:|---:|---|
| **`qubes-fwupd`** (`fix/security-hardening` `78180e9..48e3601` + `fwupd` `0012`..`0020`) | 10 (wrapping 9 inner patches + Debian sync) | 7 | **3** | **1.** `0014` (`fe736b1`): `_specify_updatevm()` `and` -> `or` with `^sys-` **breaks valid Qubes UpdateVMs** like `cacher`, `my-vpn`, and `anon-whonix`.<br>**2.** `0020` (`48e3601`): `--url=` rejects `https://cdn.fwupd.org/downloads/` (the actual `MetadataURI` shipped in `/etc/fwupd/remotes.d/lvfs.conf` and `lvfs-testing.conf`) and still parses `sys.argv` via substring `"--url=" in arg`.<br>**3.** `0001` (`86ee5b3`): commit message still claims Debian/`--whonix` refreshes "always fail", contradicting the lane's own Debian 12/13 refutation (`AGENTS.md` §4 claim bar). |
| **`qubes-app-linux-input-proxy`** (`fix/security-hardening` `6a517c4..8cedc93`) | 9 | 7 | **2** | **1.** `0003` (`91748fe`): `qubes-input-sender` omits `LC_ALL=C`, so under `en_US.UTF-8` (default Fedora locale) `[[ "$SERVICE_RPC" =~ ^[A-Za-z0-9_.+-]+$ ]]` **accepts non-ASCII UTF-8 letters** (`qubes.InputMouse+café` -> `rc=0`).<br>**2.** `0006` (`ce05f24`): `optind = 1` (instead of `optind = 0`) fails to reset glibc `getopt_long`'s internal `__nextchar` pointer after a mid-cluster error (`-xZ`), misparsing the next call (`--mouse` fails with `invalid option -- 'Z'`) and risking UAF/UAR on freed `argv`. |
| **`qubes-core-admin-linux`** (`main` `27643ac..a24f496` & `release4.3` `261db2e..943139b`) | 2 (×2 branches = 4 commits) | 0 | **2** (both branches) | **1.** `0001` (`ed3d10ba` / `00821d11`): bare `rd.qubes.hide_pci` (or `rd.qubes.hide_pci rd.qubes.hide_pci=03:00.0`) **halts dom0 boot via `die`** (not just `warn` as the commit message claims!) because `dracut-getargs` outputs literal `"rd.qubes.hide_pci"`; bare `rd.qubes.dom0_usb` alongside `rd.qubes.dom0_usb=00:14.0` **wipes `dom0_usb=""` and locks the USB keyboard out of dom0**.<br>**2.** `0002` (`a24f496` / `943139b`): `( set -e ... ) || die` **suppresses `set -e` for the entire loop**, so `unbind`/`new_slot`/`bind` failures on any non-final device (and non-existent direct BDFs like `rd.qubes.hide_pci=00:1f.0,03:00.0`, which `resolve_dev` accepts without checking sysfs) silently allow boot to continue; `resolve_dev` lacks `LC_ALL=C` (`00:1é.0` accepted under `en_US.UTF-8`); `dom0_usb` wipes valid controllers on a single non-hex typo. |

---

## Direct Answers to Specific Review Questions

### 1. `qubes-fwupd`
- **Does `_specify_updatevm()` reject valid Qubes UpdateVMs whose names don't start with `sys-` (e.g. `my-vpn` or `cacher`)?**
  - **YES — CONFIRMED REGRESSION (`FIX` on `0014` / `fe736b1`).**
  - Qubes OS officially allows any non-AdminVM qube to be configured as `updatevm` (`qubes-core-admin/qubes/app.py:1192`, `qubes-desktop-linux-manager/qubes_config/global_config/updates_handler.py:470-474`, and `qubes-dom0-update:12-17`), including popular setups like `cacher`, `my-vpn`, or `anon-whonix`.
  - Pre-patch, `p.returncode != 0 and not UPDATEVM_REGEX.match(self.updatevm)` evaluated `False` whenever `qubes-prefs` exited `0`, so `cacher`, `my-vpn`, and `anon-whonix` worked. Post-patch (`or`), all three raise `Exception("Specifying updatevm failed")` (reproduced in `fwupd-and-input-repros.log`). Worse, `re.compile(r"^sys-")` is not end-anchored, so it enforced a naming convention Qubes OS does not require while not even validating full VM name syntax.
- **Does multi-blob `.p7b` handling (`Kind == 3`) work for both RSA `LVFS-CA` first and `LVFS-CA-2025PQ` first without breaking old or new `dom0` / UpdateVM combinations?**
  - **YES — `PASS` (`0015` / `4fe0cd0`).**
  - Uses `JCAT_BLOB_KIND_PKCS7 = 3` (correct in libjcat; `4` is SHA-1) and `zlib.decompressobj(16 + zlib.MAX_WBITS)` (ignores LVFS's 8-byte `b'IHATECDN'` CDN-busting trailer; we also verified `jcat-tool info` rejects uncompressed JSON `.jcat`, so gzip decompression matches `libjcat`'s format invariant).
  - Because `_write_p7b_signatures()` writes PKCS#7 PEM blocks in `reversed(signatures)` order:
    - **Today's LVFS order (`[LVFS-CA-2025PQ, LVFS-CA]`):** `.p7b` contains `[LVFS-CA, LVFS-CA-2025PQ]`. Both **old `dom0`** (`openssl cms -verify` and `jcat-tool import` read only the first PEM block = `LVFS-CA`) and **new `dom0`** (`_p7b_verification` iterates PEM blocks and keeps `LVFS-CA` alone) succeed (`4/4` combinations pass).
    - **Reversed LVFS order (`[LVFS-CA, LVFS-CA-2025PQ]`):** **new UpdateVM + new `dom0`** tries `LVFS-CA-2025PQ` (fails OpenSSL 3.2 decode), then tries `LVFS-CA` (succeeds), overwrites `.p7b` with `LVFS-CA` alone, and `jcat-tool verify` passes on Debian 12, 13, 14 and Fedora 41, 44. Combinations involving an unpatched UpdateVM or unpatched `dom0` fail closed on reversed order, identical to unpatched Qubes 4.3 today.
- **Does `--url=` validation allow `https://cdn.fwupd.org/downloads/` as well as `https://fwupd.org/downloads/`?**
  - **NO — NEEDS `FIX` (`0020` / `48e3601`).**
  - `FWUPD_DOWNLOAD_PREFIX` is only `"https://fwupd.org/downloads/"`. Passing `--url=https://cdn.fwupd.org/downloads/firmware.xml.zst` or `--url=https://cdn.fwupd.org/downloads/firmware-testing.xml.zst` — the **exact `MetadataURI` values shipped in `/etc/fwupd/remotes.d/lvfs.conf` and `lvfs-testing.conf`** in Fedora 41 / fwupd 2.0.16 — fails with `SystemExit(1)` (`Metadata must be stored in the Linux Vendor Firmware Service`). Also, `for arg in sys.argv: if "--url=" in arg: metadata_url = arg.replace("--url=", "")` still inspects `sys.argv[0]` and matches `--url=` as a substring rather than `arg.startswith("--url=")`.

### 2. `qubes-app-linux-input-proxy`
- **Memory leaks & FD leaks:**
  - **Production build (`src/input-proxy-receiver.c`):** **0 memory leaks, 0 double-frees, 0 FD leaks, 0 double-closes** across all normal and error paths (`parse_options`, `receive_and_validate_caps`, `register_device`, `process_events`, `out:`).
  - **Fuzzing build (`FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION`, pre-existing bug worth fixing):** `input_proxy_receiver_main()` sets `fd = 1;` at line 610 (even though `dst` is unused in fuzzing mode after Commit 1's `(void)dst;`) and executes `if (fd != -1) close(fd);` at line 635, **closing `stdout` (`fd 1`) of the fuzzer process on the first valid input**! From iteration 2 onward, `pipe()` allocates `pipe_fd[0] = 1` (`fwupd-and-input-repros.log`), and if libFuzzer/ASan opens any internal FD that lands on `fd 1`, `input_proxy_receiver_main()` closes it.
  - **Glibc `getopt_long` state bug (`0006` / `ce05f24` -> `FIX`):** Resetting `optind = 1` instead of `optind = 0` leaves glibc's internal `d->__nextchar` dangling after any error mid-short-option-cluster (e.g., `"-xZ"`), causing the next `parse_options()` call (`"--mouse"`) to read `'Z'` from the old `argv` and fail (`locale-and-optind-repros.log`), or trigger stack/heap UAR/UAF if the prior `argv` was freed.
- **Option parsing regressions (`-m`, `-k`, `-t`, `-n`, `-v`, `-p`, `-q`, `--vendor`, `--product`):**
  - **None.** `-m`, `-k`, `-t`, `-n`, `-q`, `--vendor`, `--product` behave identically (with `-n` no longer crashing `free()`), `-v` now increments `log_level` as documented instead of swallowing the next option, default `log_level = 1` is preserved, and `-p` never had a `case 'p':` handler in upstream (it always hit `default: usage(); return -1;`, and no caller in any Qubes repo uses `-p`).
- **Existing `/etc/qubes/policy.d/` `qubes.Input*` rules & RPC scripts:**
  - **`input-proxy-arg` (`0002` / `f2d7c46` -> `PASS`):** Preserves existing wildcard (`*`) and per-device (`+port+product+serial` and trailing `+` when `UNIQ=""`) policy rules. Because `qrexec-daemon.c:894` (`sanitize_name(s, "+")`) already mapped bytes outside `[A-Za-z0-9_.+-]` to `_`, sanitizing each part with `LC_ALL=C` and `[!a-zA-Z0-9_.-] -> _` produces the exact same policy argument for every device whose USB strings did not contain a literal `+`.
  - **`qubes-input-sender` (`0003` / `91748fe` -> `FIX`):** Missing `LC_ALL=C` lets non-ASCII UTF-8 letters pass `^[A-Za-z0-9_.+-]+$` under `en_US.UTF-8` (`locale-and-optind-repros.log`).

### 3. `qubes-core-admin-linux` (`qubes-pciback.sh` on `main` & `release4.3`)
- **Bare `rd.qubes.hide_pci` / empty `manual_pcidevs`:**
  - **Empty `manual_pcidevs` (`""` when absent, or `rd.qubes.hide_pci=` with `=`):** Works even when `lspci` finds zero network/USB devices (`HIDE_PCI=" "` matches `^[0-9a-f_.:$ws-]+$` because `ws=$' \n'`).
  - **Bare `rd.qubes.hide_pci` (no `=`) and bare `rd.qubes.dom0_usb` (no `=`): CONFIRMED BOOT / KEYBOARD REGRESSION (`FIX` on `0001`).** `dracut-getargs` outputs the literal option name (`"rd.qubes.hide_pci"` / `"rd.qubes.dom0_usb"`) for bare options without `=`. Pre-patch (`getarg`), `rd.qubes.hide_pci`, `rd.qubes.hide_pci rd.qubes.hide_pci=03:00.0`, and `rd.qubes.hide_all_usb rd.qubes.dom0_usb rd.qubes.dom0_usb=00:14.0` all booted cleanly and honored `03:00.0` / `00:14.0`. Post-patch (`getargs`), bare `rd.qubes.hide_pci` (even followed by `rd.qubes.hide_pci=03:00.0`) **calls `die` at line 65 and halts dom0 boot**, and bare `rd.qubes.dom0_usb` before `rd.qubes.dom0_usb=00:14.0` **wipes `dom0_usb=""` and binds the dom0 USB controller `00:14.0` to `pciback`**, locking out the user's USB keyboard!
- **`( set -e ... ) || die` subshell `errexit` suppression:**
  - **CONFIRMED (`FIX` on `0002`).** Because `( set -e; for dev in $HIDE_PCI; do ... done )` is on the left side of `||`, POSIX sh / Bash disables `set -e` throughout the entire subshell. Worse: `resolve_dev()` in Commit 2 never checks `[ -e "/sys/bus/pci/devices/$BDF" ]` for direct `(S)BDF` inputs (`00:1f.0` returns `rc=0`, `"0000:00:1f.0"`). On real Linux sysfs, writing `0000:00:1f.0` to `pciback/bind` fails with `-ENODEV` (or a busy device fails `unbind`), and if any valid device follows it (`rd.qubes.hide_pci=00:1f.0,03:00.0`), the loop finishes with `rc=0`, `die` never runs, and boot continues silently! (`tests/pciback/harness.sh` missed this because `new_slot`/`bind` were mocked as FIFOs.)
- **`dom0_usb` matching:**
  - Valid 4-digit/5-digit segments, uppercase hex, SBDF, and bridge paths (`00_1c.4-00_00.0`) normalize to `$segment:bb:dd.f` on both sides (`$BDF` and `$exposed`) and match properly.
  - **However**, error handling is inconsistent: a hex-only bad entry (`rd.qubes.dom0_usb=00:14.0,00:14`) skips only `00:14` via `|| continue` and keeps `00:14.0` in dom0, whereas a single non-hex character (`rd.qubes.dom0_usb=00:14.0,00:1g.0`) triggers line 70 `dom0_usb=""` and **takes `00:14.0` away from dom0**. Also `resolve_dev` lacks `LC_ALL=C`, accepting `00:1é.0` under `en_US.UTF-8`.

---

## Per-Commit Verdict Ledger

### 1. `qubes-fwupd` (`78180e9..48e3601`) & `fwupd-contrib-qubes` (`0012`..`0020`)

*Packaging parity check:* `fwupd.spec.in` and `debian-pkg/debian/patches/series` list the exact same 19 patches (`0001`..`0005`, `0007`..`0020`). Patches `0002`..`0020` in the repo root and `debian-pkg/debian/patches/` are byte-for-byte identical (`cmp -s`), and all 19 apply with `--fuzz=0` in `rpmbuild` (Fedora 41) and `dpkg-buildpackage` (Debian 12, 13, 14).

| # | `qubes-fwupd` Commit | Inner `fwupd` Patch (`contrib/qubes`) | Verdict | Detailed Findings & Required Fix |
|---:|---|---|---|---|
| 1 | `86ee5b3` (`0001-debian-apply-the-same-Qubes-patches-as-the-RPM-packa.patch`) | Copies `0002`..`0011` to `debian-pkg/debian/patches/` + updates `series` | **`FIX`** *(commit message)* | **Code/packaging diff is clean** and fixes Debian 14 (`forky`, `jcat` 0.2.5) `FileNotFoundError`. **Commit message must be fixed:** it still asserts `'qubes-fwupdmgr refresh' with a Debian UpdateVM, and 'refresh --whonix', therefore always fail`, which was refuted by `logs/60` (Debian 12, Debian 13, and Whonix ship `jcat` 0.2.3 and succeed today). Amend commit message to state only Debian 14 (`libjcat >= 0.2.4`) crashes today, while syncing patches keeps Debian and RPM builds identical. |
| 2 | `5ec7fd1` | `0012-qubes-download-the-Heads-update-over-Tor-with-whonix.patch` (`0e8eb43`) | **`PASS`** | Passes `whonix=whonix` to `self._download_firmware_updates(...)` in `heads_update()`. Minimal, clean, zero regressions. |
| 3 | `1e56ab2` | `0013-qubes-pass-filter-escape-chars-to-the-firmware-downl.patch` (`7bd9b31`) | **`PASS`** | Adds `--filter-escape-chars` to `cmd_firmware_download`, matching `run_cmd` and fixing `qvm-run` failure when stdout is not a TTY (`qvm_run.py:345-346`). Zero regressions. |
| 4 | `fe736b1` | `0014-qubes-fail-when-the-UpdateVM-cannot-be-determined.patch` (`bbb9006`) | **`FIX`** *(regression)* | **Regression:** Changing `and` to `or` with `UPDATEVM_REGEX = re.compile(r"^sys-")` breaks all valid Qubes UpdateVMs not prefixed with `sys-` (`cacher`, `my-vpn`, `anon-whonix`, etc.), which Qubes OS supports (`qubes/app.py:1192`, `updates_handler.py:470-474`, `qubes-dom0-update:12-17`) and which worked before this patch. **Fix:** Validate `p.returncode == 0`, non-empty `self.updatevm`, `re.fullmatch(r"[a-zA-Z][a-zA-Z0-9_.-]{0,30}", self.updatevm)` (matching `qubes.vm.validate_name`), and `self.updatevm.lower() not in {"dom0", "domain-0", "none", "default"}`. |
| 5 | `4fe0cd0` | `0015-qubes-handle-several-PKCS-7-signatures-in-the-metada.patch` (`421dfac`) | **`PASS`** | Uses `JCAT_BLOB_KIND_PKCS7 = 3`, `zlib.decompressobj(16 + zlib.MAX_WBITS)`, `reversed(signatures)` in UpdateVM, and bounded PEM block iteration (`<= 8` blocks, `<= 1 MiB`) in `dom0`. Works for both `[PQ, RSA]` and `[RSA, PQ]` on new UpdateVM + new `dom0`, and preserves backward compatibility with old `dom0` on today's LVFS (`[PQ, RSA]`). *(Optional hardening: pass `shallow=False` to `filecmp.cmp(file_path, verify_output, shallow=False)` and use `\r?\n` in `P7B_PEM_REGEX`.)* |
| 6 | `13c6fa8` | `0016-qubes-do-not-make-dom0-cache-and-boot-updates-group-.patch` (`d87b0e8`) | **`PASS`** | Uses `umask(0o022)` with `try/finally` restoration and strips `0o022` on existing dom0 cache / `/boot/updates` dirs. Verified `qubes-fwupdmgr` runs exclusively as root (`euid == 0`) and no non-root Qubes component writes to `/var/cache/fwupd/qubes`. *(Optional hardening: `os.lstat` + `stat.S_ISDIR` before `os.chmod`.)* |
| 7 | `67f87f7` | `0017-qubes-check-the-checksum-of-cached-firmware-archives.patch` (`2931137`) | **`PASS`** | Calls `self._check_shasum(self.arch_path, sha)` on cached firmware archives in `_download_firmware_updates()`, matching `handle_fw_update()`. Zero regressions. |
| 8 | `a7ebf5e` | `0018-qubes-validate-the-Heads-release-version-used-as-a-d.patch` (`eb92a61`) | **`PASS`** | Enforces `HEADS_VERSION_REGEX = re.compile(r"[A-Za-z0-9][A-Za-z0-9._+-]*")` (`fullmatch`) and resets `self.heads_update_sha = None` per release. Blocks path traversal while accepting standard Heads version strings. *(Optional cleanup: also require `self.heads_update_sha` before returning `SUCCESS` so missing-sha256 releases fail before invoking `qvm-run` with `--sha=None`.)* |
| 9 | `25f71e8` | `0019-qubes-refuse-a-Heads-firmware.rom-that-is-not-a-regu.patch` (`f032abc`) | **`PASS`** | Rejects symlinks and non-regular files (`os.path.islink(update_path) or not os.path.isfile(update_path)`) before `shutil.copyfile()`. Zero regressions with real `gcab`. |
| 10 | `48e3601` | `0020-qubes-require-url-to-start-with-the-LVFS-download-pr.patch` (`1ec2851`) | **`FIX`** *(incomplete allowlist + `argv` parsing)* | **Defect:** Rejects `https://cdn.fwupd.org/downloads/...`, which is the official LVFS `MetadataURI` configured in Fedora 41 / fwupd 2.0.16 `/etc/fwupd/remotes.d/lvfs.conf` and `lvfs-testing.conf`. Also leaves `for arg in sys.argv: if "--url=" in arg: metadata_url = arg.replace("--url=", "")` (substring match including `sys.argv[0]`). **Fix:** Allow prefixes `("https://fwupd.org/downloads/", "https://cdn.fwupd.org/downloads/")`, iterate `sys.argv[1:]` with `if arg.startswith("--url="): metadata_url = arg[len("--url="):]`, and ensure `os.path.basename(metadata_url)` is non-empty and not `.` / `..`. |

---

### 2. `qubes-app-linux-input-proxy` (`6a517c4..8cedc93`)

| # | Commit | Subject | Verdict | Detailed Findings & Required Fix |
|---:|---|---|---|---|
| 1 | `a363ca0` | `fuzz: build the fuzzing harness cleanly with -Wall -Wextra -Werror` | **`PASS`** | Safe `(int)Size` cast (`Size <= PIPE_SZ == 65536`) and `(void)dst;` under `#ifdef FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION`. *(Note pre-existing fuzzer bug at `input-proxy-receiver.c:610,635`: `fd = 1;` under `FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION` causes `out:` to call `close(1)`, closing `stdout` on the first valid input so `pipe()` reuses `fd 1` on subsequent iterations; leaving `fd = -1` in fuzzing mode avoids closing `fd 1`.)* |
| 2 | `f2d7c46` | `input-proxy-arg: allow only safe characters in the qrexec argument` | **`PASS`** | `export LC_ALL=C` + per-part `${...//[!a-zA-Z0-9_.-]/_}` matches `qrexec-daemon`'s `sanitize_name(s, "+")` for all valid characters while blocking `+`/space injection inside parts. Preserves trailing `+` for serial-less USB devices (`UNIQ=""`) and preserves existing `/etc/qubes/policy.d/` `qubes.Input*` wildcard and per-device rules. |
| 3 | `91748fe` | `qubes-input-sender: validate the service name and quote the device path` | **`FIX`** *(missing `LC_ALL=C`)* | `printf -v event_file_quoted '%q' "$EVENT_FILE"` safely quotes `EVENT_FILE` for `qrexec-client -l` (`bash -c`). **Defect:** Unlike Commit 2, `qubes-input-sender` does **not** set `LC_ALL=C`. Under `LC_ALL=en_US.UTF-8` (default Fedora locale), glibc's ERE range `[A-Za-z]` collates accented UTF-8 characters (`é`, `ä`, `ą`, etc.) inside `A-z`, so `qubes-input-sender "qubes.InputMouse+café" ...` **returns `0` instead of `1`** (`locale-and-optind-repros.log`). **Fix:** Add `export LC_ALL=C` (or `LC_ALL=C` on the `[[ =~ ]]` / `printf` commands) and add an `en_US.UTF-8` test case. |
| 4 | `527695c` | `input-proxy-receiver: copy the --name argument` | **`PASS`** | `free(opt->name); opt->name = strdup(optarg);` handles repeated `-n/--name` and `free(opt.name)` on `parse_options` error (`rc == -1`) and at `out:`. Zero leaks, zero invalid frees. |
| 5 | `8dd8a03` | `input-proxy-receiver: check calloc() and strdup() results` | **`PASS`** | Checks `calloc()` in `receive_and_validate_caps()` and `strdup()` in `register_device()` for `NULL`, returning `-1` cleanly so `main()` frees/closes resources at `out:`. |
| 6 | `ce05f24` | `input-proxy-receiver: reset getopt state before parsing options` | **`FIX`** *(`optind = 0` vs `1`)* | **Defect:** In glibc `getopt_long()` (see `getopt(3)`), `optind = 1` does **not** reset internal `d->__nextchar`. If `parse_options()` returns `-1` mid-cluster on bundled short options (e.g. `"-xZ"`), `d->__nextchar` still points to `'Z'` in the previous `argv`: a subsequent `parse_options(..., {"prog", "--mouse"})` fails with `invalid option -- 'Z'` (`rc = -1, EV_REL = 0`), and dereferences freed/out-of-scope memory if the previous `argv` is gone! **Fix:** Change `optind = 1;` to `optind = 0;`. |
| 7 | `f8df986` | `input-proxy-receiver: keep the default log level` | **`PASS`** | Saves and restores `opt->log_level` across `memset(opt, 0, sizeof(*opt))`, restoring default `log_level = 1` (`-q` -> `0`, `-v` -> `2`). Logs go to `stderr` only. |
| 8 | `e8667e2` | `input-proxy-receiver: make -v work as documented` | **`PASS`** | Changes `"mktn:v:p:qv"` -> `"mktn:qv"`. `-v` works as a boolean flag without consuming the next option; `-p` had no `case 'p':` handler previously and is unused across all Qubes repos; `--vendor` and `--product` remain intact. |
| 9 | `8cedc93` | `input-proxy-receiver: do not close the uinput fd twice` | **`PASS`** | Removes the duplicate `close(fd)` in `register_device()` so `main()` closes `fd` exactly once at `out:`. Zero FD leaks or `EBADF` double-closes in production builds. |

---

### 3. `qubes-core-admin-linux` (`main` `27643ac..a24f496` & `release4.3` `261db2e..943139b`)

*(Both branches carry identical patches on identical `dracut/modules.d/90qubes-pciback/qubes-pciback.sh`.)*

| # | `main` Commit | `release4.3` Commit | Subject | Verdict | Detailed Findings & Required Fix |
|---:|---|---|---|---|---|
| 1 | `ed3d10ba` | `00821d11` | `qubes-pciback: honour repeated rd.qubes.hide_pci and rd.qubes.dom0_usb` | **`FIX`** *(boot & USB regressions on bare options)* | **1. Boot halt regression on bare `rd.qubes.hide_pci`:** `dracut-getargs rd.qubes.hide_pci` outputs literal `"rd.qubes.hide_pci"` when given without `=`. Pre-patch (`getarg`), `rd.qubes.hide_pci` and `rd.qubes.hide_pci rd.qubes.hide_pci=03:00.0` booted cleanly (`died=no`, `03:00.0` hidden). Post-patch, `"rd.qubes.hide_pci"` enters `$HIDE_PCI` and triggers **`die` at line 65 (`died=yes`)**, halting dom0 boot (contradicting the commit message's claim that it is merely "reported as a bogus option").<br>**2. Dom0 USB keyboard lockout on bare `rd.qubes.dom0_usb`:** Pre-patch, `rd.qubes.hide_all_usb rd.qubes.dom0_usb rd.qubes.dom0_usb=00:14.0` kept `00:14.0` in dom0. Post-patch, `getargs` outputs `$'rd.qubes.dom0_usb\n00:14.0'`, triggering line 70 `dom0_usb=""` and binding `00:14.0` to `pciback`!<br>**Fix:** Strip/warn on bare `rd.qubes.hide_pci` / `rd.qubes.dom0_usb` lines from `getargs` (or use a helper reading `getargs` lines and ignoring/warning on bare key names) instead of injecting the literal option name into `$HIDE_PCI` / wiping all valid `dom0_usb` entries. |
| 2 | `a24f496` | `943139b` | `qubes-pciback: parse device IDs strictly and case-insensitively` | **`FIX`** *(`errexit` suppression + missing sysfs existence check + locale + `dom0_usb` wipe)* | **1. `( set -e ... ) || { ... die ... }` suppresses `set -e` across the entire loop:** In POSIX sh / Bash, `set -e` is ignored inside any subshell on the left of `||`. Any failed `unbind`, `new_slot`, or `bind` write on a non-final device in `$HIDE_PCI` (and even a failed `unbind` on the final device if `bind` were mocked!) is ignored.<br>**2. Non-existent direct `(S)BDF` silently ignored when not last:** `resolve_dev()` checks sysfs `secondary_bus_number` for bridge paths, but for direct `(S)BDF` (`00:1f.0`) it returns `0` (`0000:00:1f.0`) without checking `[ -e "/sys/bus/pci/devices/$segment:${dev//_/:}" ]`. With `rd.qubes.hide_pci=00:1f.0,03:00.0`, kernel `bind` fails with `-ENODEV` on `00:1f.0`, `set -e` ignores it, `03:00.0` succeeds, and dom0 boots without halting!<br>**3. Missing `LC_ALL=C`:** Under `LC_ALL=en_US.UTF-8` (copied into initramfs by dracut `10i18n`), `resolve_dev '00:1é.0'` returns `0` (`0000:00:1é.0`) because `[0-9a-f]` collates `é` inside `a-f`.<br>**4. `dom0_usb` inconsistency:** `rd.qubes.dom0_usb=00:14.0,00:14` skips `00:14` and keeps `00:14.0`, whereas `rd.qubes.dom0_usb=00:14.0,00:1g.0` wipes `dom0_usb=""` at line 70 and hides `00:14.0`; `rd.qubes.dom0_usb=00:14` sets `usb_in_dom0=true` even when 0 devices resolved.<br>**Fix:** Set `LC_ALL=C`; check `[ -e "/sys/bus/pci/devices/$BDF" ]` (or check `$BDF` existence in `resolve_dev`); add explicit `|| exit 1` on `unbind`, `new_slot`, and `bind` writes (or run the subshell outside `||` and test `$?`); and validate `dom0_usb` per comma-separated token, setting `usb_in_dom0=true` only when at least one valid entry resolves. |

---

## Verbatim Empirical Reproduction Traces (Run on `aws`)

### 1. `qubes-fwupd` `0014` (`_specify_updatevm()` regression) & `0020` (`cdn.fwupd.org` rejection)
Log: `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-fwupd-input-pciback/fwupd-and-input-repros.log`
```text
=== 1. fwupd _specify_updatevm() on cacher / my-vpn / anon-whonix (pre vs post) ===
[pre] updatevm='sys-firewall' -> ACCEPTED ('sys-firewall')
[pre] updatevm='cacher' -> ACCEPTED ('cacher')
[pre] updatevm='my-vpn' -> ACCEPTED ('my-vpn')
[pre] updatevm='anon-whonix' -> ACCEPTED ('anon-whonix')
[post] updatevm='sys-firewall' -> ACCEPTED ('sys-firewall')
[post] updatevm='cacher' -> REJECTED (Specifying updatevm failed)
[post] updatevm='my-vpn' -> REJECTED (Specifying updatevm failed)
[post] updatevm='anon-whonix' -> REJECTED (Specifying updatevm failed)
=== 2. fwupd --url=https://cdn.fwupd.org/downloads/firmware.xml.zst (from /etc/fwupd/remotes.d/lvfs.conf) ===
Metadata must be stored in the Linux Vendor Firmware Service (https://fwupd.org/)
Exiting...
[post] --url=https://cdn.fwupd.org/downloads/firmware.xml.zst -> SystemExit(1)
```

### 2. `qubes-app-linux-input-proxy` `0003` (`en_US.UTF-8` bypass), `0006` (`optind = 1` stale `__nextchar`), & fuzzer `fd = 1` close
Logs: `locale-and-optind-repros.log`, `fwupd-and-input-repros.log`
```text
=== 1. qubes-input-sender SERVICE_RPC regex under C.UTF-8 vs en_US.UTF-8 ===
LC_ALL=C            rc=1 out=[Invalid service name: $'qubes.InputMouse+caf\303\251']
LC_ALL=C.UTF-8      rc=1 out=[Invalid service name: qubes.InputMouse+café]
LC_ALL=en_US.UTF-8  rc=0 out=[Device /dev/input/event3 is already in dom0]

=== 2. parse_options() optind=1 after clustered invalid option (-xZ) ===
prog: invalid option -- 'x'
...
prog: invalid option -- 'Z'
...
Call 1 (-xZ): rc=-1 | Call 2 (--mouse) with optind=1: rc=-1 EV_REL=0

=== 4. input-proxy fuzzer fd=1 (stdout) close across iterations when caps_size > 0 ===
Before iter 1: fcntl(1, F_GETFD)=0
Iter 1: pipe returned p[0]=3 p[1]=4
After iter 1: fcntl(1, F_GETFD)=-1 (errno=0)
Iter 2: pipe returned p[0]=1 p[1]=3
After iter 2: fcntl(1, F_GETFD)=-1 (errno=0)
```

### 3. `qubes-core-admin-linux` (`qubes-pciback.sh`) bare-option regressions & `( set -e ... ) ||` `errexit` suppression
Log: `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-fwupd-input-pciback/pciback-edgecases.log`
```text
=== TESTING pre-main.sh ===
  [normal] cmd=[rd.qubes.hide_pci] -> died=no bind=[0000:00:1f.6]
  [normal] cmd=[rd.qubes.hide_pci rd.qubes.hide_pci=03:00.0] -> died=no bind=[0000:00:1f.60000:03:00.0]
  [normal] cmd=[rd.qubes.hide_all_usb rd.qubes.dom0_usb rd.qubes.dom0_usb=00:14.0] -> died=no bind=[0000:00:1f.6] (00:14.0 kept in dom0)
=== TESTING post-main.sh ===
  [normal] cmd=[rd.qubes.hide_pci] -> died=yes bind=[] err=[... Warning: Bogus rd.qubes.hide_pci option - fix your kernel command line! ]
  [normal] cmd=[rd.qubes.hide_pci rd.qubes.hide_pci=03:00.0] -> died=yes bind=[] err=[... Warning: Bogus rd.qubes.hide_pci option - fix your kernel command line! ]
  post-main cmd=[rd.qubes.hide_all_usb rd.qubes.dom0_usb rd.qubes.dom0_usb=00:14.0] -> died=no bind=[0000:00:14.0] err=[Warning: Bogus rd.qubes.dom0_usb option - fix your kernel command line! ]
  post-main cmd=[rd.qubes.hide_pci=00:1f.6,03:00.0] (where 00:1f.6 unbind fails with EISDIR) -> died=no bind=[0000:00:1f.60000:03:00.0] err=[... /sys/bus/pci/devices/0000:00:1f.6/driver/unbind: Is a directory ]
```
