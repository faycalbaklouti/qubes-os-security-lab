# Hostile Verification Review — Cluster K5 (Gemini Lane)

| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Attacker & preconditions | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| QSB04-TRUST | Y (`src/gpg-common.h:208-209@36bffc2`, `src/gpg-common.c:428-435@36bffc2`, `src/gpg-server.c:80-90@36bffc2`) | Y (`v2.0.87` / `qubes-gpg-split-2.0.87-1.fc44`, `src/gpg-common.h:206-207@920fbf0`) | Compromised client qube allowed by custom/Global-Config `qubes.Gpg` policy + active `zenity` grant; target key MUST already exist in vault `pubring.kbx` (`--import` is forbidden in `qubes.Gpg`, and GnuPG 2.4 skips `--trusted-key` on missing keys); another client must delegate `--verify`/trust checks to the same vault | Opt-in (`qubes-gpg-split` is pre-installed and used by Qubes Global Config, but `qubes.Gpg` policy is denied by default on 4.3) | HARNESS | SOUND-WITH-NIT (applies cleanly to `main` and `v2.0.87`, passes tests; commit message inaccurately claims `pgp`/`classic` remain allowed) | DOWNGRADE | LOW | Real backend `trustdb.gpg` mutation (QSB-084 class), but Advisory 04 falsely claims default `$anyvm` policy on 4.3 and omits that unimported attacker keys are skipped by GnuPG (`rc=2`) and remain `TRUST_UNDEFINED`. |
| QSB04-OOB | Y (`src/multiplex.c:90-92@36bffc2`) | Y (`v2.0.87` / `qubes-gpg-split-2.0.87-1.fc44`, `src/multiplex.c:90-92@920fbf0`) | Compromised client qube with `qubes.Gpg` access sending a split 8-byte `struct header` (`1..7` bytes on first `read`) over qrexec stdin | Opt-in (`qubes.Gpg` disabled by default on 4.3; shipped binary built with Fedora `_FORTIFY_SOURCE=3`) | HARNESS | SOUND (clean, minimal `read_all()` byte-pointer loop; passes ASan/UBSan split-header tests on `main` and `v2.0.87`) | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-fixing/`) | LOW | Fortified Fedora builds abort in `__read_chk` (`SIGABRT`) before writing 1 byte OOB, and even `-U_FORTIFY_SOURCE` writes at most +49 bytes past `untrusted_hdr` into padding/`buf[0..40]` in a `_Noreturn` frame (ephemeral per-request child DoS only). |
| QSB05-CLIPBOARD | Y (`gui-daemon/xside.c:920,1032,1357-1381,1409@9d1dc96`) | Y (`v4.3.18` / `qubes-gui-daemon-4.3.18-1.fc41`, `gui-daemon/xside.c:917,1018,1276-1300,1324@fcd3f89`) | Compromised qube `A` where user earlier pressed `Ctrl+Shift+C`; for non-dotted qube names (<24.8d X11 uptime), user must later copy in `B`, paste in `C` (`g_C->clipboard_xevent_time < T_A`), ignore `qui-clipboard` dom0 popup naming `A`, and press `Ctrl+Shift+V` again without copying | Y (`qubes-gui-daemon` runs for every GUI qube in dom0 by default) | HARNESS | NEEDS-SPLIT-AND-BACKPORT (`xside.c` logic is sound on `4.4.0` `main`, but patch bundles unrelated `F3`-`F8` across 13 files and fails `git apply` on 4.3 `v4.3.18`/`v4.3.19`) | DOWNGRADE | LOW | Genuine QSB-013 timestamp-guard bypass in `xside.c`, but `qui-clipboard` immediately raises an unspoofable dom0 notification naming the source qube, attacker lacks cross-VM timing visibility, normal setups require an unnatural second paste without copy, and proof is harness-only. |
| QSB05-LEAK | Y (`gui-daemon/xside.c:1345,1374-1381@9d1dc96`) | Y (`v4.3.18` / `qubes-gui-daemon-4.3.18-1.fc41`, `gui-daemon/xside.c:1264,1293-1300@fcd3f89`) | Compromised qube `A` in which user pressed `Ctrl+Shift+C` once, followed by any newer clipboard copy (`clipboard_file_xevent_time > T_A`), then repeated `MSG_CLIPBOARD_DATA` frames | Y (`qubes-gui-daemon` runs in dom0 by default) | HARNESS | NEEDS-SPLIT-AND-BACKPORT (fixes leak via single `out:` `free(untrusted_data)` + clearing `clipboard_requested`, but bundled with `F2`-`F8` and fails `git apply` on `v4.3.18`/`v4.3.19`) | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-fixing/`) | LOW | Leaking discarded 64 KB `untrusted_data` buffers in `qubes-guid` is strictly dom0/GUIVM memory exhaustion (DoS only), which both Qubes XSA/QSB policy and the repository QSB bar exclude. |

## Per-claim notes

### QSB04-TRUST
- **HEAD (`36bffc2`) & `v2.0.87` (`920fbf0`):** `src/gpg-common.h:208-209@36bffc2` (`206-207@920fbf0`) and `src/gpg-common.c:428-435@36bffc2` (`423-430@920fbf0`) allow `--trust-model` and `--trusted-key` unfiltered; `src/gpg-server.c:80-90@36bffc2` runs `gpg2` on writable `~/.gnupg` without `--no-auto-check-trustdb`:
  `opt_trust_model, opt_trusted_key,` (`src/gpg-common.h:208-209@36bffc2`)
  `remote_argv[1] = "--no-tty"; ... remote_argv[4] = "--batch";` (`src/gpg-server.c:81-87@36bffc2`)
- **Why downgraded (`MEDIUM` -> `LOW`):**
  1. `qubes.Gpg` is **denied by default** in Qubes 4.3 (`rpm_spec/gpg-split-dom0.spec.in:51-54` only installs `/etc/qubes-rpc/policy/qubes.Gpg` when `%if 0%{?fedora} <= 32`, refuting Advisory 04's default-policy claim), though Qubes Global Config (`qubes_config/global_config/global_config.py:429`) configures `qubes.Gpg` when enabled.
  2. `qubes.Gpg` forbids `--import`. Tested against GnuPG 2.4.4, passing `--trusted-key <keyid|fpr>` for a key **not already in the vault's `pubring.kbx`** fails (`no public key for trusted key - skipped`, `rc=2`) and leaves the key `TRUST_UNDEFINED` even if imported later (`test-trust-options.sh:37` masked this by pre-importing the key locally).
  3. Thus a client can only elevate keys **already imported into the vault** (or switch `trustdb.gpg` to `classic` / create `tofu.db`), affecting other clients only if they delegate `--verify` to that vault (Thunderbird >= 78 stores public keys locally in the mail qube).
- **Patch (`1c1abb1`):** Applies cleanly to `origin/main` and `v2.0.87`; passes `make -C src check`; kept models (`always`, `direct`, `auto`) and `--always-trust` do not alter `trustdb.gpg`. Minor nit: commit message says `pgp, classic` remain allowed while `src/gpg-common.c` rejects them.

### QSB04-OOB
- **HEAD (`36bffc2`) & `v2.0.87` (`920fbf0`):** `src/multiplex.c:90-92@36bffc2` (`90-92@920fbf0`) scales `(&untrusted_hdr)` (`struct header *`, 8 bytes) by `total_read_len`:
  `while (total_read_len < sizeof(untrusted_hdr)) {`
  `    read_len = read(fd_input, (&untrusted_hdr)+total_read_len, sizeof(struct header)-total_read_len);`
- **Exact offsets & binary behavior:** After a first short read of `k` bytes (`1 <= k <= 7`), the next `read` targets byte offset `8*k` for `8-k` bytes (`[8*k .. 7*k+7]`), reaching at most offset `56` (**49 bytes past** the 8-byte struct, not 56 bytes past its end).
- **Why moved out of QSB (`MOVE-OUT-OF-QSB` -> `advisories/02-outside-threat-model-worth-fixing/`, `LOW`):**
  1. Compiled with Fedora RPM flags (`-O2 -Wp,-D_FORTIFY_SOURCE=3 -fstack-protector-strong`, preserved by `CFLAGS+=` in `src/Makefile:1`), `process_in` emits `call __read_chk@plt` with dynamic object size `0` whenever `k >= 1`, deterministically aborting (`*** buffer overflow detected ***: terminated`, `SIGABRT`) **before** any OOB write occurs.
  2. Even compiled with `-U_FORTIFY_SOURCE`, disassembly places `untrusted_hdr` at `0x28(%rsp)` immediately below `char buf[4096]` (`0x38(%rsp)..0x1037(%rsp)`), keeps `fd_input`/`write_fds`/`write_fds_len` in `%ebx`/`%r15`/`%r14d`, places the canary at `0x1038(%rsp)`, and marks `process_in` `_Noreturn` (no `ret`), so `+8..+56` only touches dead padding and `buf[0..40]`.
  3. Aborting one ephemeral per-invocation `gpg-server` child is self-DoS only, outside Qubes QSB criteria.
- **Patch (`1c1abb1`):** `read_all()` byte-pointer helper in `src/multiplex.c` is clean, minimal, EINTR-safe, and passes ASan+UBSan (`k=1..7`).

### QSB05-CLIPBOARD
- **HEAD (`9d1dc96`) & `v4.3.18` (`fcd3f89`):** `gui-daemon/xside.c:1032,1357-1381,1409@9d1dc96` (`1018,1276-1300,1324@fcd3f89`):
  `metadata.xevent_timestamp = g->clipboard_xevent_time;` (`get_qubes_clipboard`, `xside.c:1032@9d1dc96` / `1018@fcd3f89`)
  `if (metadata.sent_size == 0) { free(untrusted_data); metadata.successful = true; clear_clipboard(&metadata); return; }` (`1363-1369@9d1dc96`)
  `if (clipboard_file_xevent_time - g->clipboard_xevent_time < (1UL<<31)) { inter_appviewer_lock(g, 0); ... return; }` (`1374-1380@9d1dc96`)
- **Mechanics & why downgraded (`MEDIUM` -> `LOW`):**
  1. `g->clipboard_requested` is cleared only on success (`1409@9d1dc96` / `1324@fcd3f89`). Empty/oversized replies call `clear_clipboard()` unlocked without checking timestamps (wiping newer copies, though writing `T_A` into `.metadata` still makes `T_A - T_A == 0 < 2^31` reject an immediate non-empty follow-up).
  2. Pasting into a qube `C` with `g_C->clipboard_xevent_time < T_A` (e.g. `0`) rewinds `.metadata` `xevent_timestamp`, allowing `A`'s late reply to overwrite the wiped clipboard; dotted VM names (`xside.c:920@9d1dc96`, valid per `qube-name.c:28`) or 32-bit X11 `Time` wrap on 64-bit `unsigned long` (`1374@9d1dc96`) also bypass the pre-paste check.
  3. However, dom0's default `qui-clipboard` tray applet (`qubes-desktop-linux-manager` `qui/clipboard.py:223-272`) immediately raises an unspoofable notification naming `A` (`Clipboard contents fetched from qube: '<A>'`), `A` has no cross-VM timing visibility (per QSB-013, *"largely theoretical"*), non-dotted qube names require a second `Ctrl+Shift+V` without copying on a single-use clipboard, and proof is `HARNESS`-only.
- **Patch (`8d1ecfd`):** `xside.c` logic is sound and passes 15/15 ASan/UBSan tests on `main`, **but fails `git apply --check` on Qubes 4.3.2 (`v4.3.18`/`v4.3.19`)** due to 4.4 image-clipboard hunks and is **non-minimal** (bundles unrelated `F3`-`F8` across 13 files).

### QSB05-LEAK
- **HEAD (`9d1dc96`) & `v4.3.18` (`fcd3f89`):** `gui-daemon/xside.c:1345,1374-1381@9d1dc96` (`1264,1293-1300@fcd3f89`):
  `untrusted_data = malloc(untrusted_data_sz);` (`xside.c:1345@9d1dc96` / `1264@fcd3f89`)
  `if (clipboard_file_xevent_time - g->clipboard_xevent_time < (1UL<<31)) { inter_appviewer_lock(g, 0); fprintf(...); return; }`
- **Why moved out of QSB (`MOVE-OUT-OF-QSB` -> `advisories/02-outside-threat-model-worth-fixing/`, `LOW`):**
  1. After one `Ctrl+Shift+C` in qube `A` and any newer copy (`clipboard_file_xevent_time > T_A`), `A` can send repeated `MSG_CLIPBOARD_DATA` frames (up to `g->clipboard_buffer_size`, 64 KB default): each discarded frame leaks `untrusted_data` in `A`'s dom0 `qubes-guid` process because `free(untrusted_data)` is omitted and `g->clipboard_requested` stays `1`.
  2. Impact is purely **availability / memory exhaustion (DoS)** in dom0/GUIVM (Advisory 05 itself notes *"This only affects availability. The review placed it outside the threat-model folder"*, yet left it under `01-in-qubes-threat-model-qsb/`). Both Qubes XSA/QSB policy and the repository QSB bar exclude DoS-only issues.
- **Patch (`8d1ecfd`):** Single `unlock:`/`out:` exit freeing `untrusted_data` and clearing `clipboard_requested` in `accept_clipboard_reply()` eliminates the leak (0 bytes leaked across 100 replies under LSan), but needs splitting from `F3`-`F8` and backporting to `v4.3.18`/`v4.3.19`.

## PoC recipes for the live lab

All procedures below are non-destructive QA verification checks using benign dummy fixtures (`test-gpg-client`, `test-gpg-vault`, dummy strings) to verify the defensive invariants before and after patching.

### 1. `QSB04-TRUST` (live QA verification of option filtering & `trustdb.gpg` invariant)
- **Dom0 setup:**
  1. Create temporary policy `/etc/qubes/policy.d/30-test-k5-gpg.policy` containing `qubes.Gpg * personal vault allow` (remove after test).
  2. In `vault`, generate two benign test keys in an isolated test homedir or default keyring (`VaultTest` and imported public-only `ThirdPartyTest` `<KEYID>`), sign a benign text file `benign.txt.asc` with `ThirdPartyTest`, and set `QUBES_GPG_AUTOACCEPT=300` (approving the initial `zenity` prompt once).
- **In-qube commands (`personal`):**
  1. Baseline check: `QUBES_GPG_DOMAIN=vault qubes-gpg-client --status-fd 1 --verify < benign.txt.asc` -> observe `[GNUPG:] TRUST_UNDEFINED`.
  2. Option filter test: `QUBES_GPG_DOMAIN=vault qubes-gpg-client --trusted-key <KEYID> -k` and `QUBES_GPG_DOMAIN=vault qubes-gpg-client --trust-model classic -k`.
  3. Post-call check (simulating a second client or subsequent call without trust flags): `QUBES_GPG_DOMAIN=vault qubes-gpg-client --status-fd 1 --verify < benign.txt.asc`.
  4. Unimported-key negative control: generate a separate key `UnimportedTest` `<KEYID2>` only in `personal` (never imported into `vault`) and run `QUBES_GPG_DOMAIN=vault qubes-gpg-client --trusted-key <KEYID2> -k`; confirms `rc=2` (`no public key for trusted key - skipped`).
- **Binary observable before vs after fix:**
  - **Before fix (`qubes-gpg-split-2.0.87-1.fc44`):** Step 2 exits `0`; Step 3 outputs `[GNUPG:] TRUST_ULTIMATE` (and `classic` trust model persists in `vault:~/.gnupg/trustdb.gpg`).
  - **After fix (`qubes-app-linux-split-gpg.patch`):** Step 2 exits `1` with `Forbidden option: --trusted-key` / `Forbidden --trust-model value: classic`; Step 3 remains `[GNUPG:] TRUST_UNDEFINED`.

### 2. `QSB04-OOB` (live QA verification of split-header handling on fortified Fedora binary)
- **Dom0 / `vault` setup:** Same temporary `30-test-k5-gpg.policy` rule (`qubes.Gpg * personal vault allow`). Monitor `journalctl -f` / `coredumpctl` inside `vault`.
- **In-qube command (`personal`):** Invoke `qrexec-client-vm vault qubes.Gpg` from a benign framing test harness that writes a valid 1028-byte `command_hdr` (`len=3`, `"--version\0"` or `"-k\0"`), flushes a 4-byte partial `struct header` (`\x00\x00\x00\x00`) followed after 50 ms by the remaining 4 bytes (`\x00\x00\x00\x00`, representing clean stdin EOF).
- **Binary observable before vs after fix:**
  - **Before fix (`qubes-gpg-split-2.0.87-1.fc44`):** `gpg-server` in `vault` aborts immediately in glibc `__read_chk` (`*** buffer overflow detected ***: terminated`, `SIGABRT` / exit `134`) with zero OOB bytes written.
  - **After fix (`qubes-app-linux-split-gpg.patch`):** `read_all()` reassembles the 8-byte header cleanly and `gpg-server` exits `0` after normal `-k` output.

### 3. `QSB05-CLIPBOARD` & `QSB05-LEAK` (live QA verification of dom0 clipboard state & `qubes-guid` RSS)
- **Dom0 setup:** Start two test AppVMs (`personal` and `vault`, plus a third consumer AppVM or `personal`/`vault` pair where target qube has `clipboard_xevent_time == 0`). Record `PID_PERSONAL=$(pgrep -f "qubes-guid.*personal")` and `VmRSS` in `/proc/$PID_PERSONAL/status`.
- **Step-by-step benign state test:**
  1. Temporarily stop `qubes-gui-agent` clipboard reply in `personal` (or run a benign X11 selection owner / paused agent in `personal`) and press `Ctrl+Shift+C` on `personal`'s focused window (`g_personal->clipboard_requested = 1` at `T_1`).
  2. Copy benign string `"BENIGN_VAULT"` in `vault` (`Ctrl+Shift+C` at `T_2 > T_1`) and verify `/var/run/qubes/qubes-clipboard.bin.source` equals `vault`.
  3. For `QSB05-LEAK`: have `personal` send 200 benign 64 KB `MSG_CLIPBOARD_DATA` frames while `vault`'s copy is active (`T_2 > T_1`), then inspect `VmRSS` in `/proc/$PID_PERSONAL/status`.
  4. For `QSB05-CLIPBOARD`: paste `"BENIGN_VAULT"` (`Ctrl+Shift+V` at `T_3`) into a fresh third AppVM (never copied since boot, so `.metadata` `xevent_timestamp` becomes `0`), then let `personal` deliver one delayed benign reply `"BENIGN_LATE"` and inspect `/var/run/qubes/qubes-clipboard.bin` and `.source` (alongside the dom0 `qui-clipboard` notification).
- **Binary observable before vs after fix (requires backporting `xside.c`/`xside.h` hunks to `v4.3.18`):**
  - **Before fix (`qubes-gui-daemon-4.3.18-1.fc41`):** Step 3 increases `qubes-guid` `VmRSS` by ~12.8 MB (`200 * 64 KB`) and keeps `clipboard_requested == 1`; Step 4 writes `"BENIGN_LATE"` to `/var/run/qubes/qubes-clipboard.bin` with `.source = personal` (while `qui-clipboard` displays a dom0 notification naming `personal`).
  - **After fix (backported `accept_clipboard_reply` + `paste_time`):** Step 3 rejects frames 2..200 with `"received clipboard data when not requested"` and ~0 KB `VmRSS` growth; Step 4 discards `"BENIGN_LATE"` (`>30s` timeout or `clipboard_changed_since` against `T_3`), leaving `/var/run/qubes/qubes-clipboard.bin` empty (`0` bytes) and `.source` empty.

## New issues noticed

1. **PROVEN (`patches/qubes-gui-daemon.patch` vs Qubes 4.3.2 `v4.3.18`/`v4.3.19`):** `qubes-gui-daemon.patch` (`8d1ecfd`) targets `origin/main` (`4.4.0`, `9d1dc96`) and **fails `git apply --check`** on both `v4.3.18` (`fcd3f89`, installed in Qubes 4.3.2 dom0) and `v4.3.19` (`fce56ba`) at `gui-daemon/xside.c:1106` and `gui-daemon/xside.h:26` because image clipboard support (`MSG_CLIPBOARD_DATA_IMAGE`) is 4.4-only. It also bundles six unrelated fixes (`F3`-`F8`) into one commit.
2. **PROVEN (`patches/qubes-app-linux-split-gpg.patch` commit message mismatch):** Commit `1c1abb1`'s commit message states *"restrict --trust-model to always, pgp, classic, direct and auto"*, contradicting its own `src/gpg-common.c` code hunk and `test-trust-options.sh`, which forbid `pgp` and `classic` and allow only `always`, `direct`, and `auto`.
3. **PROVEN (Advisory 04 inaccurate Qubes 4.3 policy claim):** Advisory 04 states that `qubes-gpg-split-dom0` ships `$anyvm $anyvm ask` in `/etc/qubes-rpc/policy/qubes.Gpg` by default; `rpm_spec/gpg-split-dom0.spec.in:51-54` gates that file on `%if 0%{?fedora} <= 32` (and dom0 inventory shows `qubes-gpg-split-dom0-2.0.87-1.fc41.noarch`, not `2.0.86-1.fc41`, with no `qubes.Gpg` rule in `/etc/qubes/policy.d/`).
4. **UNVERIFIED (`qubes-gui-daemon` `gui-daemon/xside.c:1235-1262@9d1dc96`, `1154-1181@fcd3f89`):** In `fetch_qubes_clipboard_using_qrexec()` (used when `qrexec_clipboard` is enabled for Windows/non-X11 HVMs, untouched by `qubes-gui-daemon.patch`), `qubes-guid` acquires `inter_appviewer_lock(g, 1)` *before* synchronously `waitpid()`-ing on `qubes.ClipboardCopy` and truncating `QUBES_CLIPBOARD_FILENAME` without checking `clipboard_changed_since()`; a hanging HVM clipboard agent could block global clipboard operations across all qubes until `default_qrexec_timeout` (60s).
5. **UNVERIFIED (`qubes-app-linux-split-gpg` `src/gpg-common.c:209-215@36bffc2`):** In `validate_utf8_char()`, `case 0xF4:` sets `tails_count = 2` without setting `total_size = 4` (`total_size` stays `0`), causing `sanitize_string_from_vm()` (`line 239`: `if (utf8_ret > 0)`) to reject valid 4-byte UTF-8 codepoints starting with `0xF4` (`U+100000`..`U+10FFFF`) as non-UTF-8 (benign fail-closed bug).

VERDICT_FILE_COMPLETE
