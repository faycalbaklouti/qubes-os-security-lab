# Lead: `systemcheck` `canary-download` buffers unbounded HTTP responses in `sys-whonix` RAM before checking size

- **Plausible severity:** Low (availability / OOM hardening inside `sys-whonix` gateway; DoS-only, outside the Qubes security-bulletin bar, folder `02`).
- **Status:** Unverified static-analysis lead for follow-up verifier lane (exact sibling of Advisory 34 `SDW-01` in `sdwdate/usr/bin/url_to_unixtime:120`, not yet covered for `systemcheck`).
- **Triggering static hit:** `bandit` (`B113:request_without_timeout`) at `usr/libexec/systemcheck/canary-download:82`.

## Code references

- `Kicksecure/systemcheck` at `53be64f2657bc055d1c730dafa3f8c9b56f6536e`:
  - `usr/libexec/systemcheck/canary-download:82-98`: calls `data = requests.get(url, proxies=proxies)` with no `stream=True`, no `allow_redirects=False`, and no `timeout=`, then checks `len(data.content) > 10000` only after `requests` has read and decompressed the entire response body into memory.
  - `usr/libexec/systemcheck/canary:84-90,212-215`: runs in `sys-whonix` (Whonix Gateway) and Kicksecure as user `canary` (AppArmor-confined), wrapping `canary-download` in `timeout --kill-after="5" "180"` against the hardcoded `.onion` HTTP URL (`http://api.vel76jfvbl6rlq7qrgewrxpkzhulutx5tl4me4lwpzfje4sv6qgrckad.onion/canary?virtualizer=qubes` on Whonix).

## Data path

1. `systemcheck`'s daily `canary` service in `sys-whonix` invokes `/usr/libexec/systemcheck/canary-download <url>`.
2. `canary-download` fetches `<url>` over Tor SOCKS5 (`socks5h://127.0.0.1:9114`) using `requests.get(url, proxies=proxies)`.
3. Because `stream=True` is omitted, `requests` automatically follows HTTP redirects (including to arbitrary clearnet or `.onion` endpoints) and reads + transparently gunzips the entire HTTP response body into RAM before returning `data` to line 91.
4. Line 95 (`if data_content_length > 10000:`) executes only after full allocation. In `sys-whonix` (typically 400-512 MiB RAM on Qubes OS), a highly compressible gzip response delivered within the 180-second wrapper timeout can allocate hundreds of megabytes and trigger OOM inside the gateway qube.

## Threat-model placement

- **Who controls the input:** A compromised Whonix/Kicksecure canary `.onion` server (or an attacker who compromises a redirect target, or a local override of `canary_base_api_link`). Because Tor v3 `.onion` addresses self-authenticate the hidden service, an arbitrary Tor exit node cannot MitM the initial `.onion` connection unless the server redirects to clearnet `http://`.
- **Boundary crossed:** Remote `.onion` HTTP server -> `sys-whonix` gateway qube (`canary` user process memory / shared gateway RAM).
- **Threat-model caveat:** DoS-only (OOM of `canary-download` or pressure on `sys-whonix` memory) with a strong precondition (compromised upstream canary onion service); classified as low-severity reliability/hardening matching Advisory 34 `SDW-01`.

## Minimal verification idea (defensive)

1. Run `canary-download` in a confined test harness pointing `canary_base_api_link` at a local HTTP test server (through a local proxy stub or loopback) serving a gzip-encoded zero-filled response whose compressed size is ~100 KiB and decompressed size is ~100 MiB (well under the 180 s timeout).
2. Observe peak RSS before line 95 rejects `data_content_length > 10000` (expected: >100 MiB allocated despite the 10,000-byte cap), and confirm that adding `stream=True`, `allow_redirects=False`, `timeout=(..., ...)`, and reading at most `10001` bytes via `iter_content()` keeps memory flat and aborts immediately once 10,000 bytes are exceeded.
