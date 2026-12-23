# QUBES-HARNESS-VAR25-28 Results

Host: Linux x64 (`gcc 13.3.0`, `python3 3.12.3`, `gpg2 2.4.4`, `gpg-agent 2.4.4`, `unshare 2.39.3`).
Pinned source trees under `<lanes>/qubeswave/trees/` were kept strictly read-only (`git status --porcelain` empty on every repo before and after runs).

## Summary Table

| Variant | Tree(s) & Pinned Commit(s) | Target File & Line(s) | Real Components Exercised | Outcome | Key Finding |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **VAR-25** | `r44` (`cd07ead`), `r43` (`89e98a4`) | `qubes-gui-daemon/gui-daemon/xside.c:1430` (`r44`), `:1345` (`r43`) `handle_clipboard_data`; `r44:1564` `handle_clipboard_data_image` | Unmodified `xside.c` compiled with `gcc -g -O1 -Wall -Wextra -fsanitize=address,undefined` (0 warnings, 0 sanitizer errors); real kernel `RLIMIT_FSIZE` (`EFBIG`) and real `unshare -Urm` 1 MiB `tmpfs` (`ENOSPC`); unmodified `get_qubes_clipboard()`, `clipboard_holds_image()`, `get_qubes_clipboard_image()` | **reproduced-harness** | Failed `fwrite()` leaves partial bytes from `untrusted` in `.bin` (and `.image` on `r44`) paired with prior `vault` `.source`, `.xevent`, and `.metadata` (`cleared:0`). Unmodified `get_qubes_clipboard()` returns the partial `untrusted` bytes under `vault` attribution. On `r44`, `handle_clipboard_data_image()` also truncates prior `.bin` to 0 bytes, and `get_qubes_clipboard_image()` returns `untrusted`'s partial pixels under `vault` attribution when partial length equals prior `width*height*4` (rejects with `len=0` on size mismatch). |
| **VAR-28** | `r44` (`b36b251`), `r43` (`205db68`) | `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:84,181,277` | Unmodified `python3 -m qrexec.tools.qrexec_policy_daemon` started via `setpriv` over real `AF_UNIX` `policy.sock` & `policy.EvalSimple` inside `unshare -m` with real `.policy` file and minimal `AF_UNIX` `qubesd.internal.sock` responder | **reproduced-harness** | Valid requests return `b'result=allow'` / `b'result=deny'` (`policy.sock`) and `b'result=allow\n'` / `b'result=deny\n'` (`policy.EvalSimple`). Every malformed payload (invalid UTF-8/non-ASCII, 70 KiB oversized line with/without `\n`, missing `=`, missing required fields, unknown/duplicate arg, invalid bool) returns **`b''` (0 bytes, immediate EOF)** rather than `result=deny`, with unhandled `UnicodeDecodeError`/`ValueError`/`LimitOverrunError` tracebacks on stderr. Daemon stays alive (same PID) and serves subsequent valid requests normally. |
| **VAR-03** | `r44` (`c72f19c`); note `r43` has no `qubes-app-linux-split-gpg2` tree under `<lanes>/qubeswave/trees/r43/` | `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:615,953` | Unmodified `python3 -m splitgpg2` (`GpgServer.request_timer`, `command_PKDECRYPT`), real `gpg-agent 2.4.4`, real `gpg2 2.4.4` keypair & ciphertext, real filesystem `st_mtime` | **reproduced-harness** | **(a)** With `pkdecrypt_autoaccept=300` and `st_mtime = now + 3600` (`time.time() < st_mtime`, unmocked `time.time()`), real `gpg2 --decrypt` succeeds (`rc=0`, exact plaintext) with `zenity_calls=0` (control at `now - 301` calls `zenity` and returns `ERR 67109888`). **(b)** Connection paused at `INQUIRE CIPHERTEXT` completes real `gpg-agent` decryption (`D_matches_baseline=True`, `OK`) after timer expiry with 0 re-prompts, proven both with real wall-clock sleep (`pkdecrypt_autoaccept=2`, real `3.26s` sleep, unmocked clock) and with `pkdecrypt_autoaccept=300` (labeled `-305s` `st_mtime` backdate). |

---

## 1. VAR-25 (`qubes-gui-daemon/gui-daemon/xside.c`)

### Harness & Reproducibility
- Source: `work/var25/harness_var25.c` (includes unmodified `xside.c` directly so `static` functions compile and execute verbatim) and `work/var25/run_var25.sh`.
- Full logs: `work/var25/var25-r44.log`, `work/var25/var25-r43.log`.
- Boundary note: No libc I/O calls (`fopen`, `fwrite`, `fclose`, `fread`, `truncate`, `flock`) are mocked. Only the off-Xen `txrx.h` `read_data()` transport is backed by a real POSIX pipe; three uncalled `libvchan_*` symbols referenced by `xside_original_main` abort if ever called.
- Re-run command: `bash <lanes>/QUBES-HARNESS-VAR25-28/work/var25/run_var25.sh`

### Verbatim Decisive Log Output (`r44`, git `cd07ead`)

```text
=== SCENARIO A: handle_clipboard_data + RLIMIT_FSIZE=8192 (EFBIG) ===
handle_clipboard_data, len=0x1a
[A1: after vault text copy]
  .bin (/var/run/qubes/qubes-clipboard.bin): size=26 bytes, preview="VAULT_SECRET_TEXT_FROM_VM1"
  .source (/var/run/qubes/qubes-clipboard.bin.source): size=5 bytes, preview="vault"
  .metadata contents:
    "vmname":"vault", ... "cleared":0, ... "sent_size":26, ... "data_type":0
handle_clipboard_data, len=0x4000
secure copy: failed to write to file /var/run/qubes/qubes-clipboard.bin
[A2: after untrusted text copy failed with EFBIG]
  .bin (/var/run/qubes/qubes-clipboard.bin): size=8192 bytes, preview="UNTRUSTED_TEXT_AUNTRUSTED_TEXT_AUNTRUSTED_TEXT_A"
  .source (/var/run/qubes/qubes-clipboard.bin.source): size=5 bytes, preview="vault"
  .xevent (/var/run/qubes/qubes-clipboard.bin.xevent): size=5 bytes, preview="1000\n"
  .metadata contents:
    "vmname":"vault", "xevent_timestamp":1000, "successful":1, "cleared":0, "sent_size":26
[A3: unmodified get_qubes_clipboard() result]
  returned len=8192, prefix="UNTRUSTED_TEXT_AUNTRUSTED_TEXT_A"

=== SCENARIO B: handle_clipboard_data + real 1MiB tmpfs ENOSPC (~8KiB free) ===
  [tmpfs setup] filled 1032192 bytes, truncated filler to 1024000 bytes (leaving ~8192 bytes free)
handle_clipboard_data, len=0x8000
secure copy: failed to write to file /var/run/qubes/qubes-clipboard.bin
[B2: after untrusted text copy failed with ENOSPC]
  .bin (/var/run/qubes/qubes-clipboard.bin): size=12288 bytes, preview="UNTRUSTED_TMPFS_UNTRUSTED_TMPFS_UNTRUSTED_TMPFS_"
  .source (/var/run/qubes/qubes-clipboard.bin.source): size=5 bytes, preview="vault"
  .metadata: "vmname":"vault", "cleared":0, "sent_size":22
[B3: unmodified get_qubes_clipboard() result]
  returned len=12288, prefix="UNTRUSTED_TMPFS_UNTRUSTED_TMPFS_"

=== SCENARIO C1 (r44): prior vault text -> untrusted image fails with RLIMIT_FSIZE=8192 ===
handle_clipboard_data_image, len=0x4008
secure copy: failed to write to file /var/run/qubes/qubes-clipboard.bin.image
[C1: after untrusted image copy failed (prior was vault text)]
  .bin (/var/run/qubes/qubes-clipboard.bin): size=0 bytes, preview=""
  .image (/var/run/qubes/qubes-clipboard.bin.image): size=8192 bytes, preview=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
  .source (/var/run/qubes/qubes-clipboard.bin.source): size=5 bytes, preview="vault"
  .metadata: "vmname":"vault", "cleared":0, "data_type":0
[C1 result] clipboard_holds_image=0 (0x0), get_qubes_clipboard len=0

=== SCENARIO C2 (r44): prior vault 64x32 (8192B) image -> untrusted 64x64 fails at RLIMIT_FSIZE=8192 ===
handle_clipboard_data_image, len=0x4008
secure copy: failed to write to file /var/run/qubes/qubes-clipboard.bin.image
[C2-2: after untrusted 64x64 (0xaa) image copy failed at 8192B]
  .image (/var/run/qubes/qubes-clipboard.bin.image): size=8192 bytes, preview=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
  .source (/var/run/qubes/qubes-clipboard.bin.source): size=5 bytes, preview="vault"
  .metadata: "vmname":"vault", "cleared":0, "data_type":1, "image_width":64, "image_height":32
[C2-3: unmodified clipboard_holds_image + get_qubes_clipboard_image]
  clipboard_holds_image=1 (64x32), returned len=8192, first4=aaaaaaaa

=== SCENARIO C3 (r44): prior vault 16x16 (1024B) image -> untrusted 64x64 fails on tmpfs ENOSPC ===
handle_clipboard_data_image, len=0x4008
secure copy: failed to write to file /var/run/qubes/qubes-clipboard.bin.image
[C3-1: after untrusted 64x64 (0xbb) image copy failed with ENOSPC]
  .image (/var/run/qubes/qubes-clipboard.bin.image): size=12288 bytes, preview=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
  .source (/var/run/qubes/qubes-clipboard.bin.source): size=5 bytes, preview="vault"
  .metadata: "vmname":"vault", "cleared":0, "data_type":1, "image_width":16, "image_height":16
secure paste: failed to read /var/run/qubes/qubes-clipboard.bin.image
[C3-2: unmodified clipboard_holds_image + get_qubes_clipboard_image]
  clipboard_holds_image=1 (16x16), returned len=0 (size mismatch expected rejected)
```

### Verbatim Decisive Log Output (`r43`, git `89e98a4`)

```text
=== SCENARIO A: handle_clipboard_data + RLIMIT_FSIZE=8192 (EFBIG) ===
handle_clipboard_data, len=0x4000
secure copy: failed to write to file /var/run/qubes/qubes-clipboard.bin
[A2: after untrusted text copy failed with EFBIG]
  .bin (/var/run/qubes/qubes-clipboard.bin): size=8192 bytes, preview="UNTRUSTED_TEXT_AUNTRUSTED_TEXT_AUNTRUSTED_TEXT_A"
  .source (/var/run/qubes/qubes-clipboard.bin.source): size=5 bytes, preview="vault"
  .xevent (/var/run/qubes/qubes-clipboard.bin.xevent): size=5 bytes, preview="1000\n"
  .metadata: "vmname":"vault", "cleared":0, "sent_size":26
[A3: unmodified get_qubes_clipboard() result]
  returned len=8192, prefix="UNTRUSTED_TEXT_AUNTRUSTED_TEXT_A"

=== SCENARIO B: handle_clipboard_data + real 1MiB tmpfs ENOSPC (~8KiB free) ===
handle_clipboard_data, len=0x8000
secure copy: failed to write to file /var/run/qubes/qubes-clipboard.bin
[B2: after untrusted text copy failed with ENOSPC]
  .bin (/var/run/qubes/qubes-clipboard.bin): size=12288 bytes, preview="UNTRUSTED_TMPFS_UNTRUSTED_TMPFS_UNTRUSTED_TMPFS_"
  .source (/var/run/qubes/qubes-clipboard.bin.source): size=5 bytes, preview="vault"
[B3: unmodified get_qubes_clipboard() result]
  returned len=12288, prefix="UNTRUSTED_TMPFS_UNTRUSTED_TMPFS_"
```

---

## 2. VAR-28 (`qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py`)

### Harness & Reproducibility
- Source: `work/var28/run_var28.py`, `work/var28/run_var28.sh`.
- Full logs: `work/var28/var28-r44.log`, `work/var28/var28-r43.log`.
- Boundary note: `qrexec_policy_daemon` runs unmodified as an unprivileged subprocess (`setpriv --reuid=65534 --regid=65534 --clear-groups python3 -m qrexec.tools.qrexec_policy_daemon`) inside `unshare -m` with tmpfs on `/run`. A minimal real `AF_UNIX` responder on `/var/run/qubesd.internal.sock` answers `internal.GetSystemInfo` with a static 3-domain JSON table (`dom0`, `work`, `vault`) so baseline valid policy evaluations execute end-to-end without monkey-patching `qrexec`.
- Context note (source check): In `qubes-core-qrexec/daemon/qrexec-daemon.c:897-899`, `parse_policy_response()` treats `result_bytes < 1` (`b""` EOF) as `RESPONSE_MALFORMED` (fail-closed rather than allow), while the daemon emits unhandled `asyncio` callback tracebacks and never writes `result=deny`.
- Re-run command: `bash <lanes>/QUBES-HARNESS-VAR25-28/work/var28/run_var28.sh`

### Verbatim Decisive Log Output (`r44` git `b36b251` and `r43` git `205db68` — identical behavior)

```text
================ VAR-28 (r44, git b36b251) ================
Daemon started: pid=2806745, alive=True

--- policy.sock (handle_client_connection, line 84) ---
  case=baseline_allow                     bytes_len=12 raw=b'result=allow' daemon_alive=True
  case=baseline_deny                      bytes_len=11 raw=b'result=deny' daemon_alive=True
  case=invalid_utf8_non_ascii             bytes_len= 0 raw=b'' daemon_alive=True
  case=oversized_line_70k_with_nl         bytes_len= 0 raw=b'' daemon_alive=True
  case=oversized_line_70k_no_nl           bytes_len= 0 raw=b'' daemon_alive=True
  case=missing_required_service_and_arg   bytes_len= 0 raw=b'' daemon_alive=True
  case=missing_equals_delimiter           bytes_len= 0 raw=b'' daemon_alive=True
  case=unknown_argument                   bytes_len= 0 raw=b'' daemon_alive=True
  case=duplicate_argument                 bytes_len= 0 raw=b'' daemon_alive=True
  case=invalid_bool_value                 bytes_len= 0 raw=b'' daemon_alive=True
  case=post_malformed_allow_liveness      bytes_len=12 raw=b'result=allow' daemon_alive=True
  case=post_malformed_deny_liveness       bytes_len=11 raw=b'result=deny' daemon_alive=True

--- policy.EvalSimple (handle_qrexec_connection/qrexec_policy_eval, lines 181 & 277) ---
  case=eval_baseline_allow                bytes_len=13 raw=b'result=allow\n' daemon_alive=True
  case=eval_baseline_deny                 bytes_len=12 raw=b'result=deny\n' daemon_alive=True
  case=eval_invalid_utf8_remote_domain    bytes_len= 0 raw=b'' daemon_alive=True
  case=eval_oversized_prelude_70k         bytes_len= 0 raw=b'' daemon_alive=True
  case=eval_missing_nul_payload           bytes_len= 0 raw=b'' daemon_alive=True
  case=eval_wrong_service_name            bytes_len= 0 raw=b'' daemon_alive=True
  case=eval_post_malformed_allow_liveness bytes_len=13 raw=b'result=allow\n' daemon_alive=True

Daemon final state before teardown: pid=2806745, alive=True
```

Decisive daemon stderr exceptions (identical on `r44` and `r43`):
```text
UnicodeDecodeError: 'ascii' codec can't decode byte 0xff in position 16: ordinal not in range(128)
ValueError: Separator is found, but chunk is longer than limit
ValueError: Separator is not found, and chunk exceed the limit
error parsing policy request: required argument missing
ValueError: not enough values to unpack (expected 2, got 1)
error parsing policy request: unknown argument bogus
error parsing policy request: duplicate argument source
error parsing policy request: invalid bool value maybe for argument just_evaluate
UnicodeDecodeError: 'ascii' codec can't decode byte 0xff in position 0: ordinal not in range(128)
asyncio.exceptions.LimitOverrunError: Separator is found, but chunk is longer than limit
```

---

## 3. VAR-03 (`qubes-app-linux-split-gpg2/splitgpg2/__init__.py`)

### Harness, Labeled Boundaries & Reproducibility
- Source: `work/var03/run_var03.py`, `work/var03/run_var03.sh`.
- Full log: `work/var03/var03-r44.log`.
- Pinned tree note: `qubes-app-linux-split-gpg2` exists under `<lanes>/qubeswave/trees/r44/` (`c72f19c`); `<lanes>/qubeswave/trees/r43/` does not contain a `qubes-app-linux-split-gpg2` checkout.
- **Explicitly labeled boundaries:**
  1. **Pinentry / key protection:** Test RSA-2048 GPG keypair is generated with `%no-protection` for headless execution (`pinentry` is not invoked).
  2. **UI prompt / notifications:** `zenity` and `notify-send` are PATH-prepended logging shims that record every invocation (`ts`, `argv`, `rc`) and return the configured exit code (`0` approve / `1` deny).
  3. **Clock boundary — Test (a1):** Uses real unmocked `time.time()` in unmodified `splitgpg2` and real filesystem `st_mtime = now + 3600` (set via `os.utime`) representing the on-disk state after a 1-hour backward wall-clock jump.
  4. **Clock boundary — Test (b1):** Zero mocked clock — real `pkdecrypt_autoaccept = 2` and real wall-clock `time.sleep(3.2)`.
  5. **Clock boundary — Test (b2):** Real `pkdecrypt_autoaccept = 300`; after initial approval touches the timestamp file at `t0`, the harness backdates `st_mtime` by `-305s` via `os.utime` (labeled stand-in for 305s wall-clock elapsed so the exact 300s config runs deterministically without a 5-minute sleep), and verifies expiry with a fresh connection before resuming the paused connection.
- Re-run command: `bash <lanes>/QUBES-HARNESS-VAR25-28/work/var03/run_var03.sh`

### Verbatim Decisive Log Output (`r44`, git `c72f19c`, `gpg (GnuPG) 2.4.4`)

```text
=== TEST (a0) CONTROL: expired st_mtime (now - 301), pkdecrypt_autoaccept=300, zenity=DENY ===
  now=1798011894.61, st_mtime=1798011593.61, delta(now-mtime)=+301.00s
  hello=b'OK Pleased to meet you, process 2834057' setkey=b'OK' pkdecrypt=b'ERR 67109888 Command filtered by split-gpg2.'
  zenity_calls=1 (expected 1, rc=1 -> Filtered)

=== TEST (a1) BACKWARD CLOCK STEP: time.time() < st_mtime (st_mtime = now + 3600), pkdecrypt_autoaccept=300, zenity=DENY ===
  now=1798011894.77, st_mtime=1798015494.77, delta(now-mtime)=-3600.00s
  real gpg2 --decrypt rc=0, plaintext_match=True, plaintext=b'VAR03_SECRET_PLAINTEXT_2026\n'
  zenity_calls=0 (0 = accepted without prompting despite time.time() < st_mtime!)

=== TEST (b1) PAUSED BEFORE INQUIRE CIPHERTEXT (REAL WALL CLOCK: pkdecrypt_autoaccept=2, real sleep=3.2s, ZERO mocked clock) ===
  [Conn 1 @ t=0.0s] setkey=b'OK', after PKDECRYPT -> [b'S INQUIRE_MAXLEN 4096', b'INQUIRE CIPHERTEXT'], zenity_calls=1
  [Wait] slept real wall-clock 3.26s (> 2.0s configured pkdecrypt_autoaccept)
  [Conn 2 fresh @ t=3.26s] PKDECRYPT -> b'ERR 67109888 Command filtered by split-gpg2.', zenity_calls=2 (proves 2s timer expired)
  [Conn 1 resumed @ t=3.41s] D_len=279, D_matches_baseline=True, final=b'OK'
  [Conn 1 resumed] zenity_calls before=2, after=2 (delta=0 -> decrypted after real expiry without re-prompt!)

=== TEST (b2) PAUSED BEFORE INQUIRE CIPHERTEXT (EXACT pkdecrypt_autoaccept=300, LABELED st_mtime backdate -305s) ===
  [Conn 1 @ t0] setkey=b'OK', after PKDECRYPT -> [b'S INQUIRE_MAXLEN 4096', b'INQUIRE CIPHERTEXT'], zenity_calls=1
  [LABELED clock boundary] backdated timestamp st_mtime by -305s (simulating 305s > 300s elapsed)
  [Conn 2 fresh after +305s] PKDECRYPT -> b'ERR 67109888 Command filtered by split-gpg2.', zenity_calls=2 (proves 300s window expired)
  [Conn 1 resumed after +305s] D_len=279, D_matches_baseline=True, final=b'OK'
  [Conn 1 resumed after +305s] zenity_calls before=2, after=2 (delta=0 -> decrypted after 300s window without re-prompt!)
```
