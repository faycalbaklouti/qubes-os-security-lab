# PATCH-SPEC for EXP-U58-04 (for Claude Fable 5.2 writer)

Target repository: `freedomofpress/securedrop-client` (`main` head checked: `72630be6f5c6b82df7a14c21273e08b33e7db009`).

## Suggested small fixes (separate PRs if non-security submissions reopen)

1. `proxy/src/main.rs`:
   - Normalize header keys case-insensitively in `extract_request_id` (matching HTTP header semantics) so `X-Request-ID` cannot bypass UUID validation.
   - Enforce a bounded read size on `handle_json_response` (e.g. matching or slightly above expected API batch size) instead of unbounded `resp.text().await?`.
2. `app/src/main/proxy.ts`:
   - Avoid buffering arbitrarily large streams when `looksLikeJSON` triggers (cap `stdoutChunks` to a small error-response limit, e.g. 64 KB, and treat larger bodies as non-JSON streams, or distinguish errors out-of-band via `sd-proxy` exit code / status framing).
3. `app/src/main/crypto.ts` and `app/src/main/storage.ts`:
   - Cap decompressed output bytes in `streamDecompressGzipFile` (e.g. a configurable max submission size) to prevent disk exhaustion from decompression bombs.
   - Reject Unicode BiDi override/isolate code points (`\u202A-\u202E`, `\u2066-\u2069`, `\u200E-\u200F`, `\u061C`) in `PathBuilder.validate()`.
