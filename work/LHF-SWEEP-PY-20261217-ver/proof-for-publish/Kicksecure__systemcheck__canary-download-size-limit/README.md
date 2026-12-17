# Warrant canary download reads the whole response before its size limit [bug:low]

The warrant canary download refuses responses larger than 10000 bytes, but it measures them only after reading everything into memory. A large response therefore costs memory in proportion to its size.

This is an availability problem only. The response comes from a dedicated Whonix onion service, and the script checks its signature afterwards.

| | |
|---|---|
| Code | Kicksecure/systemcheck 53be64f2 (4 Dec 2026), `usr/libexec/systemcheck/canary-download`, unmodified |
| Where it ran | Ubuntu lab host, Python 3.12.3, requests 2.34.2, PySocks 1.7.1; local HTTP server on 127.0.0.1 |
| Change for the lab | the lab has no Tor, so the wrapper drops the proxy argument; everything else is the real script |
| Not tested | a live `sys-whonix`, Tor, compressed responses |

## Results

From `systemcheck-canary-size-limit.log`:

```
== body 4000 bytes: exit 1, peak RSS 28 MiB
    data_content_length: 4000
== body 50000000 bytes: exit 9, peak RSS 123 MiB
    data_content_length too large: 50000000
== body 200000000 bytes: exit 9, peak RSS 411 MiB
    data_content_length too large: 200000000
```

Peak memory follows the response size, and the "too large" message comes only after the full read. The 4000-byte run exits 1 because the lab has no `/var/lib/canary`.

## Why

Line 82 fetches the URL without streaming, without a timeout and with redirects allowed. Line 91 then measures the content that is already in memory. The sdwdate item in advisory 34 had the same pattern and got the same three-argument fix.

## Rerun it

```
python3 -m venv venv
venv/bin/pip install requests PySocks
venv/bin/python check_canary_size_limit.py systemcheck/usr/libexec/systemcheck/canary-download 4000 50000000 200000000
```

## Files

- `systemcheck-canary-size-limit.log`: the run above.
- `check_canary_size_limit.py`: the harness, with a local server and a wrapper that runs the script.

Models used: finding by Gemini 4 Neon, verification and harness by Claude Fable 5.1, text by Claude Fable 5.1.
Written with AI assistance.
