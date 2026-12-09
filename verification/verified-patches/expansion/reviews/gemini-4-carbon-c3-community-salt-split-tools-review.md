# Independent Round-3 Sign-Off Review — Community Lane C3 (`lane-c3-round3`)

- **Reviewer:** `gemini/gemini-4-carbon` (independent opposite-family Round-3 adversarial verifier)
- **Date:** 2026-12-09 (UTC)
- **Reviewed Deliverable Directory:** `/srv/qubes-lab/runs/expansion-20261209/lane-c3-round3/` (`SUMMARY.md`, `coverage.md`, `SHA256SUMS.txt`, `patches/SHA256SUMS.txt`, `patches/*.patch`, `tests/*`, `logs/*`, `repos/*`)
- **Cross-Checked Round-2 Baseline Reviews:**
  - `/srv/qubes-lab/runs/expansion-20261209/verify-fable-c3-r2/review.md` (including `fixups/Rudd-O__qubes-pass.r2-fixup.diff` and `fixups/ben-grande__qusal.r2-optional-awk-portability.diff`)
  - `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-c3-r2/review.md`
- **Isolated Verification Workspace:** `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-c3-r3/` (`logs/00-*.log` .. `logs/03-*.log`, `tests/00_*.py` .. `tests/03_*.py`; `/srv/qubes-lab/community-repos/`, `/srv/qubes-lab/repos/`, `/srv/qubes-lab/tracker/`, `dom0`, and all Round-1/Round-2 directories untouched; all clones created exclusively with `git clone --no-hardlinks` and `PYTHONDONTWRITEBYTECODE=1`)
- **Final Round-3 Sign-Off Verdict:** **`12 / 12 PASS` (`SUMMARY.md` `PASS`, `coverage.md` `PASS`, `patches/SHA256SUMS.txt` `PASS`, `0` QSBs, `12 / 12` in `02-outside-threat-model-worth-fixing/`, `2 / 2` `CLEAN` repositories confirmed)**

---

## 1. Round-3 `12 / 12` Sign-Off Ledger

| # | Patch (`patches/<slug>.patch`) | Base `origin/HEAD` | Post-`git am` Tree | SHA-256 (`patches/SHA256SUMS.txt`) | R2 -> R3 Status | `git am --whitespace=error` | Round-3 Verification Evidence | Round-3 Verdict |
|---:|---|---|---|---|---|---|---|---|
| 1 | `Rudd-O__qubes-shared-folders.patch` | `0a2fd6075a7d` | `d6edce211e41` | `1d5d99ae38adeda3...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, fresh `--no-hardlinks` `git am` confirmed; overlapping-grant rename limitation, pre-existing symlink-path note, & `p9 0.3.3` packaging note verified in `SUMMARY.md` | **`PASS`** |
| 2 | `unman__shaker.patch` | `963a99253982` | `8379467bfbf3` | `c141e011bc12af98...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, fresh `--no-hardlinks` `git am` confirmed; GitHub CLI key fingerprint (`7F38BBB59D064DBCB3D84D725612B36462313325`), keyring URL, `NOKEY`-first wording, & `project.git` new-functionality note verified in `SUMMARY.md` | **`PASS`** |
| 3 | `ben-grande__qusal.patch` | `ec65bd82b626` | `7adb14225258` | `15fc0e5574d94fa9...` | **Updated (R3, `+10/-10`)** | Clean (`1` commit, `0` mode flips) | **55-vector IPv4 & RFC-4291 IPv6 matrix:** R2 failed on Debian 12 `mawk 1.3.4 20200120` (`36/55`) and Ubuntu `mawk 1.3.4 20240123` (`52/55`, 3-digit IPv4 bug) -> **R3 `55/55` (`100%` identical) across `gawk 5.2.1`, Debian 12 `mawk`, Ubuntu `mawk`, & `busybox awk` (`v1.35.0` & `v1.36.1`)**; `16/16` `qvm-wireguard` endpoint cases & `6/6` `50-sys-wireguard-var` `dnat.nft` + isolated `unshare -n` double `nft -f` checks byte-identical across all 3 `awk` families | **`PASS`** |
| 4 | `Rudd-O__ansible-qubes.patch` | `0134e170a5c7` | `389278774cfd` | `48592a3e87d7a90e...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, fresh `--no-hardlinks` `git am` confirmed; regenerated `logs/Rudd-O__ansible-qubes.{pre,post}.log` (`5` failed + `1` passed -> `6/6` passed) verified | **`PASS`** |
| 5 | `Rudd-O__git-remote-qubes.patch` | `57a877f462e2` | `d9eddc4e2bb4` | `0a797f7618f6c192...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 6 | `3hhh__qcrypt.patch` | `149df8b327e2` | `8512f5920780` | `b91f7efcdbf8d623...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 7 | `kushaldas__qubes_ansible.patch` | `9fdbedde7b5b` | `28e28000506f` | `66af9d1fcece7832...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 8 | `raffaeleflorio__qubes-url-redirector.patch` | `f2d953621378` | `039b708bc450` | `b3fefa9e9db109ea...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, fresh `--no-hardlinks` `git am` confirmed; `url=data:...` redirect vs missing-`url=` `null` wording & non-`uuid:` target scope verified in `SUMMARY.md` | **`PASS`** |
| 9 | `nil0x42__qubes-screenshooter.patch` | `8ac06ad8e06a` | `1dd49b5a8c7a` | `e8c8580a0f7d568a...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 10 | `Rudd-O__qubes-pass.patch` | `528bff5e61d9` | `2c8b214d0f56` | `20e3d303d3b92653...` | **Updated (R3, `+3/-3`)** | Clean (`1` commit, `0` mode flips) | **Real `pass` 1.7.4 + `gpg` (2.2.40 in Debian 12 & 2.4.4 on host) under `LC_ALL=C` & `LC_ALL=C.UTF-8`:** `José <jose@example.invalid>` & `山田太郎` (`r2` `rc=2` in `C` -> `r3` `rc=0` round-trip), existing `Gmail [work]`, `foo*bar`, `what?`, `dir/`, trailing-`/` `mv`/`cp` (`r2` `rc=2` -> `r3` `rc=0` on non-git & `pass git init` stores), while `4` CWD-glob traps (`*`, `?`, `[W]ork`, `W*` with matching CWD & store decoys -> `rc=8`, `0` leaks), `21` traversal/hidden/dash/control paths (`..`, `.git`, `.gpg-id`, `.extensions`, `-c`, `//`), & `5` `init -p` traps remain blocked (`rc=2`) | **`PASS`** |
| 11 | `codewhitesec__qubes-keepass.patch` | `cd22a3850988` | `10c84e238146` | `4b31cec8f7eea80e...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, fresh `--no-hardlinks` `git am` confirmed; `"adds Xfce (xfwm4) 2-cardinal _NET_ACTIVE_WINDOW support alongside i3"` wording verified in `SUMMARY.md` | **`PASS`** |
| 12 | `unman__qubes-sync.patch` | `2a439e0c2c9e` | `9d7b946c87bc` | `d24035b736cd9960...` | Byte-identical (`cmp -s`) | Clean (`1` commit, `0` mode flips) | Unanimous R2 dual-`PASS`; `cmp -s` byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |

---

## 2. Manifest Integrity, Live Upstream Freshness, Byte-Identity & Header Hygiene (`logs/00-*.log`, `logs/01-*.log`)

1. **Live GitHub `origin/HEAD` Freshness (`logs/00-upstream-freshness.log`):** Live `git ls-remote <url> HEAD` on `2026-12-09` confirmed all `14 / 14` repositories (`12` patched + `2` `CLEAN`) match the upstream default-branch `HEAD` SHAs recorded in `coverage.md`.
2. **Strict Checksum Manifests (`logs/01-mechanical-and-byte-identity.log`):**
   - `sha256sum -c --strict lane-c3-round3/patches/SHA256SUMS.txt`: **`12 / 12 OK`**.
   - `sha256sum -c --strict lane-c3-round3/SHA256SUMS.txt`: **`ALL OK`** (`SUMMARY.md`, `coverage.md`, 12 patches, 16 logs, and 17 test/fixture files).
3. **`cmp -s` Byte-Identity of the 10 Unanimous Round-2 Dual-`PASS` Patches:** **`10 / 10 PASS`** (`cmp -s` against `lane-c3-round2/patches/` returned `rc=0` for `Rudd-O__qubes-shared-folders.patch`, `unman__shaker.patch`, `Rudd-O__ansible-qubes.patch`, `Rudd-O__git-remote-qubes.patch`, `nil0x42__qubes-screenshooter.patch`, `codewhitesec__qubes-keepass.patch`, `raffaeleflorio__qubes-url-redirector.patch`, `kushaldas__qubes_ansible.patch`, `unman__qubes-sync.patch`, and `3hhh__qcrypt.patch`).
4. **Commit Metadata, File Modes, & Fresh `--no-hardlinks` `git am --whitespace=error` (`12 / 12 PASS`):**
   - Every patch applies cleanly (`rc=0`) onto a fresh `git clone --no-hardlinks` clone (`0` hard-linked `.git/objects` files) with `1` commit, empty `git diff --check`, `Author: faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, and **exactly one** trailer (`Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`).
   - **Zero file-mode flips (`0 / 58` changed files):** `git diff --summary HEAD~1 HEAD` is empty and old mode equals new mode on every touched file across all 12 patches.
   - **Exact R2 -> R3 tree interdiffs confirmed:** `Rudd-O__qubes-pass` (`bf62fe56fa0c -> 2c8b214d0f56`, `+3/-3` matching `verify-fable-c3-r2/fixups/Rudd-O__qubes-pass.r2-fixup.diff`) and `ben-grande__qusal` (`3be0bcb4a483 -> 7adb14225258`, `+10/-10` matching `verify-fable-c3-r2/fixups/ben-grande__qusal.r2-optional-awk-portability.diff`).
5. **Read-Only Isolation & Artifact Hygiene:** `sha256sum -c --strict` confirmed `lane-c3-round2/patches/SHA256SUMS.txt` (`12 / 12`) and `verify-fable-c3-r2/fixups/SHA256SUMS.txt` (`2 / 2`) remain untouched; `/srv/qubes-lab/community-repos/`, `/srv/qubes-lab/repos/`, `/srv/qubes-lab/tracker/`, and `dom0` were never modified; `0` `.pyc`, `0` `__pycache__`, `0` `.pytest_cache`, and `0` Cargo `target/` directories exist anywhere in `lane-c3-round3/` or `verify-carbon-c3-r3/`; and zero cloud IP addresses, instance identifiers, or secrets appear anywhere.

---

## 3. Independent Adversarial Verification of the 2 Updated Round-3 Patches

### 3.1 `Rudd-O__qubes-pass.patch` — Verdict: **`PASS`** (`logs/02-qubes-pass-r3-real-pass-gpg.log`)

- **Code & Source Audit (`etc/qubes-rpc/ruddo.PassManage`, `etc/qubes-rpc/ruddo.PassRead`, and `/usr/bin/pass`):**
  - Round 3 removes the redundant `[[ "$e" == */ ]]` and `[[ "$e" == *[*?\[]* ]]` checks from `validate_entry()` and `[[ "$k" != *[[:alnum:]]* ]]` from `validate_gpg_id()`, while keeping `local -; set -f; IFS='/' read -r -a segs <<< "$e"` and double-quoted `"$entry"` / `--` everywhere.
  - Because `IFS='/'` is a non-whitespace delimiter in `bash`, `read -r -a segs <<< "archive/"` produces `segs=("archive")` (allowing single trailing-slash directory targets used by `pass show dir/` and `pass mv web/site archive/`), whereas `"dir//nested"` and `"dir//"` produce an empty segment `""` and are still rejected (`exit 2`) by `[ -z "$seg" ]`, `"/"` is still rejected by `[[ "$e" == /* ]]`, and `..` / `.git` / `.gpg-id` / `.extensions` / `.hidden` are still rejected by `[[ "$seg" == .* ]]`.
  - Auditing upstream `/usr/bin/pass` (`cmd_show`, `cmd_insert`, `cmd_delete`, `cmd_copy_move`) confirmed that `pass` double-quotes `"$passfile"`, `"$old_path"`, and `"$new_path"` and checks `[[ -e $passfile ]]` (which does not glob inside `[[ ... ]]`), so passing literal `*`, `?`, or `[` to `pass` never expands against either the service CWD or sibling `.gpg` entries in `~/.password-store`.
- **Real `pass` 1.7.4 + Real `gpg` (`2.2.40` in rootless `--network=none` Debian 12 container AND `2.4.4` on host) Matrix across `pre`, `r2`, and `r3` under `LC_ALL=C` and `LC_ALL=C.UTF-8`:**
  1. **Non-ASCII GPG UIDs (`José <jose@example.invalid>` and pure-non-ASCII `山田太郎`, tuple = `(init_rc, gpg_id_exact, encrypt_decrypt_roundtrip)`):**
     ```text
     locale=C       uid=Latin-UTF8         -> pre=(0, True, True) r2=(0, True, True)   r3=(0, True, True)
     locale=C       uid=Pure-NonASCII-CJK  -> pre=(0, True, True) r2=(2, False, False) r3=(0, True, True)
     locale=C.UTF-8 uid=Latin-UTF8         -> pre=(0, True, True) r2=(0, True, True)   r3=(0, True, True)
     locale=C.UTF-8 uid=Pure-NonASCII-CJK  -> pre=(0, True, True) r2=(0, True, True)   r3=(0, True, True)
     ```
     *(Technical observation: under `LC_ALL=C`, GnuPG itself treats `-r` recipient strings as US-ASCII/Latin-1 unless `utf8-strings` is set in `gpg.conf` or `LC_ALL=C.UTF-8` is active; `ruddo.PassManage` and `ruddo.PassRead` preserve the raw UTF-8 bytes cleanly in both locales.)*
  2. **Pre-existing stores (`git=False` AND `pass git init` `git=True`) holding `Gmail [work]`, `foo*bar` (plus sibling `fooXbar`), `what?` (plus sibling `what1`), `dir/nested`, and `web/site`:**
     ```text
     locale=C       git=False [r2 ]: bracket=2 star=2 qmark=2 dir/=2 mv_dir/=2->8 cp_dir/=2->2 rm_star=2(sib=True) rm_br=2
     locale=C       git=False [r3 ]: bracket=0 star=0 qmark=0 dir/=0 mv_dir/=0->0 cp_dir/=0->0 rm_star=0(sib=True) rm_br=0
     locale=C       git=True  [r3 ]: bracket=0 star=0 qmark=0 dir/=0 mv_dir/=0->0 cp_dir/=0->0 rm_star=0(sib=True) rm_br=0
     locale=C.UTF-8 git=False [r3 ]: bracket=0 star=0 qmark=0 dir/=0 mv_dir/=0->0 cp_dir/=0->0 rm_star=0(sib=True) rm_br=0
     locale=C.UTF-8 git=True  [r3 ]: bracket=0 star=0 qmark=0 dir/=0 mv_dir/=0->0 cp_dir/=0->0 rm_star=0(sib=True) rm_br=0
     ```
  3. **Hostile CWD-Glob Traps, Traversal, Hidden Files, Leading `-`, & Option Injection on `r3` (`LC_ALL=C` and `LC_ALL=C.UTF-8`):**
     - **Matching-filename CWD-glob trap:** With `Work.gpg` and `X.gpg` present in `~/.password-store` **and** decoy files `Work` and `X` placed in the RPC service's CWD, `get` and `rm` on `"*"`, `"?"`, `"[W]ork"`, and `"W*"` returned `rc=8` (`* is not in the password store.`), leaking **`0` bytes** and leaving `Work.gpg` and `X.gpg` intact.
     - **`21 / 21` hostile entry paths blocked (`rc=2` across `get`, `insert`, and `rm`):** `""`, `"/etc/passwd"`, `".."`, `"../outside"`, `"dir/.."`, `"dir/../../outside"`, `".git"`, `".git/config"`, `"dir/.git"`, `".gpg-id"`, `"dir/.gpg-id"`, `".extensions/evil.bash"`, `".hidden/secret"`, `"-c"`, `"--clip"`, `"-rf"`, `"dir//nested"`, `"dir//"`, `"foo\nbar"`, `"foo\rbar"`, `"foo\tbar"`.
     - **`5 / 5` unsafe `init` payloads blocked (`rc=2`, `.password-store` not created):** `init -p ../../outside ...`, `init --help`, `init ""`, `init "José\nEvil"`, and `init` with 0 keys.
     - **Error propagation & `qvm-pass` client checks:** Corrupted `corrupt.gpg` returned `rc=0` on `pre` -> **`rc=2` on `r3`**; `PASSWORD_STORE_CLIP_TIME="10; id"` exited `rc=1` before reaching `clip()`; `qvm-pass` accepted `debian-12.1`, `@default`, `$default`, `@dispvm`, `@dispvm:vault-dvm`, `uuid:...` and rejected `-evil`, `--opt`, `work\n`, `work;id`, `.hidden`.

### 3.2 `ben-grande__qusal.patch` — Verdict: **`PASS`** (`logs/03-qusal-r3-awk-portability.log`)

- **Code Audit (`salt/sys-wireguard/files/admin/bin/qvm-wireguard` and `salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var`):**
  - Confirmed `is_valid_ip()` is byte-identical across both files and replaces all `{1,3}` and `{1,4}` interval repetitions with POSIX ERE `+` combined with explicit `length(...) > 3` (IPv4 octets) and `length(...) > 4` (IPv6 hextets).
  - Edge cases verified in code and execution: leading/trailing single colons with or without `::` (`:1:2:3:4:5:6:7`, `1:2:3:4:5:6:7:`, `:1::2`, `1::2:`) produce an empty array element `""` that fails `/^[0-9a-fA-F]+$/`; multiple `::` (`2001::db8::1`, `::1::`) produce `n > 2` in `split(s, halves, "::")`; `:::` / `::::` fail `index(s, ":::") > 0`; `nl + nr >= 8` rejects overlong compressed addresses (`1:2:3:4::5:6:7:8`); and bare `::` (`nl = 0, nr = 0`) returns `6`.
- **55-Vector IPv4 & RFC-4291 IPv6 Matrix Across `gawk`, Debian 12 `mawk`, Ubuntu `mawk`, and `busybox awk`:**
  - Tested across **6 `awk` runtimes**: Debian 12 container (`GNU Awk 5.2.1`, `mawk 1.3.4 20200120`, `BusyBox v1.35.0`) and Ubuntu 24.04 host (`GNU Awk 5.2.1`, `mawk 1.3.4 20240123`, `BusyBox v1.36.1`).
  - Notably, **even newer `mawk 1.3.4 20240123` had a nested-interval bug on `r2`** (`52/55`: `^([0-9]{1,3}\.){3}[0-9]{1,3}$` falsely rejected valid 3-digit-first-octet IPv4 addresses `192.168.1.254`, `203.0.113.9`, and `255.255.255.255`), while Debian 12's `mawk 1.3.4 20200120` scored `36/55` (rejecting all 19 valid addresses other than `::`). **Round 3 fixes both `mawk` versions completely (`55/55` across all 6 runtimes):**
    ```text
    Expected (55):   4444444---------------6666666666666--------------------
    --- Debian 12 (gawk 5.2.1 / mawk 1.3.4-20200120 / BusyBox v1.35.0) ---
    [r2] gawk        : 4444444---------------6666666666666--------------------  -> EXACT-MATCH (55/55)
    [r2] mawk        : ----------------------6--------------------------------  -> MISMATCH (36/55)
    [r2] busybox-awk : 4444444---------------6666666666666--------------------  -> EXACT-MATCH (55/55)
    [r3] gawk        : 4444444---------------6666666666666--------------------  -> EXACT-MATCH (55/55)
    [r3] mawk        : 4444444---------------6666666666666--------------------  -> EXACT-MATCH (55/55)
    [r3] busybox-awk : 4444444---------------6666666666666--------------------  -> EXACT-MATCH (55/55)
    --- Host (gawk 5.2.1 / mawk 1.3.4-20240123 / BusyBox v1.36.1) ---
    [r2] mawk        : 4444------------------6666666666666--------------------  -> MISMATCH (52/55)
    [r3] gawk        : 4444444---------------6666666666666--------------------  -> EXACT-MATCH (55/55)
    [r3] mawk        : 4444444---------------6666666666666--------------------  -> EXACT-MATCH (55/55)
    [r3] busybox-awk : 4444444---------------6666666666666--------------------  -> EXACT-MATCH (55/55)
    ```
  - Embedded-newline and metacharacter inputs (`""`, `"1.2.3.4\n5.6.7.8"`, `"2001:db8::1\nevil"`, `"1.2.3.4; nft flush ruleset"`, `"example.com"`) were all rejected across `gawk`, `mawk`, and `busybox awk`.
- **16 End-to-End `qvm-wireguard` Endpoint Cases & 6 `50-sys-wireguard-var` Firewall Generation Cases:**
  - All `16 / 16` `qvm-wireguard` endpoint configurations (`203.0.113.9:51820`, `Endpoint=198.51.100.7:443 # comment`, `#Endpoint = ...` above real line, multi-`[Peer]` first-endpoint selection, `[2001:db8::1]:51820`, `[2001:db8::]:51820 # trailing ::`, `[::1]:65535`, full 8-group IPv6, and 8 invalid CIDR/IP/port/hostname cases) produced **`100%` identical exit codes and `qvm-firewall` arguments** across `gawk`, `mawk` (`20200120` & `20240123`), and `busybox awk`.
  - All `6 / 6` `50-sys-wireguard-var` DNS configurations (`dual_v4_v6`, `multi_line_search`, `v4_only_comment`, `no_dns_full_drop`, `invalid_only_drop`, `mixed_bad_then_ok`) produced **byte-for-byte identical `dnat.nft` files** across `gawk`, `mawk`, and `busybox awk`, and passed isolated `unshare -n` double atomic `nft -f` reloads with `55-sys-wireguard-tunnel` and `60-sys-wireguard-nat`.

---

## 4. `SUMMARY.md` & `coverage.md` Round-3 Audit — Verdict: **`PASS`**

All 11 corrections requested in `verify-fable-c3-r2/review.md` §6.4 were verified in `lane-c3-round3/SUMMARY.md` and `lane-c3-round3/coverage.md`:

1. **Exact lane test counts & regenerated logs (§6.4.1):** `SUMMARY.md` accurately reports **`64` per-repository tests (`58` failed + `6` passed on upstream `HEAD` -> `64 / 64` passed post-fix)**, notes that `2` of the `58` upstream failures are defense-in-depth regression checks for withdrawn sub-claims, separates the `12 / 12` post-fix-only real-binary suite (`logs/adversarial_round3.post.log`), and all logs were freshly generated after the final test edits.
2. **Evidence Tiers & "How It Was Proven" attribution (§6.4.2, §6.4.3):** Both the Evidence Tiers table and all 12 rows of the Ranked Findings table explicitly separate what runs in `lane-c3-round3/{tests,logs}/` from the before-and-after real-tool traces in `../verify-fable-c3-r2/logs/` and `../verify-carbon-c3-r3/logs/` (including clarifying Row 1's two-line `dom0` smoke test failure mode vs the real-`qfsd` and VM kernel-`9p` traces).
3. **Row 1 (`Rudd-O__qubes-shared-folders`, §6.4.4):** Accurately states `"a path through that symlink"` for an **already-existing** symlink (`qfsd` refuses symlink creation over 9P with `EACCES`, and requesting the symlink itself exports nothing under `p9 0.3.3`), documents the remaining open **two-overlapping-grants** symlink-rename case as an upstream design choice, and explains that `p9 0.3.3` is not on `crates.io` (`0.3.2` + 4 patches from `Rudd-O/p9-fedora-packaging`).
4. **Row 10 (`Rudd-O__qubes-pass`, §6.4.5):** Reflects the `+3/-3` fixup, removes the misleading upstream-globbing phrasing, and accurately lists both preserved inputs (`*`, `?`, `[`, trailing `/`, non-ASCII UIDs in `C`/`C.UTF-8`) and rejected inputs (`..`, dot-prefixed segments, leading `-`, `//`, control characters).
5. **Row 2 (`unman__shaker`, §6.4.6):** Leads with `NOKEY` (`5612B36462313325`) ahead of old-key expiry, prints the full pinned fingerprint `7F38BBB59D064DBCB3D84D725612B36462313325` and `https://cli.github.com/packages/githubcli-archive-keyring.asc`, and notes `project.git` as new functionality.
6. **Row 3 (`ben-grande__qusal`, §6.4.7):** Documents portable `gawk`/`mawk`/`busybox awk` validation, invalid-only `DNS =` blocking all forwarding (`ip drop; ip6 drop`), and multi-`[Peer]` first-`Endpoint` behavior.
7. **Row 11 (`codewhitesec__qubes-keepass`, §6.4.8), Row 8 (`raffaeleflorio__qubes-url-redirector`, §6.4.9), Top-of-file `qrexec` target scope (§6.4.10), & Test prerequisites/relative paths (§6.4.11):** All verified accurate, with `0` QSBs, all `12` patched repositories in `02-outside-threat-model-worth-fixing/`, and the model-only `03` cross-reference excluding `qusal` `sys-wireguard` and `shaker` `enX0`.
