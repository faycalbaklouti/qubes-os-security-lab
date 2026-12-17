# Warrant canary download checks its size limit after reading the whole response [bug:low]

The warrant canary download refuses responses larger than 10000 bytes, but only after it has read the entire response into memory. The limit therefore doesn't bound memory use.

Applies to Kicksecure/systemcheck `usr/libexec/systemcheck/canary-download` at 53be64f2 (4 Dec 2026).

## What breaks

Line 82 fetches the URL without streaming, without a timeout and with redirects allowed. Line 91 then measures the content that is already in memory. In a lab run, the unmodified script used 28 MiB for a 4000-byte response, 123 MiB for 50 MB and 411 MiB for 200 MB. The script reported the size as too large only after reading everything.

## Impact

Availability only. The URL is a dedicated Whonix onion service, so only the holder of that service key can answer, and the script checks the body against the project signify key afterwards. The script runs as user `canary` under `timeout 180`, once an hour, on Whonix-Gateway and Kicksecure. The worst case is memory pressure in `sys-whonix` until the timeout or the OOM killer ends the download. Confidentiality and integrity are untouched.

## Fix

The fix is the same as for sdwdate in advisory 34: `with requests.get(url, proxies=proxies, stream=True, allow_redirects=False, timeout=...) as data:`, then read the body in chunks and stop as soon as it passes 10000 bytes.

## Status

Kept in the tracker, because non-security submissions are on hold. No upstream issue or PR covers it. Kicksecure/systemcheck#3 and #4 changed this file but not the limit.

Evidence: proof folder `Kicksecure__systemcheck__canary-download-size-limit`.

Models used: finding by Gemini 4 Neon, verification by Claude Fable 5.1, text by Claude Fable 5.1.
Written with AI assistance.
