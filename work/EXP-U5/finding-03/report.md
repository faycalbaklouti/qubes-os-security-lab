# Finding 03: Shipped R4.3.2 `icon-receiver` (`qubes-gui-daemon` `release4.3` `4.3.20`) is missing the per-qube connection limit backport (`#11202`), allowing unbounded 16 MiB icon buffers in dom0

Upstream `QubesOS/qubes-gui-daemon` fixed `qubes-issues#11202` on `main` in commit `7ca6dd713b5a` (`"icon-receiver: limit connections per qube"`, `MAX_CONNECTIONS_PER_DOMAIN = 2`, 2026-10-25), while its companion commit `c094093c1523` (`"icon-receiver: convert icons with numpy"`, committed 34 seconds later) was cherry-picked onto `release4.3` as `2e88c4f`. Because `7ca6dd713b5a` was omitted from `release4.3`, shipped Qubes OS 4.3.2 (`qubes-gui-daemon-4.3.20-1.fc41`) still allows any single qube to open unbounded concurrent `qubes.WindowIconUpdater` connections to dom0's `icon-receiver`, each holding up to `16 MiB` (`2048 x 2048 x 4` bytes) in dom0 memory.

## Affected component and version

- `qubes-gui-daemon-4.3.20-1.fc41` (`window-icon-updater/icon-receiver`, SHA-256 `cd401f401a9c167bfb5c0aa2603b0fd3e7d1f008acf51cf021be879f2e2be566` on live R4.3.2 dom0, matching `origin/release4.3` `0542143e1b`)
- Configuration: default (`/etc/qubes/policy.d/90-default-gui-daemon.policy`: `qubes.WindowIconUpdater * @anyvm dom0 allow`; `/etc/qubes-rpc/qubes.WindowIconUpdater -> /var/run/qubes/icon-receiver.sock`)

## Root cause

1. In `qubes-gui-daemon` `release4.3` (`4.3.20-1.fc41`), `IconReceiver.handle_client()` (`window-icon-updater/icon-receiver:341-378`) accepts connections on `/var/run/qubes/icon-receiver.sock` without tracking or limiting concurrent connections per source qube.
2. For each connection, `retrieve_icon_for_window()` calls `qubesimgconverter.Image.get_from_stream_async(reader, 2048, 2048)`, which awaits `reader.readexactly(width * height * 4)` (up to `16,777,216` bytes = `16 MiB` per connection). By sending `2048 2048\n` and `16 MiB - 1` bytes while keeping connections open, a single qube can pin `N x 16 MiB` in dom0's `icon-receiver` process.
3. On `main` (R4.4), commit `7ca6dd713b5af054039f19c5e400eafe5db53caf` enforces `MAX_CONNECTIONS_PER_DOMAIN = 2` (one persistent `icon-sender` connection plus one slot for reconnect races) with rate-limited refusal logging, but was not cherry-picked to `release4.3`.

## Threat-model placement and severity

- Attacker: any running qube (`@anyvm`, unprivileged user via `qrexec-client-vm dom0 qubes.WindowIconUpdater`).
- Boundary crossed: untrusted guest qube -> dom0 `icon-receiver` memory exhaustion (availability/DoS).
- Severity: **LOW** (`[bug:low]`, outside the QSB bar; backport gap on `release4.3` for upstream `#11202`).

## Minimal maintainer-view fix

Cherry-pick upstream commit `7ca6dd713b5af054039f19c5e400eafe5db53caf` onto `release4.3` (`patch/qubes-gui-daemon-icon-receiver-conn-limit-release4.3.patch`), which applies cleanly with zero conflicts on `origin/release4.3` (`0542143e1b`).

## Verification (`poc/verify_icon_receiver_limit.py`, `poc/verify_icon_receiver_limit.log`)

Bounded defensive socket test against the exact `release4.3` (`v4.3.20`) `window-icon-updater/icon-receiver` before and after cherry-picking `7ca6dd713b5a` over a real `AF_UNIX` socket:
- **Before (`origin/release4.3` `0542143e1b`):** `active_concurrent_from_untrusted_vm=5/5` (all 5 concurrent unfinished-icon connections from `untrusted-vm` remain accepted simultaneously).
- **After (`release4.3` + `7ca6dd713b5a`):** `LOG:WARNING:refusing connections from untrusted-vm: it already has 2`, `active_concurrent_from_untrusted_vm=2/5`, while a second domain (`work-vm`) still connects and caches icons normally (`work_vm_ok=True`) and `untrusted-vm` reconnects cleanly after closing its earlier connections (`reconnect_after_close_ok=True`).

## Duplicate check

- Tracker advisories `01..65`: Phase 1 / second-pass `F4` (`qubes-gui-daemon.patch` patch 11/15) covered a different bug in `icon-receiver` (`2048x2048` `ChangeProperty` exceeding Xorg's `4,194,303` 4-byte max request length). No advisory in `01..65` covers the missing `release4.3` backport of `7ca6dd713b5a` (`MAX_CONNECTIONS_PER_DOMAIN = 2`).
- Upstream: fixed on `main` (`7ca6dd713b5a` for `QubesOS/qubes-issues#11202`), unbackported on `release4.3` (`qubes-gui-daemon-4.3.20-1.fc41`).
