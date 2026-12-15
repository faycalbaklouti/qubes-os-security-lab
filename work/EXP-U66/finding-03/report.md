# OpenBSD agent 0.1.6.20: qubes-updates-proxy allows bare LF request smuggling and log forging, and misses IPv4-mapped IPv6 in DENY_NETS

Kind: bug, low (defense-in-depth and portability bugs in an opt-in net-qube service; tracker note only).

## What breaks

Tester drop 2 adds a Python updates proxy (`/usr/local/libexec/qubes/qubes-updates-proxy`) behind `qubes.UpdatesProxy` for OpenBSD and FreeBSD network qubes. It has four issues when handling requests from a template qube:

- Bare `\n` bytes inside the request line are not rejected because `handle()` splits headers only on `\r\n`. A client can smuggle raw newline-separated headers into upstream HTTP requests and forge log lines in `/var/log/qubes/qubes-updates-proxy.log`.
- `DENY_NETS` omits IPv4-mapped IPv6 addresses (`::ffff:0:0/96`), so `resolve_ok()` lets `::ffff:127.0.0.1` and `::ffff:10.137.255.254` bypass the address filter. On OpenBSD the kernel enforces `IPV6_V6ONLY` and rejects the connect (`Errno 49`, returning `502 Bad Gateway` instead of `403 Filtered`), so loopback is not reached on OpenBSD. On dual-stack systems (such as FreeBSD with `v6only=0`, which the script's header also targets), the same request reaches `127.0.0.1`.
- `Content-Length` is parsed into `clen` with no upper bound and passed straight to `cr.readexactly(clen)`, allowing memory exhaustion. Duplicate `Content-Length` headers are all forwarded verbatim while `clen` uses only the last one.
- The daemon runs as `root` with no privilege drop, unlike Linux `tinyproxy`.

## Evidence

Live test inside an OpenBSD drop 2 net qube (`logs/raw/D2-openbsd-netvm.log`):

```
127.0.0.1:22                         -> b'HTTP/1.0 403 Filtered'
10.137.255.254:80                    -> b'HTTP/1.0 403 Filtered'
[::1]:22                             -> b'HTTP/1.0 403 Filtered'
[::ffff:127.0.0.1]:22                -> b'HTTP/1.0 502 Bad Gateway'
CONNECT :22                          -> b'HTTP/1.0 403 Forbidden'
CONNECT [::ffff:127.0.0.1]:443       -> b'HTTP/1.0 502 Bad Gateway'
LF smuggling to 198.51.100.1:18080   -> b'HTTP/1.0 200 OK'
```

Log output in `/var/log/qubes/qubes-updates-proxy.log` (showing the forged second line):

```
2026-12-15T05:00:20 error ('127.0.0.1', 22166) [Errno 49] Can't assign requested address
2026-12-15T05:00:20 GET http://198.51.100.1:18080/p
X-Smuggled:yes -> 198.51.100.1
```

Raw request received by the upstream HTTP server (`198.51.100.1:18080`):

```
b'GET /p\nX-Smuggled:yes HTTP/1.0\r\nHost: 198.51.100.1\r\nConnection: close\r\n\r\n'
```

Local dual-stack Python harness check confirmed `http://[::ffff:127.0.0.1]:PORT/probe` returned `HTTP/1.0 200 OK` and reached a loopback listener when `IPV6_V6ONLY` is off.

## Suggested fix

Reject any request line or header containing `\r`, `\n`, or control characters, validate HTTP methods against an allow-list (`GET`, `HEAD`, `POST`, `CONNECT`), reject duplicate or oversized `Content-Length` values (and stream bodies instead of `readexactly`), unwrap `ip.ipv4_mapped` before checking `DENY_NETS` (and add `::ffff:0:0/96`), sanitize logged strings, and run the proxy as an unprivileged user.

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon, text by Gemini 4 Neon.

Written with AI assistance.
