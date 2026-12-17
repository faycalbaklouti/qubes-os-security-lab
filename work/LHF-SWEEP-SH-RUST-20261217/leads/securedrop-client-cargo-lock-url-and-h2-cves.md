# Lead: freedomofpress/securedrop-client Cargo.lock exposes reachable <email> stack overflow (RUSTSEC-2026-0592) and <email> DoS (RUSTSEC-2026-0258) in sd-proxy

- **Plausible severity:** Medium (cross-qube crash / availability DoS across the `sd-app -> sd-proxy` qrexec boundary and remote server `-> sd-proxy`)
- **Detected by:** `cargo audit` (`RUSTSEC-2026-0592`, `RUSTSEC-2026-0258`, `RUSTSEC-2026-0386`) and `osv-scanner`
- **Known-finding check:** 0 matches for `RUSTSEC-2026-0592`, `RUSTSEC-2026-0258`, or `Cargo.lock` in `/srv/qubes-lab/tracker/advisories/` (Advisory 55 patched `proxy/src/main.rs` and `config_qubesdb.rs` without auditing `Cargo.lock`).

## Code reference

- Repository: `freedomofpress/securedrop-client` (`main` `72630be6f5c6`)
- Lockfile: `Cargo.lock` pinning `<email>`, `<email>`, `<email>`
- Boundary entry point: `proxy/src/main.rs:241-315`
  - Lines `276-287`:
    ```rust
    let origin = Url::parse(&origin)?;
    let url = origin.join(&incoming_request.path_query)?;
    if url.origin() != origin.origin() {
        bail! {"request would escape configured origin"}
    }
    ```
  - Lines `290-315`: constructs `reqwest::Client` (backed by `<email>`) with attacker-controlled `Duration::from_secs(incoming_request.timeout)` (no upper bound) and sends requests over Tor SOCKS5h.

## Data path from the other qube

1. The `securedrop-proxy` Rust binary runs in `sd-proxy` as the Qubes RPC service `securedrop.Proxy`.
2. `sd-app` sends a JSON-serialized `IncomingRequest` on stdin (capped at `STDIN_LIMIT = 5_000_000` bytes, line 37).
3. `incoming_request.path_query` is passed directly to `origin.join(&incoming_request.path_query)` (line 279). Because `Url::join` parses an absolute URL when given a scheme prefix, an untrusted `path_query` beginning with repeated `blob:` schemes produces a nested `blob:` `Url`.
4. Line 285 immediately calls `url.origin()` on that untrusted `Url`. In pinned `<email>` (`RUSTSEC-2026-0592`), `Url::origin()` recurses once per nested `blob:` prefix, causing a stack overflow abort inside `sd-proxy`.
5. Separately, `reqwest` uses `<email>` (`RUSTSEC-2026-0258`: unbounded empty HTTP/2 `DATA` frames), allowing a compromised upstream HTTP/2 endpoint to burn CPU inside `sd-proxy` for the duration of `incoming_request.timeout` (unbounded `u64` from `sd-app`).
6. Also note `<email>` carries unsoundness warning `RUSTSEC-2026-0386` (`AsyncFd::new`). The two `<email>` advisories (`RUSTSEC-2026-0650`, `RUSTSEC-2026-0659`) are **not** directly reachable via `IncomingRequest` because it deserializes a typed struct with `String` map keys rather than `serde_json::Value` or `bool` map keys.

## Threat-model placement

- **Attacker & controlled input:** Compromised `sd-app` qube controlling `incoming_request.path_query` and `incoming_request.timeout` over qrexec stdin; or compromised remote SecureDrop server / Tor exit controlling HTTP/2 response frames.
- **Boundary crossed:** `sd-app -> sd-proxy` (qrexec RPC) and remote network -> `sd-proxy`.
- **Precondition:** `securedrop-proxy` built with the repository's committed `Cargo.lock`.

## Minimal defensive reproduction idea

1. Build `proxy` against its committed `Cargo.lock` in an isolated container (`SD_PROXY_ORIGIN=https://example.onion DISABLE_TOR=1`).
2. Feed a benign JSON `IncomingRequest` over stdin whose `path_query` contains a deeply nested `blob:` prefix (within the 5 MB stdin limit) and observe whether the process terminates with SIGSEGV/stack overflow rather than returning an `ErrorResponse` JSON on stderr.
3. Verify that updating `url` (to the patched release fixing `RUSTSEC-2026-0592`), `h2` (fixing `RUSTSEC-2026-0258`), and `tokio` (fixing `RUSTSEC-2026-0386`) in `Cargo.lock`—and rejecting non-relative `path_query` values before `origin.join()` plus capping `timeout`—resolves the crash cleanly.
