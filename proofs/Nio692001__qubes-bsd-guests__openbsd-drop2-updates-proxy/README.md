# OpenBSD template, tester drop 2: the updates proxy of an OpenBSD net qube passes a bare line feed and misses IPv4-mapped addresses

In drop 2, an OpenBSD net qube can serve the updates proxy to templates. The proxy forwards a bare line feed in the request line and splits its log entry there. Its filter for loopback and Qubes addresses doesn't list IPv4-mapped IPv6 addresses. On OpenBSD those addresses don't connect at all, so a request for `[::ffff:127.0.0.1]` ended with `502 Bad Gateway`. Under Linux, where the mapping is on, the same script let such a request reach a loopback listener.

The project excludes the net qube role from drop 2. The caller is a template, which can already send any request through the proxy, so a line feed in its own request crosses no boundary. The address gap needs IPv4 mapping, which OpenBSD doesn't have and which FreeBSD turns off by default. So this is tagged `[bug:low]` and makes no security claim.

## Setup

| | |
|---|---|
| Package | `qubes-template-openbsd-8-8.0.2-1`, SHA-256 `c72c80da...fde8`, Qubes agent 0.1.6.20 |
| Proxy | `qubes-updates-proxy` from the drop 2 tag, SHA-256 `43a31da2...ac2c`. It is the same file in the image. |
| Second run | Qubes OS 4.3.2 in a KVM virtual machine. dom0 has `qubes-core-dom0` 4.3.53-1 and `qubes-core-admin-client` 4.3.36-1, Xen 4.19.6-7 and kernel 6.18.66-2. |
| First run | another Qubes OS 4.3.2 system in a KVM virtual machine, with the same core packages and kernel 6.18.64-1 |
| Harness | the same script under Python 3.12.3 in a private network namespace on an Ubuntu host |

KSM was on at both KVM hosts. No result here depends on timing or memory.

In the second run an OpenBSD app qube from the drop 2 template got `provides_network` and the Qubes service `qubes-updates-proxy`. Its uplink was a Fedora 44 qube without an uplink of its own, which played the upstream server on the documentation address `198.51.100.1`. The Fedora qube also made the calls, through `qrexec-client-vm` and a policy line for the test. The proxy service doesn't look at its caller, so a template gets the same answers.

## How to reproduce

In dom0, with an OpenBSD qube named `obsd-net` and a test qube named `test-net`:

```sh
qvm-prefs obsd-net provides_network True
qvm-service obsd-net qubes-updates-proxy on
echo 'qubes.UpdatesProxy * test-net obsd-net allow' > /etc/qubes/policy.d/29-test.policy
```

Start `obsd-net`, then send two requests from `test-net`:

```sh
printf 'GET http://[::ffff:127.0.0.1]:22/ HTTP/1.1\r\nHost: x\r\n\r\n' | qrexec-client-vm obsd-net qubes.UpdatesProxy
printf 'GET http://198.51.100.1:18080/p\nX-Injected:yes HTTP/1.1\r\nHost: 198.51.100.1\r\n\r\n' | qrexec-client-vm obsd-net qubes.UpdatesProxy
```

The second request needs a listener on `198.51.100.1:18080` behind `obsd-net`. [scripts/proxy-through-qrexec.sh](scripts/proxy-through-qrexec.sh) sets one up in `test-net` and records what arrives. Remove the policy file afterwards.

## Observation

Calls through `qubes.UpdatesProxy` in the second run, from [logs/proxy-through-qrexec.log](logs/proxy-through-qrexec.log):

```text
GET http://127.0.0.1:22/ (control)       -> HTTP/1.0 403 Filtered
GET http://[::ffff:127.0.0.1]:22/        -> HTTP/1.0 502 Bad Gateway
CONNECT [::ffff:127.0.0.1]:443           -> HTTP/1.0 502 Bad Gateway
GET http://198.51.100.1:18080/ok (control) -> HTTP/1.0 200 OK
bare LF in request line                  -> HTTP/1.0 200 OK
```

The upstream listener received the line feed inside the request line:

```text
b'GET /p\nX-Injected:yes HTTP/1.0\r\nHost: 198.51.100.1\r\nConnection: close\r\n\r\n'
```

The net qube's proxy log shows the connection error and split entry:

```text
2026-12-15T06:26:46 error ('127.0.0.1', 35807) [Errno 49] Can't assign requested address
2026-12-15T06:26:50 GET http://198.51.100.1:18080/p
X-Injected:yes -> 198.51.100.1
```

The same script in the Linux harness, where a socket accepts IPv4-mapped addresses by default, from [logs/proxy-harness.log](logs/proxy-harness.log):

```text
netns v6only default: 0
control GET http://127.0.0.1:18001/          -> b'HTTP/1.0 403 Filtered' | body tail b'3 Filtered\n'
GET http://[::ffff:127.0.0.1]:18001/         -> b'HTTP/1.0 200 OK' | body tail b'LOOPBACK-OK'
CONNECT [::ffff:127.0.0.1]:443               -> b'HTTP/1.0 200 Connection established' | body tail b'LOOP443-OK.'
duplicate Content-Length (0 then 5)          -> b'HTTP/1.0 200 OK' | body tail b'UPSTREAM-OK'
```

| Request | OpenBSD net qube | Linux harness |
|---|---|---|
| loopback and Qubes addresses | `403 Filtered` for `127.0.0.1`, `[::1]` and `10.137.255.254` | `403 Filtered` for `127.0.0.1` and `localhost` |
| `[::ffff:127.0.0.1]` with GET or CONNECT | `502`, connect fails with `Errno 49` | reaches the loopback listener |
| a bare line feed in the request line | forwarded, and the log line splits | forwarded |
| two `Content-Length` headers | not tried | both forwarded |

The first run sent the same kinds of request from inside the net qube to the proxy's port and got the same answers ([logs/proxy-in-net-qube.log](logs/proxy-in-net-qube.log), section 4). It also denied `CONNECT` to port 22 with `403 Forbidden`. A call through qrexec from another qube got `403 Filtered` for `127.0.0.1`. That log calls the line feed "smuggling". The second run narrowed that: the template injects a header line into its own request, which it controls anyway.

## Cause

In the [proxy script](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-updates-proxy) at the drop 2 commit:

- The list of denied networks on [lines 24 to 26](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-updates-proxy#L24-L26) has no entry for `::ffff:0:0/96`. The check resolves the host and tests every address, and the proxy then connects to the address it checked. So there is no window between check and use.
- The request head is split only on CR LF, on [line 91](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-updates-proxy#L91). The path goes into the new request line unchanged, on [line 111](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-updates-proxy#L111).
- The proxy reads the caller's stated body length without a size limit ([lines 121 to 129](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-updates-proxy#L121-L129)). Each read has a 60-second timeout.
- The net qube script starts the proxy from its watch loop ([qubes-xnb-net lines 238 to 242](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/sbin/qubes-xnb-net#L238-L242)), which `rc.local` starts as root. So the proxy runs as root.

OpenBSD has no IPv4-mapped addresses, which is why the connect failed with `Errno 49`. FreeBSD can map them, but its [inet6(4)](https://man.freebsd.org/cgi/man.cgi?query=inet6&sektion=4) manual says that `ip6.v6only` is on by default. So the loopback result needs a FreeBSD net qube with that setting turned off.

For comparison, the Linux updates proxy of Qubes OS filters by host name, with a [list of two hosts](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/updates-blacklist): `10.137.255.254` and `127.0.0.1`. The OpenBSD proxy's filter checks resolved addresses and is not weaker than that list. No claim is made about the Linux proxy.

## What would help

None of these changes was written, built or tested.

- Refuse a request whose request line or headers hold a bare CR or LF.
- Add `::ffff:0:0/96` to the denied networks, or check the embedded IPv4 address of a mapped address.
- Cap the request body at a size that package managers need.
- Run the proxy as an unprivileged user.

## What was not tested

- A real template as the caller. A Fedora app qube stood in for it.
- A FreeBSD net qube, which drop 2 doesn't include.
- What a large `Content-Length` does to the net qube's memory.
- How a real upstream server handles the injected header line or the two length headers.
- Any effect of the root privileges.

## Files

| File | What it holds |
|---|---|
| [logs/proxy-through-qrexec.log](logs/proxy-through-qrexec.log) | second run: the net qube, the calls through qrexec, what the upstream received, and the proxy log |
| [logs/proxy-harness.log](logs/proxy-harness.log) | the harness with the drop 2 script under Linux |
| [logs/proxy-in-net-qube.log](logs/proxy-in-net-qube.log) | first run: the net qube, the requests sent inside it, and one call through qrexec. Its section 3 belongs to the [checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/README.md). |
| [scripts/proxy-through-qrexec.sh](scripts/proxy-through-qrexec.sh), [scripts/proxy-harness.sh](scripts/proxy-harness.sh), [scripts/proxy-in-net-qube.sh](scripts/proxy-in-net-qube.sh) | the scripts behind the three logs |

The scripts are kept as they ran on throwaway test systems. Don't run the dom0 scripts on a system you use: they create, start and reconfigure qubes with fixed names. A first try of the second run had no upstream listener and is not published.

The logs are as the scripts printed them, with the replacements that the [drop 2 notes](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/README.md#how-the-logs-were-prepared) list. In this folder, `obsd-net` is the OpenBSD net qube and `test-net` the Fedora qube.

Models used: finding by Gemini 4 Neon, verification by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
