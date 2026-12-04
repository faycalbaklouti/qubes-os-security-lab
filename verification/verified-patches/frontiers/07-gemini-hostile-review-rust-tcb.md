# Hostile Patch & Regression Review: Rust TCB (`qubes-notification-proxy` & `qubes-rpm-oxide`)

- **Reviewer:** `gemini/gemini-4-carbon` (independent opposite-model-family adversarial patch reviewer)
- **Date:** 2026-12-03
- **Reviewed Target:** `/srv/qubes-lab/runs/frontiers-20261203/build-rust-tcb/` (`SUMMARY.md`, `logs/RESULTS.md`, and `patches/` — excluding `OPTIONAL-UNPROVEN-*`)
- **Verification Artifacts:** `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-rust/` (`adversarial-qnp-results.log`, `deadlock-pre-vs-post.log`, `valgrind-rpmcanon-ok-and-fail.log`). Nothing in `/srv/qubes-lab/runs/frontiers-20261203/build-rust-tcb/`, `/srv/qubes-lab/repos/`, `dom0`, or `/srv/qubes-lab/vm` was modified (`patches.sha256` verified intact).

---

## 1. Executive Summary & Per-Commit Verdict Table

All **18 commits** across the three patch series (`5` on `qubes-notification-proxy` `main`, `6` on `qubes-notification-proxy` `release4.3` / `v1.1.2`, and `7` on `qubes-rpm-oxide` `main`) were audited hunk-by-hunk against full upstream file context, FreeDesktop Desktop Notifications Specification v1.2, OpenPGP RFC 4880, RPM v4 header invariants, and `librpm` / `rpm-sequoia` FFI semantics, backed by new adversarial container tests on Fedora 41 and Fedora 44.

- **`qubes-rpm-oxide` (`main`, all 7 commits): ALL 7 PASS.** Zero FFI double-free or use-after-free bugs (independently verified under Valgrind `--freelist-vol=0` across `RPMRC_OK`, `RPMRC_FAIL`, and `RPMRC_NOKEY` on both Fedora 41 RPM 4.20.1 and Fedora 44 RPM 6.0.2), exact `u64` RFC 4880 expiration arithmetic prior to `u32::MAX` saturation, GnuPG 2.4 critical expiration-subpacket compatibility preserved, and 100% compatibility with valid RPM headers.
- **`qubes-notification-proxy` (`main` & `release4.3`): 3 fixes PASS cleanly (`QNP-06`, `QNP-04`, `QNP-05` + `r4.3` build fix); 2 fixes (`QNP-01` and `QNP-02`) are CONDITIONAL PASS with concrete, empirically reproduced edge-case / regression findings that warrant small follow-up hunks before upstream submission:**
  1. **`QNP-01` (`31c9acb` on `main` / `9a03f82` on `r4.3`) — Newly Reachable 4-Party Bidirectional Pipe + Client `Mutex<ServerInner>` Deadlock (Empirically Reproduced Pre-Fix Passing -> Post-Fix Deadlocking):** Adding `MAX_IN_FLIGHT = 8` read backpressure on `notification-proxy-server`'s `stdin` exposes a coupled-mutex design flaw in `notification-proxy-client.rs`, where a single FIFO `tokio::sync::Mutex<ServerInner>` guards **both** `out: Stdout` (held across `write_all(&*data).await`) and `map: HashMap<u64, Sender<...>>` (needed by `client_server`'s `stdin` reader loop to retire `Id` / `DBusError` / `UnknownError` replies). When >=10 large notifications queue behind the 8-slot server limit **and** >64 KiB of signals (`ActionInvoked` / `Dismissed`) fill the reverse pipe (`server.stdout -> client.stdin`), the client/server pair enters a permanent 4-party Coffman deadlock even after the host notification daemon becomes 100% responsive (`deadlock-pre-vs-post.log`: `1bd7f74` -> `Ok("ALL_12_COMPLETED")` vs `31c9acb` -> `Err(Elapsed)`). Normal large bursts without simultaneous >64 KiB reverse-pipe saturation recover cleanly, and `dom0` stays bounded to 8 tasks. Splitting `out` and `map` into separate locks in `notification-proxy-client.rs` eliminates the deadlock completely.
  2. **`QNP-02` (`1bd7f74` on `main` / `584e640` on `r4.3`) — Incomplete Fix in `Maps::next_id(id, None)` Leaving Panic + Post-Unwind Map Corruption on Reused `HostId`:** `Maps::bind()` was wired only into the `Some(guest_id)` (`replaces_id != 0`) branch of `Maps::next_id()`, leaving `assert!(self.host_to_guest_map.insert(id.0.into(), last_id).is_none(), ...)` on the `None` (`replaces_id == 0`) branch. If the host daemon restarts (resetting IDs to `1`) or recycles a closed `HostId` and `notify().await` wakes on the `LocalSet` before `owner_changed_handle` / `closed_stream_handle` drains `NameOwnerChanged` / `NotificationClosed`, `next_id(id, None)` panics the spawned `send_notification` task (stranding the guest's D-Bus call with no reply) **and** leaves `Maps` permanently corrupted (`guest_to_host_map` retains two `GuestId`s pointing to the same `HostId` because the first `.insert()` already ran before the panicking `assert!`). Replacing lines 86-95 of `src/maps.rs` with `self.bind(last_id, id.0);` fixes both.

### Per-Commit Verdict Summary

| Series | Commit SHA | Patch File | ID | Verdict | Summary of Findings |
|---|---|---|---|---|---|
| `qnp` `main` | `1bd7f74` | `0001-Keep-the-guest-and-host-notification-ID-maps-consist.patch` | QNP-02 | **CONDITIONAL PASS** | Fixes `replaces_id` new-`HostId` panic & `translate_host_id(0)`; handles `xfce4-notifyd` same-`HostId` reuse; **incomplete on `next_id(_, None)`** (panics & corrupts `Maps` on reused `HostId`) + concurrent unknown `replaces_id` can collide with newly minted `GuestId`. |
| `qnp` `main` | `31c9acb` | `0002-Limit-the-notifications-a-qube-can-make-dom0-hold-at.patch` | QNP-01 | **CONDITIONAL PASS** | Zero `Semaphore` permit leaks across EOF/error/panic; `dom0` memory bounded; **exposes 4-party reverse-pipe deadlock** due to coupled `Mutex<ServerInner>` in `notification-proxy-client.rs` (recommend splitting client locks). |
| `qnp` `main` | `35a0d5f` | `0003-Keep-the-notification-summary-and-button-labels-on-o.patch` | QNP-06 | **PASS** | Clean single-line sanitization (1000 chars, `\r`/`\n` -> `' '`); `libqubes-pure` already blocks `U+2028`/`U+2029`/`U+0085`. |
| `qnp` `main` | `978e7e3` | `0004-Do-not-crash-the-qube-s-notification-agent-when-dom0.patch` | QNP-04 | **PASS** | Eliminates `todo!()` agent crash; accepts FreeDesktop `x-vendor` categories (`[a-z][a-z0-9.-]*`). |
| `qnp` `main` | `3f4db6d` | `0005-Send-the-category-hint-as-a-string-and-honour-false-.patch` | QNP-05 | **PASS** | Emits `"category"` as D-Bus `"s"` instead of `"ay"`; honours `false` on `suppress-sound`/`transient`/`resident`. |
| `qnp` `r4.3` | `1fb63ba` | `0001-client-remove-the-unused-Hints-struct.patch` | Build | **PASS** | Removes dead private `struct Hints` blocking `-D warnings`; zero functional change. |
| `qnp` `r4.3` | `584e640` | `0002-Keep-the-guest-and-host-notification-ID-maps-consist.patch` | QNP-02 | **CONDITIONAL PASS** | Clean `v1.1.2` backport of `1bd7f74`; same `next_id(_, None)` follow-up applies. |
| `qnp` `r4.3` | `9a03f82` | `0003-Limit-the-notifications-a-qube-can-make-dom0-hold-at.patch` | QNP-01 | **CONDITIONAL PASS** | Clean `v1.1.2` backport of `31c9acb`; same client `Mutex<ServerInner>` lock-split recommendation applies. |
| `qnp` `r4.3` | `44c1334` | `0004-Keep-the-notification-summary-and-button-labels-on-o.patch` | QNP-06 | **PASS** | Clean `v1.1.2` backport of `35a0d5f`. |
| `qnp` `r4.3` | `be9692b` | `0005-Do-not-crash-the-qube-s-notification-agent-when-dom0.patch` | QNP-04 | **PASS** | Clean `v1.1.2` backport of `978e7e3`. |
| `qnp` `r4.3` | `afcb548` | `0006-Send-the-category-hint-as-a-string-and-honour-false-.patch` | QNP-05 | **PASS** | Clean `v1.1.2` backport of `3f4db6d` (verified against `HashMap<String, Value<'_>>` in `1.1.2`). |
| `qro` `main` | `5775d2e` | `0001-rpm-parser-drop-no-op-mem-forget-of-a-reference.patch` | Build | **PASS** | Removes no-op `mem::forget(slice)` on `&mut [TagData]`; improves Stacked Borrows hygiene. |
| `qro` `main` | `90187a0` | `0002-Use-MAX-and-MIN-instead-of-max_value-and-min_value.patch` | Build | **PASS** | Mechanical `MAX`/`MIN` constant replacement; zero functional change. |
| `qro` `main` | `fe26b7d` | `0003-rpm-crypto-fix-memory-leak-in-RpmKeyring-validate_si.patch` | QRO-01 | **PASS** | Fixes 2.3 KB/call FFI leak; Valgrind `--freelist-vol=0` verified 0 invalid accesses & 0 leaks on `RPMRC_OK`, `RPMRC_FAIL`, and `RPMRC_NOKEY`. |
| `qro` `main` | `943172c` | `0004-openpgp-parser-fix-the-signature-expiration-time-che.patch` | QRO-02 | **PASS** | Exact `u64` RFC 4880 relative expiration check (`<=`), `0` = never, v3 future check, safe `u32::MAX` saturation, `pgpPrtParams` overflow-tested. |
| `qro` `main` | `12ebc13` | `0005-openpgp-parser-reject-more-signatures-before-they-re.patch` | QRO-03 | **PASS** | Rejects `pkey_alg = 3`, critical `SIGNER_USER_ID` (`0x80 \| 28`), and `> 65535`-byte packets in `parse()`, keeping GnuPG 2.4 critical subpacket `3` valid. |
| `qro` `main` | `f01f462` | `0006-rpm-parser-require-single-strings-for-the-package-na.patch` | QRO-04 | **PASS** | `count != 1` check on tags `1000/1001/1002/1021/1022` provably eliminates embedded NULs while preserving 1-element `StringArray` and real RPMs. |
| `qro` `main` | `fcbe04d` | `0007-openpgp-parser-fix-Reader-read_bytes.patch` | QRO-05 | **PASS** | Fixes slice-copy bug in `Reader::read_bytes`; leaves reader intact on callback failure or trailing bytes. |

---

## 2. Detailed Hostile Review of `qubes-notification-proxy` (`main` & `release4.3`)

### 2.1 Commit `1bd7f74` (`main`) / `584e640` (`r4.3`) — ID Map Consistency (`QNP-02`)

**Files touched:** `src/lib.rs`, `src/maps.rs`, `tests/dbus_proxy.rs`

#### What Was Verified Sound
1. **`translate_host_id(0)` fix (`src/lib.rs:583` on `main`, `511` on `r4.3`):** Changing `None => Some(0)` to `None => None` ensures a broadcast `ActionInvoked(0, ...)` signal is dropped rather than forwarded to every connected qube as guest notification ID `0`.
2. **`xfce4-notifyd` active replacement reusing the SAME `HostId`:** In normal operation on Qubes R4.3, `xfce4-notifyd` returns `OUT_id = replaces_id` when replacing a still-active notification. In `Maps::bind(guest, host)` (`src/maps.rs:62-73`):
   ```rust
   if let Some(old_host) = self.guest_to_host_map.insert(guest, host) {
       if old_host != host {
           self.host_to_guest_map.remove(&old_host);
       }
   }
   if let Some(old_guest) = self.host_to_guest_map.insert(host, guest) {
       if old_guest != guest {
           self.guest_to_host_map.remove(&old_guest);
       }
   }
   ```
   The `old_host != host` and `old_guest != guest` guards prevent self-removal when `(guest, host)` is re-bound to the identical pair. Because `MockDaemon` in `tests/dbus_proxy.rs` always increments `last_id` and never reuses `replaces_id`, we ran an explicit test (`xfce4_notifyd_same_host_id_reuse_works` in `verify-gemini-rust/adversarial-qnp-results.log`) confirming same-`HostId` replacement preserves bidirectional lookup and subsequent `remove_host_id`.
3. **Expired replacement receiving a NEW `HostId`:** When `H1` expired just before `Notify(replaces_id = H1)` arrived so the daemon returns `H2 != H1`, `Maps::bind(G, H2)` removes `H1` from `host_to_guest_map`. A late `NotificationClosed(H1)` now returns `None` from `remove_host_id(H1)` instead of panicking on `assert_eq!` or prematurely dismissing `G` while `H2` is active on screen.

#### Concrete Defects & Edge Cases Found
1. **[Incomplete Fix — Panic + Post-Unwind Map Corruption] `Maps::next_id(id, None)` skips `self.bind()` (`src/maps.rs:75-96`):**
   - When `guest_id` is `None` (`replaces_id == 0`, every new notification), `Maps::next_id` still executes:
     ```rust
     assert!(self
         .guest_to_host_map
         .insert(last_id, id.0.into())
         .is_none());
     assert!(
         self.host_to_guest_map
             .insert(id.0.into(), last_id)
             .is_none(),
         "notification daemon reused an ID without telling us"
     );
     ```
   - **Reachability:** `owner_changed_handle` (`NameOwnerChanged`), `closed_stream_handle` (`NotificationClosed`), and `send_notification` (`notify().await`) run in separate `tokio::task::spawn_local` tasks on the `LocalSet`. If `xfce4-notifyd` exits after its 10-minute idle timeout (or restarts) and is D-Bus auto-activated by a new `Notify(replaces_id = 0)`, it resets its ID counter to `1`; if `notify().await` resolves on the `LocalSet` before `owner_changed_handle` processes `NameOwnerChanged` (or if an ID-recycling daemon reuses a closed `HostId` before `closed_stream_handle` runs), `next_id(HostId(1), None)` hits the `assert!` and **panics**.
   - **Impact (Empirically Proven in `adversarial-qnp-results.log`):**
     1. The panic unwinds only the spawned `send_notification` task on `LocalSet`, so `notification-proxy-server` never sends a `ReplyMessage` for that `sequence`, stranding the calling application's oneshot channel in `notification-proxy-client`'s `ServerInner.map` forever.
     2. Because `guest_to_host_map.insert(last_id, id.0)` and `host_to_guest_map.insert(id.0, last_id)` already mutated both `BTreeMap`s *before* `.is_none()` panicked, `RefCell<Maps>` is left permanently corrupted after unwind: `guest_to_host_map` holds **both** `old_guest -> H` and `last_id -> H`, while `host_to_guest_map` holds only `H -> last_id`. Removing `H` later leaves `old_guest -> H` permanently dangling in `guest_to_host_map`.
   - **Minimal Fix:** Replace lines 86-95 of `src/maps.rs` with `self.bind(last_id, id.0);`.

2. **[Concurrency Edge Case] Unknown/closed `replaces_id != 0` colliding with a concurrently allocated `GuestId` (`src/lib.rs:616-620, 778`):**
   - When `replaces_id != 0` is already closed (so `lookup_guest_id` returns `None` and `host_id_num = 0`), `send_notification` still passes `Some(guest_id)` to `next_id(id, guest_id)`.
   - Sequentially, this is **desirable** for FreeDesktop Desktop Notifications Spec v1.2 compatibility (*"If `replaces_id` is not 0, the returned value is the same value as `replaces_id`"*).
   - However, with up to 8 concurrent notifications in flight (`MAX_IN_FLIGHT = 8`), if Task 1 (`replaces_id = 0`) allocates `GuestId(2)` while Task 2 (`replaces_id = 2`, which saw `host_id = None` before `.await`) is awaiting D-Bus `notify(0)`, Task 2's `next_id(H2, Some(GuestId(2)))` calls `bind(2, H2)`, silently evicting Task 1's live `H1` from `host_to_guest_map` and returning `GuestId(2)` to both callers (`unknown_replaces_id_clobbers_concurrent_new_notification_guest_id` in `adversarial-qnp-results.log`).
   - **Mitigation (optional):** If `host_id.is_none()` before `.await` and `maps.lookup_guest_id(g).is_some()` *after* `.await` (meaning a concurrent `replaces_id = 0` notification claimed `g` in the interim), fall back to `None` so `next_id` allocates a fresh `GuestId` instead of clobbering the concurrent notification.

---

### 2.2 Commit `31c9acb` (`main`) / `9a03f82` (`r4.3`) — In-Flight Concurrency & Allocation Limits (`QNP-01`)

**Files touched:** `src/bin/notification-proxy-server.rs`, `src/lib.rs`, `tests/dbus_proxy.rs`

#### Semaphore Lifecycle & Dom0 Resource Protection (Verified Sound)
1. **Permit drop across all server exit/error/panic paths (`src/bin/notification-proxy-server.rs:136-190`):**
   - `UnexpectedEof` on `stdin.read_u32_le()` or `stdin.read_exact()`: `break` drops the local `OwnedSemaphorePermit` immediately.
   - `Err(_)` from `emitter.send_notification(...)`: serialized as `DBusError` or `UnknownError`, written via `stdout.transmit(&*data).await`, then `drop(permit)` runs.
   - Task unwind/panic inside `spawn_local`: `permit` is captured by value inside the `async move` generator; unwinding drops all captured locals, releasing the permit back to `Semaphore` without poisoning.
2. **Why holding `permit` across `stdout.transmit(&*data).await` is mandatory on the server:**
   - If `drop(permit)` executed *before* `stdout.transmit(&*data).await`, a malicious qube that stopped reading `server.stdout` while continuing to write to `server.stdin` would cause every completed `Notify` task to release its permit and pile up unboundedly on `MessageWriter`'s `Mutex<Stdout>`, defeating `MAX_IN_FLIGHT` in `dom0`. Holding `permit` until `stdout.transmit` finishes guarantees `dom0` holds at most `MAX_IN_FLIGHT = 8` tasks regardless of guest behavior.
3. **`sanitize_str` capacity cap (`src/lib.rs:373`) & `MAX_ACTIONS = 16` (`src/lib.rs:192, 634`):**
   - Initial `String::with_capacity` is capped at `(1000 + 1) * 500 = 500,500` bytes while allowing normal `Vec` growth if multi-byte UTF-8 characters (`\u{FFFD}` or 4-byte code points) exceed 1 byte/char.
   - `MAX_ACTIONS = 16` (`32` strings) comfortably accommodates all standard FreeDesktop applications while stopping thousand-button `GtkButton` floods in `xfce4-notifyd`. *(Bisect note: commit `31c9acb` precedes `978e7e3` `QNP-04`, so at commit `31c9acb` alone >16 actions triggers `UnknownError` -> `todo!()` in the client; at branch tip `3f4db6d` / `afcb548` both commits are present and the client returns `org.freedesktop.DBus.Error.Failed`.)*

#### Newly Reachable Regression: 4-Party Bidirectional Pipe + Client `Mutex<ServerInner>` Deadlock
- **Root Cause (`src/bin/notification-proxy-client.rs:10-15, 198-213, 295-345` + `src/bin/notification-proxy-server.rs:139-189`):**
  `notification-proxy-client.rs` stores both `out: tokio::io::Stdout` and `map: HashMap<u64, Sender<...>>` inside a single FIFO `tokio::sync::Mutex<ServerInner>`, and `Server::notify` holds `self.0.lock().await` across `guard.out.write_all(&*data).await`.
  Once `notification-proxy-server` stops reading `server.stdin` at `MAX_IN_FLIGHT = 8`:
  1. Notifications `0..8` fill the server's 8 permits; Notification `#8` blocks inside `guard.out.write_all` holding `ServerInner` `Mutex`, and Notifications `#9..` queue behind it in `tokio::sync::Mutex`'s FIFO wait list.
  2. When 1 server notification completes and writes `ReplyMessage::Id` to `server.stdout -> client.stdin`, Notification `#8` finishes writing and Notification `#9` immediately acquires `ServerInner` `Mutex` (FIFO) and blocks on `client.stdout -> server.stdin`. Meanwhile, `client_server`'s `stdin` reader loop reads `ReplyMessage::Id` and **blocks at `server.lock().await`**, completely halting all further reads from `client.stdin`.
  3. If >64 KiB of signals/replies (`ActionInvoked` / `Dismissed`) accumulate in `server.stdout -> client.stdin` during that window, `invoked_stream_handle` / `closed_stream_handle` blocks inside `MessageWriter::transmit` holding `Mutex<Stdout>`, which in turn blocks `stdout.transmit(&*data).await` in all 8 in-flight `send_notification` tasks **before `drop(permit)`**—forming a permanent 4-party Coffman deadlock cycle even after the host notification daemon becomes completely idle/responsive.
- **Empirical Verification (`verify-gemini-rust/deadlock-pre-vs-post.log` & `adversarial-qnp-results.log`):**
  - Normal burst of 12 x 256 KiB image notifications without simultaneous >64 KiB reverse-pipe saturation: **recovers cleanly (`ok`)**.
  - Combined burst (12 x 512 KiB notifications) + >64 KiB `ActionInvoked` signals while slow daemon releases permits:
    - `pre-QNP-01` (`1bd7f74`): `OUTCOME: Ok("ALL_12_COMPLETED")`
    - `post-QNP-01` (`31c9acb`): `OUTCOME: Err(Elapsed(()))` (deadlocked)
  - Scope of impact: Stalls only that single qube's notification proxy (`dom0` stays bounded at 8 tasks; other qubes are unaffected; `SUMMARY.md` partially notes stalling if a qube stops reading replies while blocked writing, though here the unmodified `notification-proxy-client` itself stops reading replies).
- **Recommended Client-Side Fix:** In `src/bin/notification-proxy-client.rs`, decouple `out: tokio::sync::Mutex<tokio::io::Stdout>` from `map: std::sync::Mutex<HashMap<u64, Sender<...>>>`: insert `(id, sender)` into `map` *before* awaiting `out.lock().await` / `write_all`, so `client_server`'s `stdin` reader loop never waits behind a blocked `stdout` writer.

---

### 2.3 Commit `35a0d5f` (`main`) / `44c1334` (`r4.3`) — Single-Line Summary & Action Labels (`QNP-06`)

**Verdict: PASS.**
- Verified `sanitize_single_line` (`src/lib.rs:415-421` on `main`, `346-352` on `r4.3`) against `/srv/qubes-lab/repos/qubes-linux-utils/qrexec-lib/unicode-allowlist-table.c`:
  - `qubes_pure_code_point_safe_for_display` excludes ASCII control characters (`< 0x20`, `0x7F`), `U+0085` (`NEL`), `U+2028` (`LINE SEPARATOR`), `U+2029` (`PARAGRAPH SEPARATOR`), and bidi overrides (`U+202A..U+202E`), replacing them with `U+FFFD`.
  - `sanitize_str` normalizes `\r\n` and `\r` to `\n`, and `sanitize_single_line` takes the first `1000` characters (strictly before any synthetic line-wrap `\n` inserted at character `1000`) and maps `\n` to `' '`.
  - The intermediate `sanitize_str` buffer is dropped before `self.notification_proxy.notify(...).await`. Multi-line notification `body` behavior is preserved.

---

### 2.4 Commit `978e7e3` (`main`) / `be9692b` (`r4.3`) — Client `UnknownError` Handling & Vendor Categories (`QNP-04`)

**Verdict: PASS.**
- Replaces `ReplyMessage::UnknownError { sequence: _ } => todo!()` in `src/bin/notification-proxy-client.rs` with clean `oneshot` error delivery (`org.freedesktop.DBus.Error.Failed: "The notification was rejected"`), keeping the guest agent alive for subsequent notifications.
- Widens `category[1..]` in `src/lib.rs` to `b'a'..=b'z' | b'0'..=b'9' | b'.' | b'-'`, accepting standard categories (`im.received`, `transfer.complete`) and FreeDesktop Desktop Notifications Spec v1.2 vendor categories (`x-gnome.music`, `x-canonical-private-synchronous`, `x-example.ipv6`).
- **Non-blocking compatibility notes (pre-existing behavior, not regressions):**
  1. Categories containing uppercase ASCII (`"X-KDE-..."`), underscores (`"x-app_name.event"`), or an empty string (`""`) still cause `send_notification` to reject the notification with `org.freedesktop.DBus.Error.Failed` rather than stripping the invalid `category` hint; unlike upstream, they no longer crash `notification-proxy-client`.
  2. `.expect("task died")` on `oneshot::Sender::send` matches the adjacent `Id` and `DBusError` arms, though `let _ = ...send(...)` across all reply arms would avoid panicking if a guest D-Bus caller disconnects while `dom0` is still processing its `Notify` call.

---

### 2.5 Commit `3f4db6d` (`main`) / `afcb548` (`r4.3`) — Category String Hint & Boolean Hints (`QNP-05`) + Commit `1fb63ba` (`r4.3` Build Fix)

**Verdict: PASS (both `main` and `r4.3`).**
- `hints.insert("category", Value::from(untrusted_category.as_str()))` emits D-Bus signature `"s"` instead of `"ay"` (`Value::from(&[u8])`), matching Desktop Notifications Spec v1.2 Table "Standard Hints".
- `Value::Bool(b)` matching on `"suppress-sound"`, `"transient"`, and `"resident"` in `src/bin/notification-proxy-client.rs` works identically with `main`'s custom `Hints<'_>` visitor (`src/hints.rs`) and `r4.3`'s `HashMap<String, Value<'_>>` because `zvariant::Value`'s `Deserialize` unwraps D-Bus `v` variants directly into `Value::Bool(b)`. Non-boolean hint values log and ignore safely instead of forcing `true` or failing deserialization.
- Commit `1fb63ba` on `r4.3` removes only the unreferenced private `struct Hints` in `src/bin/notification-proxy-client.rs` (`dead_code` under `-D warnings`).

---

## 3. Detailed Hostile Review of `qubes-rpm-oxide` (`main`)

### 3.1 Commits `5775d2e` & `90187a0` — Build Fixes (`TagData::as_bytes_mut` & `MAX`/`MIN`)

**Verdict: PASS (both commits).**
- **`5775d2e` (`rpm-parser/src/tagdata.rs`):** Removing `std::mem::forget(slice)` on `slice: &'a mut [TagData]` eliminates the `forgetting_references` warning with zero runtime behavioral change (and actually removes a redundant move of `slice` after `as_mut_ptr()`). *(Minor pre-existing Miri note: line 56 still evaluates `(slice.as_mut_ptr(), slice.len())` left-to-right, where calling `slice.len()` shared-reborrows `slice` after `as_mut_ptr()`; swapping to `(slice.len(), slice.as_mut_ptr())` would make it clean under strict Stacked Borrows as well, though this is pre-existing upstream code.)*
- **`90187a0`:** Pure mechanical replacement of deprecated `max_value()` / `min_value()` with `MAX` / `MIN` across 5 files; identical types and integer bounds.

---

### 3.2 Commit `fe26b7d` — FFI Memory Leak Fix in `RpmKeyring::validate_sig()` (`QRO-01`)

**Files touched:** `rpm-crypto/src/digests.rs`, `rpm-crypto/src/signatures.rs`, `rpm-crypto/src/transaction.rs`, `rpm-crypto/tests/validate_sig_leak.rs`

**Verdict: PASS.**
- **FFI Ownership, Lifetime & Drop-Order Audit:**
  - `validate_sig(&self, sig: Signature)` continues to consume `sig: rpm_crypto::Signature` by value, keeping both `sig.sig` (`RawSignature` = `*mut RpmPgpDigParams`) and `sig.ctx` (`DigestCtx` = `*mut ExternDigestCtx`) alive for the entire duration of `qubes_rpm_rpmKeyringVerifySig(self.0, sig.sig.as_ptr(), sig.ctx.as_ptr())`. Use-after-free during the C call is impossible.
  - In C `librpm` (`rpmKeyringVerifySig` in both `rpm-sequoia` and legacy backends), `sig` is read-only and `ctx` is duplicated via `rpmDigestDup(ctx)` before finalization, so `librpm` never frees either pointer on any return path.
  - When `validate_sig` returns, `sig` drops `sig.sig` (`pgpDigParamsFree`) and `sig.ctx` (`rpmDigestFinal(ctx, NULL, NULL, 0)`) exactly once. `DigestCtx::clone()` (`rpmDigestDup`) and `DigestCtx::finalize()` (`mem::forget(self)` + `rpmDigestFinal`) do not alias `sig.ctx`.
- **Independent Valgrind Verification on `RPMRC_OK` and `RPMRC_FAIL` (`verify-gemini-rust/valgrind-rpmcanon-ok-and-fail.log`):**
  - Because `validate_sig_leak.rs` only exercises `RPMRC_NOKEY` (empty keyring), we ran `rpmcanon-post` under `valgrind --leak-check=full --errors-for-leak-kinds=definite --freelist-vol=0` with imported Fedora 41 + Qubes R4.3 signing keys on both **valid signed RPMs (`RPMRC_OK = 0`)** and **header-corrupted signed RPMs (`RPMRC_FAIL = 2`, `"Signature forged!"`)** on Fedora 41 (`rpm 4.20.1`, `rpm-sequoia 1.7.0`) and Fedora 44 (`rpm 6.0.2`, `rpm-sequoia 1.10.3`):
    - Fedora 41 valid (`exit=0`) & corrupted (`exit=1`): `definitely lost: 0 bytes`, `indirectly lost: 0 bytes`, `ERROR SUMMARY: 0 errors from 0 contexts`.
    - Fedora 44 valid (`exit=0`) & corrupted (`exit=1`): `definitely lost: 0 bytes`, `indirectly lost: 0 bytes`, `ERROR SUMMARY: 0 errors from 0 contexts`.

---

### 3.3 Commit `943172c` — OpenPGP Signature Expiration & V3 Future-Timestamp Check (`QRO-02`)

**Files touched:** `openpgp-parser/src/signature.rs`, `data/eddsa-expiring.asc`, `rpm-crypto/tests/expiring_signature.rs`

**Verdict: PASS.**
- **RFC 4880 §5.2.3.10 Semantics & Subpacket Ordering:**
  - `process_subpacket` records raw `validity` (`SUBPACKET_SIG_EXPIRATION_TIME`) and `creation_time` (`SUBPACKET_CREATION_TIME`) while still rejecting duplicate subpackets with `Error::IllFormedSignature`. Evaluating both *after* the hashed-subpacket loop makes validation independent of subpacket order and ensures missing `SUBPACKET_CREATION_TIME` always returns `Error::NoCreationTime`.
  - `None | Some(0) => None` implements RFC 4880 §5.2.3.10 ("If this is not present or has a value of zero, it never expires").
  - `if timestamp != 0 && creation_time > timestamp` now applies uniformly to both v3 and v4 signatures.
- **`u32` Overflow, Saturation & Boundary Edge Cases:**
  - `let expiration_time = u64::from(creation_time) + u64::from(validity);` cannot overflow `u64` (`max = 0x1_FFFF_FFFE`), even in debug builds with overflow checks enabled.
  - `if timestamp != 0 && expiration_time <= u64::from(timestamp)` runs in `u64` **before** clamping to `u32::MAX`, preventing false `SignatureExpired` errors if `timestamp == u32::MAX` while `creation_time + validity > u32::MAX`, and matching `sequoia-openpgp`'s half-open validity interval `[creation_time, creation_time + validity)`.
  - Clamping `SigInfo.expiration_time` via `core::cmp::min(expiration_time, u64::from(u32::MAX)) as u32` preserves the public `Option<u32>` struct field type and is exact for all system clocks accepted by `load_signature` (`secs < u32::MAX`).
  - **FFI differential check on `u32` overflow:** Tested synthetic v4 EdDSA signatures with `(created = 1704067200, validity = 0xFFFFFFFF)`, `(created = 1704067200, validity = u32::MAX - 1704067200 + 1)`, and `(created = 0xFFFFFFFF, validity = 1)` against `pgpPrtParams` on Fedora 41 and Fedora 44: all returned `pgpPrtParams = 0` (no panic at `rpm-crypto/src/signatures.rs:30`).

---

### 3.4 Commit `12ebc13` — Pre-RPM OpenPGP Signature Filtering (`QRO-03`)

**Files touched:** `openpgp-parser/src/signature.rs`, `rpm-crypto/tests/parser_differentials.rs`

**Verdict: PASS.**
- Rejects deprecated `OPENPGP_PUBLIC_KEY_LEGACY_RSA_SIGN_ONLY` (`3`), critical `SUBPACKET_SIGNER_USER_ID` (`0x80 | 28`, required by RFC 4880 §5.2.3.1 because `openpgp-parser` ignores its contents), and slices with `data.len() > 0xFFFF` in `signature::parse()`.
- **No false-positive regressions on real signatures:** Critical `SUBPACKET_SIG_EXPIRATION_TIME` (`0x80 | 3`, emitted by default by GnuPG 2.4!) and critical `SUBPACKET_FINGERPRINT` (`0x80 | 33`) remain accepted, and all 51 real Fedora 41 + Qubes R4.3 RPMs canonicalize byte-identically.
- **Minor non-blocking observations:**
  1. `if data.len() > 0xFFFF` is checked in `pub fn parse()`, which protects `rpm_crypto::Signature::parse()` and `sigparse`, but is not checked inside `pub fn read_signature(reader, ...)` if an external library caller invokes `read_signature` directly.
  2. `rpm-crypto/src/signatures.rs:30` retains `assert!(r == 0, "we accepted a signature RPM rejected")`. On Fedora 41 and Fedora 44 (`rpm-sequoia`), we verified `pgpPrtParams` accepts non-UTF-8/empty non-critical `SIGNER_USER_ID`, critical `FINGERPRINT` (`0x80 | 33`), critical `CREATION_TIME` (`0x80 | 2`), and 1-bit MPIs (`pgpPrtParams = 0`), so `assert!(r == 0)` cannot fire there; on non-Sequoia builds (`debian/` with legacy `rpmpgp_legacy`) a critical `SUBPACKET_FINGERPRINT` (`0x80 | 33`) could still be rejected by C `pgpPrtParams`.

---

### 3.5 Commit `f01f462` — Scalar String Requirement for Package Identity Tags (`QRO-04`)

**Files touched:** `rpm-parser/src/header/immutable.rs`, `rpm-writer/tests/scalar_string_tags.rs`

**Verdict: PASS.**
- **Mathematical NUL-elimination proof:** In `rpm-parser/src/header/common.rs:153-166`, string-class tags (`TagType::String`, `StringArray`, `I18NString`) scan `reader.as_untrusted_slice()` byte-by-byte, decrementing `dup_count` on each `0` byte and breaking immediately when `dup_count == 0`. Enforcing `tag_data.count() == 1` on tags `1000` (`NAME`), `1001` (`VERSION`), `1002` (`RELEASE`), `1021` (`OS`), and `1022` (`ARCH`) guarantees `body` stops at the first `0` byte (`len >= 1`), so `&body[..body.len() - 1]` cannot underflow and cannot contain embedded NUL bytes.
- **Valid RPM header compatibility:** Standard `TagType::String` (`count == 1`) and 1-element `TagType::StringArray` (`count == 1`) both remain accepted; verified byte-identical across 51 real Fedora 41 and Qubes R4.3 RPMs.

---

### 3.6 Commit `fcbe04d` — Fix `Reader::read_bytes()` (`QRO-05`)

**Files touched:** `openpgp-parser/src/buffer.rs`

**Verdict: PASS.**
- Binding `let mut reader = Self { untrusted_buffer };` and checking `if !reader.is_empty()` fixes the `Copy`-slice bug where `untrusted_buffer` stayed non-empty for all `len > 0`. On `len > self.len()`, callback `Err`, or unconsumed bytes inside `reader`, `self.untrusted_buffer` remains unmodified, matching `Reader::read_all` and `Reader::read`.
