# <a name="qubes-notification-proxy-category-panic--backpressure-pipewire-qubes-domain-id-parsing--watch-uaf-and-qubes-rpm-oxide-ffi-leak--rfc-4880-expiry-fixes-non-qsb"></a>A rejected notification crashes a qube's notification agent, plus PipeWire domain-ID and rpm-oxide fixes

When dom0 rejects a desktop notification, the sending qube's notification agent crashes. Its notifications stop until the agent restarts. A vendor category with a dash, such as `x-gnome.music`, is enough.  

None of these is a security vulnerability under the Qubes threat model. These are availability, robustness, memory-leak or non-default configuration bugs. PipeWire falls back to dom0 (domain `0`) only with a malformed audio-domain setting. Disabling audio in dom0 doesn't trigger it. 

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

The agent panicked at `todo!()` when dom0 rejected a notification, including vendor categories containing `-` or digits. Standard `[a-z.]` categories already pass dom0's check. The fix allows `-` and digits and returns a D-Bus error instead of panicking.

This was reproduced live ([Trace 38](../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt)), and the round-1 patched agent binary returned `(uint32 2,)` for the same notification. The final series was tested in Fedora 41 and 44 containers.

### The notification proxy in dom0 has no backpressure per qube

 Reusing an ID for a replaced notification made the proxy panic with a mock host daemon. This wasn't shown with `xfce4-notifyd`.

At `8` pending notifications, the proxy stops reading from that qube until dom0's daemon answers one. A full-stack test with 12 messages of 512 KiB and a 256 KiB signal showed no deadlock. The fix also caps action buttons at `16`, bounds the string allocation before truncation, drops a forged host ID `0`, and updates the ID map for both replaced and new notifications to prevent panics on reused host IDs.

Smaller fixes send the category as a D-Bus string (`"s"`) instead of a byte array (`"ay"`), keep `false` boolean hints, and strip newlines from single-line titles and button labels.

### PipeWire ignores its domain setting and can fall back to dom0

Qubes 4.3's PipeWire module ignores `org.qubes-os.audio-domain-xid` and falls back to dom0 on malformed strings. Unloading the module leaves a dangling QubesDB watch pointer. ASan reports a heap use-after-free. With the fix, an invalid `org.qubes-os.audio-domain-xid` property makes the module fail to load instead of silently using dom0 ([PipeWire summary](../../verification/verified-patches/frontiers/build-converters-pw-SUMMARY.md)).

In [Trace 38](../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt), `qvm-prefs <vm> audiovm ''` in dom0 deleted `/qubes-audio-domain-xid` and the module got `-2`.  In a lab-assisted live `ctypes` and QubesDB check, the final module's `get_domid_from_qdb` returned `-22` instead of `0`.

### rpm-oxide leaks memory on every signature check and misreads expiry times

`qubes-rpm-oxide` in dom0 leaks about 2.3 KB of C heap per signature check, and it reads OpenPGP signature-expiration offsets as Unix timestamps. The fix frees the C library's signature and digest objects. Valgrind reports `0` bytes lost, down from `2.3 MB / 1,000` checks.

In tests, a genuine one-day GnuPG 2.4 signature failed with `SignatureExpired` after one hour. A signature with no expiry (`0`) also failed. The fix accepts the one-day signature until it expires ([Rust summary](../../verification/verified-patches/frontiers/build-rust-tcb-SUMMARY.md)).

[collapsed: Files, functions and exact changes]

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

The check covered cross-qube instruction pointer (`PC`) control in GUI-agent, audio and notification bugs on Qubes OS 4.3.2. `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` with a Rust unwind. The PipeWire unload use-after-free is confined to one qube (Class B). No tested case gave cross-qube `PC` control, before or after the fixes (`PC_CONTROLLED = 0`).

[collapsed: Results by bug, proof files and rerun command]

## Review records

[collapsed: Finding IDs and hostile reviews]

[i11355]: https://github.com/QubesOS/qubes-issues/issues/11355
[vmmxen230]: https://github.com/QubesOS/qubes-vmm-xen/pull/230
[np24]: https://github.com/QubesOS/qubes-notification-proxy/pull/24

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5.
