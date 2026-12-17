# Lead: qubes-notification-proxy (Arch/NixOS) Cargo.lock pins unsound tokio/rustix/event-listener, unmaintained <email>, and vulnerable <email>

- **Plausible severity:** Low (dependency soundness and lockfile hygiene on the untrusted-qube -> dom0/GUI-domain notification boundary)
- **Detected by:** `cargo audit` and `osv-scanner`
- **Known-finding check:** 0 matches for `RUSTSEC-2026-0386`, `RUSTSEC-2026-0486`, `RUSTSEC-2026-0649`, `RUSTSEC-2026-0650`, `RUSTSEC-2026-0659`, or `RUSTSEC-2025-0141` in `/srv/qubes-lab/tracker/advisories/` (Advisory 35 audited `qubes-notification-proxy` source code, not its lockfiles).

## Code reference

- Repository 1: `QubesOS/qubes-notification-proxy` (`main` `b8c3dd971f21`)
  - `archlinux/Cargo.lock`: `<email>` (`RUSTSEC-2026-0386`: `AsyncFd::new` I/O safety violation), `<email>` (`RUSTSEC-2026-0486`: xattr zero-length buffer uninit), `<email>` (`RUSTSEC-2025-0141`: unmaintained; used directly to deserialize untrusted guest wire messages in `src/bin/notification-proxy-server.rs:35` and `src/lib.rs:773,806`), plus yanked `<email>` / `<email>`.
- Repository 2: `CertainLach/nixos-qubes` (`trunk` `d50ecf2185ed`)
  - `pkgs/by-name/qu/qubes-notification-proxy/Cargo.lock`: `<email>` (`RUSTSEC-2026-0649`, `RUSTSEC-2026-0650`, `RUSTSEC-2026-0659`), `<email>` (`RUSTSEC-2026-0386`), `<email>` (`RUSTSEC-2026-0486`), `<email>` (`RUSTSEC-2026-0221`), `<email>` (`RUSTSEC-2026-0190`), `<email>` (`RUSTSEC-2025-0141`).

## Data path from the other qube

- `notification-proxy-server` runs in `dom0` (or `sys-gui`) and reads untrusted notification messages from guest qubes over qrexec/stdio using `tokio` async I/O and `<email>`, then forwards them over D-Bus via `zbus` (which pulls `zvariant`, `event-listener`, `rustix`, and transitively `serde_json`).
- While `qubes-notification-proxy` itself does not directly call `serde_json::Value` or `rustix` xattr APIs (reducing immediate exploitability of those transitive crates), `<email>` is unmaintained on a direct untrusted-qube-to-dom0 parsing boundary, and `tokio`'s I/O reactor handles every incoming guest qrexec pipe.

## Threat-model placement

- **Attacker & controlled input:** Any guest qube sending crafted notification frames to `dom0` / `sys-gui`.
- **Boundary crossed:** Guest qube -> `dom0` / GUI domain notification daemon.
- **Precondition:** Building `qubes-notification-proxy` from the pinned Arch Linux or NixOS `Cargo.lock` files (Fedora RPMs use Fedora-packaged crates).

## Minimal defensive reproduction idea

1. Run `cargo audit -f archlinux/Cargo.lock` in `qubes-notification-proxy` and `cargo audit -f pkgs/by-name/qu/qubes-notification-proxy/Cargo.lock` in `CertainLach/nixos-qubes` to reproduce the advisory list.
2. Check with `cargo tree -i tokio -i serde_json -i bincode` whether any transitive dependency path invokes `AsyncFd::new` or `serde_json::Value` on guest-controlled notification fields.
3. Defensive remediation: refresh both `Cargo.lock` files to patched `tokio`, `rustix`, `serde_json`, `anyhow`, `event-listener`, and non-yanked `serde`, and track migration off unmaintained `<email>`.
