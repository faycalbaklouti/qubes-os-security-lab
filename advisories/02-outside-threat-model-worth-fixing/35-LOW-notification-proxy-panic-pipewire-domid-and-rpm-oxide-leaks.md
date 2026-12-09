# `qubes-notification-proxy` category panic & backpressure, `pipewire-qubes` domain-ID parsing & watch UAF, and `qubes-rpm-oxide` FFI leak & RFC 4880 expiry fixes (non-QSB)

> **Non-QSB scope & verification summary:** All three components (`qubes-notification` `1.1.2`, `pipewire-qubes` `4.3.21`, `qubes-rpm-oxide` `0.2.9`) are installed by default in Qubes OS 4.3.2, and all verified issues are availability, robustness, memory-leak, or non-default configuration bugs below the QSB bar (`01-opus`, `02-opus`, `11-opus`). In [Trace 38](../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt), `QNP-04` (`qubes-notification-agent` `todo!()` panic on `ReplyMessage::UnknownError` when `dom0` rejects vendor category `'x-gnome.music'`) was reproduced live and verified against the round-1 patched agent binary (the final round-2 series adding the client mutex split & `Maps` host-ID fix was verified in FC41/FC44 containers), and `PW-01` (`libpipewire-module-qubes.so` returning `0` / `dom0` on invalid strings) was verified in a lab-assisted `ctypes`/QubesDB live check plus `68/68` ASan/UBSan tests.

In plain English: (1) sending a desktop notification that `dom0` rejects (such as vendor category `x-gnome.music`, which contains `'-'`) crashes a qube's `qubes-notification-agent` at an unfinished `todo!()`, and `dom0`'s notification proxy lacks per-qube backpressure and panics in mock-daemon testing if a replaced notification gets a reused ID; (2) Qubes 4.3's PipeWire audio module ignores its `org.qubes-os.audio-domain-xid` setting, falls back to domain `0` (`dom0`) on malformed strings, and leaves a dangling QubesDB watch pointer on module unload; and (3) `dom0`'s `qubes-rpm-oxide` leaks ~2.3 KB of C heap per signature check and misinterprets OpenPGP signature-expiration offsets as Unix timestamps.

| | |
|---|---|
| **Finding IDs** | `QNP-01`, `QNP-02`, `QNP-04`..`06`, `PW-01`..`03`, `QRO-01`..`05` *(excluded: `QNP-03` unproven D-Bus ordering; `QRO-03` FC41 `rpm-sequoia` panic claim refuted while keeping parser hardening; `QRO-07` unused `sigparse` unchanged)* |
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, LOW-MEDIUM availability, memory-safety & hardening)** |
| **Packages tested** | `qubes-notification-daemon-1.1.2-1.fc41`, `qubes-notification-agent-1.1.2-1.fc44`, `pipewire-qubes-4.3.21-1.fc44`, `qubes-rpm-oxide-0.2.9-1.fc41` |
| **Live & sanitizer proof** | **[Trace 38](../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt)** (`'x-gnome.music'` agent panic -> `(uint32 2,)` on round-1 binary; lab-assisted `get_domid_from_qdb` `0` -> `-22` on final `libpipewire-module-qubes.so`), `RUSTFLAGS="-D warnings" cargo test -- --include-ignored` on FC41 & FC44 for final round-2 Rust series, Valgrind `--leak-check=full` (`2.3 MB / 1,000` checks -> `0` bytes lost) + `51/51` real signed FC41/Qubes `dom0` RPMs on `rpmcanon`, and `68/68` `-Wall -Wextra -Werror` ASan/UBSan PipeWire tests ([Rust summary](../../verification/verified-patches/frontiers/build-rust-tcb-SUMMARY.md), [PipeWire summary](../../verification/verified-patches/frontiers/build-converters-pw-SUMMARY.md)). |
| **Hostile reviews** | [`01-opus`](../../verification/verified-patches/frontiers/01-opus-hostile-verdict-lanes-1-2-3.md), [`02-opus`](../../verification/verified-patches/frontiers/02-opus-hostile-verdict-lanes-5-6.md), [`05-gemini`](../../verification/verified-patches/frontiers/05-gemini-hostile-review-converters-pw.md), [`07-gemini`](../../verification/verified-patches/frontiers/07-gemini-hostile-review-rust-tcb.md) (reverse-pipe client mutex split & `Maps::next_id` host-ID reuse fixed in round 2), & [`11-opus`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md) (`claude-fable-5-2` review unavailable). |
| **Verified patches** | [`qubes-notification-proxy-main.patch`](../../patches/verified/frontiers/qubes-notification-proxy-main.patch) ([`r43`](../../patches/verified/frontiers/qubes-notification-proxy-r43.patch)), [`qubes-gui-agent-linux-pipewire-main.patch`](../../patches/verified/frontiers/qubes-gui-agent-linux-pipewire-main.patch) ([`r43`](../../patches/verified/frontiers/qubes-gui-agent-linux-pipewire-r43.patch)), [`qubes-rpm-oxide-main.patch`](../../patches/verified/frontiers/qubes-rpm-oxide-main.patch) |

## Summary of verified defects & fixes

1. **`qubes-notification-proxy` (`QNP-01`, `QNP-02`, `QNP-04`, `QNP-05`, `QNP-06`):**
   - `QNP-04`: `notification-proxy-client.rs` hit a literal `todo!()` panic on `ReplyMessage::UnknownError` whenever `dom0` rejected a notification — for example when an app sent a vendor-prefixed category containing `'-'` or digits such as `'x-gnome.music'` (standard `[a-z.]` categories like `'im.received'` already pass `dom0`'s check). Fixed to allow `'-'`/digits and return a clean D-Bus error instead of panicking.
   - `QNP-01` & `QNP-02`: Caps in-flight `dom0` notifications to `8` via a semaphore (with split client `out` / `map` locks; no deadlock observed in the full-stack 12x512 KiB + 256 KiB signal test), caps action buttons to `16`, bounds pre-truncation string allocation, drops forged host ID `0`, and updates `Maps::bind` on both replaced and new notifications so recycled host IDs do not panic `closed_stream_handle` (reproduced with a mock host daemon; not shown with `xfce4-notifyd`).
   - `QNP-05` & `QNP-06`: Sends `"category"` as D-Bus string `"s"` (instead of byte array `"ay"`), preserves `false` boolean hints, and strips newlines from single-line notification titles and button labels.
2. **`pipewire-qubes` (`PW-01`, `PW-02`, `PW-03`, `pipewire/qubes-pw-module.c`):**
   - `PW-01`: Assigns `impl->domid = domid_from_props` when `org.qubes-os.audio-domain-xid` is set, returns `-ENOENT` only when the property is absent (preserving default QubesDB fallback), and propagates negative parse errors (`-EINVAL`/`-ERANGE`) instead of `-errno` (`0` = `dom0`). *(In [Trace 38](../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt), `dom0` `qvm-prefs <vm> audiovm ''` deleted `/qubes-audio-domain-xid` yielding `-2`, confirming that disabling audio in `dom0` does not trigger the `0` fallback.)*
   - `PW-02` & `PW-03`: Removes `&impl->qdb_watch_source` from `main_loop` and closes `impl->qdb` in `impl_decref()` (fixing ASan heap UAF), drains `qdb_read_watch()`, and validates/clamps playback buffer `offset`/`size` while always requeueing `pw_buffer`.
3. **`qubes-rpm-oxide` (`QRO-01`..`05`):**
   - `QRO-01`: Fixes FFI ownership in `RpmKeyring::validate_sig()` so `RawSignature` and `DigestCtx` are properly freed (`0` bytes leaked under Valgrind).
   - `QRO-02`–`05` *(note: the earlier FC41 `rpm-sequoia` panic sub-claim in `QRO-03` was refuted, while the parser-hardening checks below are kept)*: Computes RFC 4880 `SUBPACKET_SIG_EXPIRATION_TIME` relative to `creation_time` (`0` = never expires, preserving GnuPG 2.4 critical expiration subpackets), checks v3 future timestamps, rejects critical ignored `SIGNER_USER_ID` / `pkey_alg = 3` / `>64 KiB` packets cleanly, enforces scalar string count `1` on `RPMTAG_NAME`, and fixes `Reader::read_bytes()`.

## Am I affected? & Workaround

```bash
# In dom0:
rpm -q qubes-notification-daemon qubes-rpm-oxide
# In a Fedora 44 qube:
rpm -q qubes-notification-agent pipewire-qubes
systemctl --user status qubes-notification-agent.service 2>/dev/null || true
```

If an application crashes `qubes-notification-agent` via a vendor notification category before patching, `systemctl --user restart qubes-notification-agent.service` inside the qube restores notifications immediately.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / B / C (`0` cross-boundary `PC` control pre-fix under Fedora `-fstack-protector-strong -fcf-protection=full`; `PC_CONTROLLED = 0` across all cases post-fix)
- **What the proof shows:** In plain English: none of these GUI-agent, audio, or notification bugs gives cross-qube `PC` control on Qubes OS 4.3.2, and all memory defects are closed post-fix. Specifically: `#11330a` (`qubes-guid -p`) is a local CLI flag only (`Class B`, `0` guest reachability); `#11330b` cross-boundary `handle_clipboard_data(0xFFFFFFFF)` faults on an unmapped `+4 GiB` data store in `.text` (`PC_CONTROLLED = 0`), and `handle_window_flags` writes at most one X11 `Atom` integer into 16-byte stack alignment padding 8 bytes *below* `%fs:0x28` (`PC_CONTROLLED = 0`), while intra-qube `09-LOW` (`act_fmt == 8`) is intercepted before `leave`/`ret` (including two-frame `RBP`-pivot attempts, [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M1`) by Fedora's `-fstack-protector-strong` `__stack_chk_fail` (`SIGABRT`, `PC_CONTROLLED = 0`); `#11330c` (`pacat-simple-vchan`) hits deterministic `pa_assert` `SIGABRT`; `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` Rust unwind; and `pipewire-qubes` `qdb_watch_source` unload UAF is local intra-qube teardown only (`Class B`). Post-fix (`-DFIX_APPLIED`), all subtests exit `0` (even under `-fno-stack-protector`) with `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-10-11330-gui-agent-pacat-pw.md`](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md) (JSON verdict: [`lane-10-11330-gui-agent-pacat-pw.json`](../../verification/pc-control-proofs/verdicts/lane-10-11330-gui-agent-pacat-pw.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
  ```

