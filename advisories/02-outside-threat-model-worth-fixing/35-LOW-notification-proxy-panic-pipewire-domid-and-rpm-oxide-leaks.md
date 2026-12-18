# <a name="qubes-notification-proxy-category-panic--backpressure-pipewire-qubes-domain-id-parsing--watch-uaf-and-qubes-rpm-oxide-ffi-leak--rfc-4880-expiry-fixes-non-qsb"></a>A rejected notification crashes a qube's notification agent, plus PipeWire domain-ID and rpm-oxide fixes

When dom0 rejects a desktop notification, the sending qube's notification agent crashes. Its notifications stop until the agent restarts. A vendor category with a dash, such as `x-gnome.music`, is enough. To recover, restart the agent in the qube with `systemctl --user restart qubes-notification-agent.service`.

None of these is a security vulnerability under the Qubes threat model. They are availability, robustness, memory-leak or non-default configuration bugs, and three hostile reviews placed them below the QSB bar. PipeWire falls back to dom0 (domain `0`) only with a malformed audio-domain setting. Disabling audio in dom0 doesn't trigger it. They are still worth fixing: all three components are installed by default in Qubes OS 4.3.2, and a single rejected notification is enough to stop a qube's notifications.

| Status | 18 December 2026 |
|---|---|
| Severity | LOW to MEDIUM: availability, memory safety and hardening |
| Threat model | Outside the QSB bar |
| Shown by | The agent crash live in a qube, a lab-assisted live check of the PipeWire parsing, and Rust, Valgrind and sanitizer tests |
| Upstream | Agent crash: issue and pull request open. The rest not sent. |
| Fix | Patches in this repository |
| Workaround | Restart the agent in the qube after a crash |

## <a name="summary-of-verified-defects--fixes"></a>What goes wrong

### The notification agent exits when dom0 rejects a notification

The agent hit a literal `todo!()` panic whenever dom0 rejected a notification, for example a vendor category containing `-` or digits, such as `'x-gnome.music'`. Standard `[a-z.]` categories already pass dom0's check. The fix allows `-` and digits and returns a D-Bus error instead of panicking.

This was reproduced live ([Trace 38](../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt)), and the round-1 patched agent binary returned `(uint32 2,)` for the same notification. The final series was tested in Fedora 41 and 44 containers.

### The notification proxy in dom0 has no backpressure per qube

Reusing an ID for a replaced notification made the proxy panic with a mock host daemon. This wasn't shown with `xfce4-notifyd`.

With the fix, the proxy stops reading from a qube that has `8` notifications pending until dom0's notification daemon answers one. A full-stack test with 12 messages of 512 KiB and a 256 KiB signal showed no deadlock. The fix also caps action buttons at `16`, bounds the string allocation before truncation, drops a forged host ID `0`, and updates the ID map for both replaced and new notifications to prevent panics on reused host IDs.

Smaller fixes send the category as a D-Bus string (`"s"`) instead of a byte array (`"ay"`), keep `false` boolean hints, and strip newlines from single-line titles and button labels.

### PipeWire ignores its domain setting and can fall back to dom0

Qubes 4.3's PipeWire module ignores `org.qubes-os.audio-domain-xid` and falls back to dom0 on malformed strings. Unloading the module leaves a dangling QubesDB watch pointer. ASan reports a heap use-after-free. With the fix, an invalid `org.qubes-os.audio-domain-xid` property makes the module fail to load instead of silently using dom0 ([PipeWire summary](../../verification/verified-patches/frontiers/build-converters-pw-SUMMARY.md)).

In [Trace 38](../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt), `qvm-prefs <vm> audiovm ''` in dom0 deleted `/qubes-audio-domain-xid` and the module got `-2`. So turning audio off in dom0 doesn't trigger the fallback. In a lab-assisted live check with `ctypes` and QubesDB, `get_domid_from_qdb` in the final `libpipewire-module-qubes.so` returned `-22` instead of `0`.

### rpm-oxide leaks memory on every signature check and misreads expiry times

`qubes-rpm-oxide` in dom0 leaks about 2.3 KB of C heap per signature check, and it reads OpenPGP signature-expiration offsets as Unix timestamps. The fix frees the C library's signature and digest objects. Valgrind reports `0` bytes lost, down from `2.3 MB / 1,000` checks.

In tests, a valid one-day GnuPG 2.4 signature failed with `SignatureExpired` after one hour. A signature with no expiry (`0`) also failed. The fix accepts the one-day signature until it expires, rejects it after that, and treats `0` as never expiring ([Rust summary](../../verification/verified-patches/frontiers/build-rust-tcb-SUMMARY.md)).

<details>
<summary>Files, functions and exact changes</summary>

Notification agent: `notification-proxy-client.rs` panicked on `ReplyMessage::UnknownError`.

Notification proxy: a semaphore enforces the limit of `8`. The client has separate `out` and `map` locks. `Maps::bind` is updated on both replaced and new notifications, so recycled host IDs don't panic `closed_stream_handle`.

PipeWire (`pipewire/qubes-pw-module.c`): the fix assigns `impl->domid = domid_from_props` when `org.qubes-os.audio-domain-xid` is set. It returns `-ENOENT` only when the property is absent, which keeps the default QubesDB fallback, and it propagates negative parse errors (`-EINVAL`/`-ERANGE`) instead of `-errno` (`0` = `dom0`). It removes `&impl->qdb_watch_source` from `main_loop` and closes `impl->qdb` in `impl_decref()`, which fixes the ASan heap use-after-free. It drains `qdb_read_watch()`, and it validates and clamps the playback buffer `offset` and `size` while always requeueing `pw_buffer`.

rpm-oxide: with the fix, `RpmKeyring::validate_sig()` frees `RawSignature` and `DigestCtx`. It computes the RFC 4880 `SUBPACKET_SIG_EXPIRATION_TIME` relative to `creation_time` (`0` = never expires), which keeps GnuPG 2.4 critical expiration subpackets working. It checks v3 future timestamps, and it cleanly rejects critical ignored `SIGNER_USER_ID`, `pkey_alg = 3` and packets over `64 KiB`. It enforces a scalar string count of `1` on `RPMTAG_NAME`, and it fixes `Reader::read_bytes()`.

</details>

## <a name="am-i-affected--workaround"></a>Am I affected?

```bash
# In dom0:
rpm -q qubes-notification-daemon qubes-rpm-oxide
# In a Fedora 44 qube:
rpm -q qubes-notification-agent pipewire-qubes
systemctl --user status qubes-notification-agent.service 2>/dev/null || true
```

All three components are installed by default in Qubes OS 4.3.2: `qubes-notification` `1.1.2`, `pipewire-qubes` `4.3.21` and `qubes-rpm-oxide` `0.2.9`.

## Workaround

If a vendor category crashes the agent, restore notifications immediately in the qube with `systemctl --user restart qubes-notification-agent.service`.

## Fix and how it was tested

The patches are [`qubes-notification-proxy-main.patch`](../../patches/verified/frontiers/qubes-notification-proxy-main.patch) with [`r43`](../../patches/verified/frontiers/qubes-notification-proxy-r43.patch), [`qubes-gui-agent-linux-pipewire-main.patch`](../../patches/verified/frontiers/qubes-gui-agent-linux-pipewire-main.patch) with [`r43`](../../patches/verified/frontiers/qubes-gui-agent-linux-pipewire-r43.patch), and [`qubes-rpm-oxide-main.patch`](../../patches/verified/frontiers/qubes-rpm-oxide-main.patch).

The tested packages were `qubes-notification-daemon-1.1.2-1.fc41`, `qubes-notification-agent-1.1.2-1.fc44`, `pipewire-qubes-4.3.21-1.fc44` and `qubes-rpm-oxide-0.2.9-1.fc41`.

The final round-2 Rust series passed `RUSTFLAGS="-D warnings" cargo test -- --include-ignored` on Fedora 41 and 44 ([Rust summary](../../verification/verified-patches/frontiers/build-rust-tcb-SUMMARY.md)). rpm-oxide passed Valgrind `--leak-check=full` and `51/51` real signed Fedora 41 and Qubes dom0 RPMs on `rpmcanon`. PipeWire passed `68/68` `-Wall -Wextra -Werror` ASan/UBSan tests ([PipeWire summary](../../verification/verified-patches/frontiers/build-converters-pw-SUMMARY.md)).

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| Agent crash | [qubes-issues#11355][i11355] and the PGP-signed pull request [qubes-notification-proxy#24][np24] are open. Maintainers labelled the issue `P: minor`. |
| Proxy backpressure and the smaller notification fixes | No submission recorded |
| PipeWire | No submission recorded |
| rpm-oxide | Not sent: no user or security impact shown, and on [qubes-vmm-xen#230][vmmxen230] marmarek asked us not to send minor pull requests. |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check tested these GUI-agent, audio and notification bugs for cross-qube control of an instruction pointer (`PC`) on Qubes OS 4.3.2. `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` with a Rust unwind. The PipeWire unload use-after-free is confined to one qube (Class B). No tested case gave cross-qube `PC` control, before or after the fixes (`PC_CONTROLLED = 0`).

<details>
<summary>Results by bug, proof files and rerun command</summary>

The proof records Class A1 / B / C and no cross-boundary `PC` control before the fixes under Fedora `-fstack-protector-strong -fcf-protection=full`.

`#11330a` (`qubes-guid -p`) is a local command-line flag only (`Class B`, `0` guest reachability). In `#11330b`, the cross-boundary `handle_clipboard_data(0xFFFFFFFF)` faults on an unmapped `+4 GiB` data store in `.text` (`PC_CONTROLLED = 0`), and `handle_window_flags` writes at most one X11 `Atom` integer into 16-byte stack alignment padding, 8 bytes *below* `%fs:0x28` (`PC_CONTROLLED = 0`).

The intra-qube `09-LOW` case (`act_fmt == 8`) is caught before `leave`/`ret` by Fedora's `-fstack-protector-strong` `__stack_chk_fail` (`SIGABRT`, `PC_CONTROLLED = 0`), including two-frame `RBP`-pivot attempts ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M1`).

`#11330c` (`pacat-simple-vchan`) hits a deterministic `pa_assert` `SIGABRT`.  The PipeWire unload bug affects `qdb_watch_source`. After the fixes (`-DFIX_APPLIED`), all subtests exit `0`, even under `-fno-stack-protector`, with `PC_CONTROLLED = 0`.

The proof is [`lane-10-11330-gui-agent-pacat-pw.md`](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md), with its JSON verdict [`lane-10-11330-gui-agent-pacat-pw.json`](../../verification/pc-control-proofs/verdicts/lane-10-11330-gui-agent-pacat-pw.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
```

</details>

## Corrections to this page

Three items were excluded: an unproven D-Bus ordering claim in the notification proxy, a refuted claim that `rpm-sequoia` on Fedora 41 panics, and an unused `sigparse` path.

## Review records

<details>
<summary>Finding IDs and hostile reviews</summary>

| Component | Finding IDs |
|---|---|
| Notification proxy and agent | `QNP-01`, `QNP-02`, `QNP-04`..`06`. Excluded: `QNP-03` (unproven D-Bus ordering). |
| PipeWire | `PW-01`..`03` |
| rpm-oxide | `QRO-01`..`05`. Excluded: `QRO-03`'s Fedora 41 `rpm-sequoia` panic claim (refuted, parser hardening kept) and `QRO-07` (unused `sigparse`, unchanged). |

The hostile reviews are [`01-opus`](../../verification/verified-patches/frontiers/01-opus-hostile-verdict-lanes-1-2-3.md), [`02-opus`](../../verification/verified-patches/frontiers/02-opus-hostile-verdict-lanes-5-6.md) and [`11-opus`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md), which placed the findings below the QSB bar, and [`05-gemini`](../../verification/verified-patches/frontiers/05-gemini-hostile-review-converters-pw.md) and [`07-gemini`](../../verification/verified-patches/frontiers/07-gemini-hostile-review-rust-tcb.md). The reverse-pipe client mutex split and the `Maps::next_id` host-ID reuse that `07-gemini` found were fixed in round 2. The `claude-fable-5-2` review was unavailable.

</details>

[i11355]: https://github.com/QubesOS/qubes-issues/issues/11355
[vmmxen230]: https://github.com/QubesOS/qubes-vmm-xen/pull/230
[np24]: https://github.com/QubesOS/qubes-notification-proxy/pull/24

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra.