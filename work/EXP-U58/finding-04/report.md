# EXP-U58-04: hostile-server resource and parsing edge cases across sd-proxy, proxy.ts, and crypto.ts

Testing `sd-app -> sd-proxy -> stand-in API` with adversarial responses confirmed five hardening and reliability gaps in `freedomofpress/securedrop-client` (`72630be6f5`). None breaks a Qubes confidentiality or isolation boundary on its own, so all five are grouped here as `[bug:low]` tracker notes.

## Observed behaviors (live in u58, `poc/01-client-sync-hostile-api.log`)

Environment: private nested lab `u58`, `dom0` `boot_id` `0d7a7263-cea7-42e8-817b-716e9a0669dd`, KSM on at L0, KSM off in dom0, `securedrop-proxy` and `securedrop-app` `1.9.0~alpha.dev20261214061615+trixie`.

1. Unbounded JSON response size (`proxy/src/main.rs:163`, `app/src/main/proxy.ts`): `sd-proxy` enforces `STDIN_LIMIT = 5_000_000` on requests (`PROXY_STDIN_OVER_5MB` rejected with `rc=1`), but `handle_json_response` reads `resp.text().await?` with no limit, and `proxyJSONRequestInner` buffers the full stdout string. A 20 MB JSON response (`oversized_json` scenario) passed through `sd-proxy` and `sd-app` and stored `stored_pubkey_len: 20971520` into `db.sqlite` in 34.1 s.
2. Unbounded gzip decompression (`app/src/main/crypto.ts:460`): `streamDecompressGzipFile` pipes `createGunzip()` to disk with no output size cap. Item `22222222-2222-4222-8222-222222222207` (`meta_size: 28515`, a 28.5 KB encrypted gzip of zeroes) expanded to `decrypted_size: 20971520` (`zero20mb.bin`, `status: 3`).
3. HTTP 200 stream JSON misclassification (`app/src/main/proxy.ts:227`): `proxyStreamRequestInner` decides whether a streamed response is an error JSON object by checking only `data[0] === 0x7b` (`{`), buffering the entire stream in `stdoutChunks`. Item `22222222-2222-4222-8222-222222222208` (HTTP 200 returning `{"status":200,"headers":{},"body":"spoofed_json_on_stream"}`) entered the JSON parser (`Failed to parse response body as JSON: 200: spoofed_json_on_stream`) and failed after retries (`status: 7`). A large `{`-prefixed 200 stream would be buffered in RAM in full.
4. Case-sensitive `x-request-id` validation in `sd-proxy` (`proxy/src/main.rs`): `extract_request_id` checks `headers.get("x-request-id")` on a case-sensitive `HashMap`. Lowercase `"x-request-id": "NOT-A-UUID-LOWERCASE"` was rejected (`rc=1`, `invalid X-Request-ID header`), whereas uppercase `"X-Request-ID": "NOT-A-UUID-UPPERCASE"` passed (`rc=0`) and reached the stand-in server as `x-request-id: NOT-A-UUID-UPPERCASE`.
5. BiDi filename characters and `FEXTRA` header cap (`app/src/main/storage.ts`, `app/src/main/crypto.ts:609`): `PathBuilder.validate()` blocks `\p{Cc}` (control characters) but allows Unicode format characters (`\p{Cf}`). As a result, `report\u202efdp.txt` (U+202E right-to-left override) decrypted and wrote to disk (`status: 3`, confined to `files/<src>/<item>/`). Separately, `readGzipHeaderFilenameFromFile` reads only the first 1024 bytes, so a valid gzip file with `FEXTRA` of 1020 bytes (`11111111-1111-4111-8111-11111111110c`) failed with `status: 7`.

## Threat model and priority

Proposed tag: `[bug:low]`. Resource exhaustion by a hostile server is DoS-only (non-security under Qubes OS threat-model rules). BiDi filenames stay inside the item directory and affect only visual filename display. Uppercase `X-Request-ID` requires code execution in `sd-app` and only sends an unvalidated header value to the server.

## Duplicates and routing

No duplicate upstream issues found. Tracker-only notes with `PATCH-SPEC.md` for a Claude Fable 5.2 writer.
