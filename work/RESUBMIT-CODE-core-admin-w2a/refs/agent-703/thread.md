### [issue_comments] marmarek (MEMBER) at 2026-12-05T14:42:15Z

> * binds 127.0.0.1:LOCALPORT

This is rather severe limitation, compared to qvm-connect-tcp. Would be nice to support also binding to 0.0.0.0, at which point 256 slots feels a bit tight - better use at least two bytes for the ID, so the limit can be increased (even if the default would stay low). About the limits - low default limit is fine, but if it wouldn't complicate stuff too much, it would be nice to have it configurable. And then, I wonder if separate qrexec connection per source address wouldn't be better? But this I'm not sure, may complicate the listening part quite a bit (and easily hit limit of parallel qrexec connections, especially without reliable end of "connection" info, only a timeout).

On a slightly related note - I wonder how complicated it would be to retain the source address, so the target application can see original address, instead of 127.0.0.1. It isn't strictly necessary, but would make various logs a lot more useful. This may require some routing hacks in the target qube? I tried socket with `IP_FREEBIND` bit it seems to be not enough. Anyway, even if possible, I think it should be an opt-in feature, since it may be dangerous in some situations.

### [issue_comments] faycalbaklouti (NONE) at 2026-12-06T05:13:14Z

Thanks! Reworked in the new push:

- `--bind ADDRESS` (for example `--bind 0.0.0.0` or `--bind ::`); the default stays 127.0.0.1.
- Association ids are now 32-bit and not reused within a call, so the close handshake is gone, and `--max-senders N` sets the limit (default 256, up to 4096; the service enforces the same cap on its side). When all places are taken, a new sender gets the place of the one that has been quiet the longest, if it has been quiet for at least a second.
- I kept one qrexec call per listener: a call per sender would mean a policy check, and possibly an `ask` prompt or a new disposable, per sender, and no reliable end of a "connection" except a timeout.
- Keeping the source address is not in this PR. As far as I can tell the target would have to send from foreign addresses (root and `IP_TRANSPARENT`) and route the replies back to the service, so I'd rather leave it to a separate opt-in change.

I also replaced the hand-written event loop and most of the system-call code with tokio, tokio-util and socket2. What remains hand-written is the sock_diag query (unprivileged, to check how full the receiving socket is) and one module, `batch.rs`, for batched receives and sends (recvmmsg, sendmmsg, UDP segmentation), which the throughput needs.

Written with AI assistance.

### [issue_comments] faycalbaklouti (NONE) at 2026-12-07T23:19:33Z

Marking this ready for review. The current measurements, on real hardware and in containers, are in [the benchmark comment](https://github.com/QubesOS/qubes-core-agent-linux/pull/703#issuecomment-7539294005).

Written with AI assistance.

### [issue_comments] faycalbaklouti (NONE) at 2026-12-07T23:44:30Z

## `unsafe` in this PR

There are 12 `unsafe` blocks, 11 in `qubes-rpc/connect-udp/src/batch.rs` and one in `src/bin/connect-udp-service.rs`, each with a `// SAFETY:` comment. `lib.rs` (including the sock_diag queries, which go through a socket2 netlink socket) and `qvm-connect-udp.rs` have none.

They are there because `batch.rs` receives up to 64 datagrams per system call (`recvmmsg`) and sends a run of datagrams per call (`sendmmsg`). Datagrams of one size go with a `UDP_SEGMENT` control message. Neither std, nor tokio, nor the socket2 versions the CI distributions ship (0.4 to 0.6) offer these calls:

* 5 zero plain C structs (`mmsghdr`, `cmsghdr`, `sockaddr_storage`) before they are filled in; all zeros is a valid value of each.
* 4 read or write a `sockaddr_in` or `sockaddr_in6` in a `sockaddr_storage`, which has room and alignment for either; a read first checks `ss_family`.
* 2 are the `recvmmsg` and `sendmmsg` calls. Every header points into buffers that outlive the call and gives their sizes. `recvmmsg` writes only into the `Inbox`'s own buffers, which `&mut self` keeps from other use, and `sendmmsg` only reads. The control message's padding is a field, so no uninitialised byte reaches the kernel. Both functions take `&impl Udp`, a sealed trait implemented only for std's and tokio's `UdpSocket`, so the descriptor is an open socket for the whole call. Two `compile_fail` doc tests check that a plain descriptor number is refused.
* 1 is `getrlimit` and `setrlimit` in the service, on a local `rlimit`.

Written with AI assistance.

### [issue_comments] faycalbaklouti (NONE) at 2026-12-08T00:16:41Z

How the `unsafe` code was checked, in containers, on the current code (`batch.rs` and the service's block have not changed since the previous version):

* Valgrind memcheck, with Fedora 44's toolchain and crates, found no error. It checked the 25 unit tests and the 73 processes of the two programs that the 26 contract tests started. Under Valgrind `test_04` fails, for timing only. It expects two datagrams to be dropped within 0.2 s, before their receiver exists, and Valgrind slows the service down beyond that.
* AddressSanitizer, with nightly rustc and the crates in `archlinux/Cargo.lock`: no report in the unit and doc tests, nor while both programs ran the 26 contract tests.
* Two `compile_fail` doc tests check that a plain descriptor number does not compile; they failed on an earlier version of this PR, which still accepted one.
* Every CI distribution builds it with warnings as errors, including Debian 12 with rustc 1.63 and tokio 1.24.

Written with AI assistance.

### [review_comments] valpackett (MEMBER) at 2026-12-08T05:48:52Z path=archlinux/PKGBUILD.in line=36 in_reply_to=None

How much does fetching in `prepare` even change, when it's part of the same overall build process as `build`? Does arch not have something to turn the crate tarballs into PKGBUILD level `sources`?

### [review_comments] valpackett (MEMBER) at 2026-12-08T06:09:44Z path=qubes-rpc/connect-udp/src/batch.rs line=189 in_reply_to=None

What's with the overuse of `matches!` to the point of replacing basic `==`? And what is even the point of the error-hiding closure-and-instant-call construct here? Can just `unwrap_or_default` at the call sites or something. This looks *strange*.

### [review_comments] valpackett (MEMBER) at 2026-12-08T06:15:01Z path=qubes-rpc/connect-udp/Cargo.toml line=20 in_reply_to=None

You didn't disable `default-features` here, so it's building a lot of tokio features you don't use, including multi-threaded runtime, etc.

### [review_comments] valpackett (MEMBER) at 2026-12-08T06:17:25Z path=rpm_spec/core-agent.spec.in line=944 in_reply_to=None

Why not `%config(noreplace) ` here?

### [review_comments] valpackett (MEMBER) at 2026-12-08T06:24:20Z path=qubes-rpc/connect-udp/src/lib.rs line=188 in_reply_to=None

Why the double yield?

### [review_comments] valpackett (MEMBER) at 2026-12-08T07:07:40Z path=qubes-rpc/connect-udp/src/lib.rs line=375 in_reply_to=None

Why not actual struct definitions? Building structs as byte vectors is rather cursed.. We *could* get away with it, we have no portability needs here etc., but should we?

### [review_comments] valpackett (MEMBER) at 2026-12-08T07:08:48Z path=qubes-rpc/connect-udp/src/lib.rs line=361 in_reply_to=None

The entire program is async, why is this synchronous?

### [review_comments] valpackett (MEMBER) at 2026-12-08T07:10:56Z path=qubes-rpc/connect-udp/src/lib.rs line=190 in_reply_to=None

1ms is not a lot. Do we always expect this loop to terminate very quickly?

### [review_comments] valpackett (MEMBER) at 2026-12-08T08:18:18Z path=qubes-rpc/connect-udp/src/lib.rs line=251 in_reply_to=None

UDP/dgram *in general* cannot have flow control.

Does the qrexec layer *really* create awfully pathological packet dropping in *real* protocols over UDP if you don't do this kind of pacing? I haven't seen dgram-over-stream proxies do this before..

### [review_comments] valpackett (MEMBER) at 2026-12-08T08:21:41Z path=qubes-rpc/connect-udp/src/bin/qvm-connect-udp.rs line=305 in_reply_to=None

Kind of a long wait

### [review_comments] valpackett (MEMBER) at 2026-12-08T08:23:18Z path=qubes-rpc/connect-udp/src/batch.rs line=247 in_reply_to=None

Four `Vec` allocations in this function… that's four too many if you care about gigabit performance and so on

### [reviews] valpackett (MEMBER) at 2026-12-08T08:46:02Z state=COMMENTED

I'm not entiiiirely sold on the entire premise of having a >2k line custom program live right here for something so generic, but this does seem like a rare-enough use case that off-the-shelf tools don't tend to support this, sadly.. (we could fix them though maybe?)

The code seems reasonable overall. I can nitpick all day but that's mostly code style and such.

### [issue_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:32Z

The pacing now sleeps while a receiver is full, instead of yielding and polling. With a slow receiver, the service uses 5 to 10 times less CPU on real hardware than with the previous pacer.

| Receiver | Service CPU, previous pacer | Service CPU, current pacer |
|---|---|---|
| Reads one 1,400-byte datagram every 2 ms (500 datagrams) | 49 to 55 ms | 4.8 to 5.1 ms |
| Reads one every 10 ms (150 datagrams) | 21 to 24 ms | 3.9 to 4.3 ms |
| Reads 2,000 datagrams/s, but stays behind | 285 ms/s | 10 ms/s |
| Reads 8,000 datagrams/s, but stays behind | 595 to 650 ms/s | 60 to 85 ms/s |
| Reads 20,000 datagrams/s, but stays behind | 925 to 935 ms/s | 100 to 125 ms/s |

The first two rows ran on real hardware, 3 runs each. The service ran alone in one Fedora 44 qube, fed from a local socket instead of qrexec, with the default receive buffer. The last three rows ran the same way in a container on a shared server, 2 runs each, with 1,400-byte datagrams and a 64 KiB receive buffer requested. Every datagram arrived, in order.

An idle listener with a call open used to wake up every second. Now its only timer is for when a sender's place expires. In a container it woke up 0 times in 2.5 s, in each of 3 runs; the previous version woke up 4 times in that test.

**Loss on real hardware**

One desktop (Intel Core Ultra 7 270K Plus, Qubes OS 4.3). Senders and receiver ran in two Fedora 44 disposables, with 1 MiB qrexec buffers and 1.5 s runs at a fixed rate. A wrapper sent the listener's qrexec call to a new disposable through `qubes.VMShell`, which started the service binary on the same stream. So the `qubes.ConnectUDP` entry and its policy were not part of these runs. All but one batch alternated between the previous pacer and newer versions.

* No receiver dropped a datagram in any of 395 runs.
* With 2 vCPUs per qube, nothing was lost at 1,400 to 65,507 bytes and about 1 Gbit/s, at 1,400 bytes and 2 Gbit/s, with 64 senders, or for replies. The current version ran each of these cases 2 times, the previous pacer 11 times and earlier versions of the current one 8 times.
* With 2 vCPUs per qube and 4 senders of 256-byte datagrams at 1,050 Mbit/s, about 513,000 per second, the sending qube's listener dropped datagrams. The current version lost some in 3 of 8 runs, 0.9% of all sent; in the same batch the previous pacer lost none in 8 runs. Over all batches, the previous pacer lost some in 13 of 99 runs (0.8%), and earlier versions of the current one in 23 of 99 (2.2%). Eight runs are too few to rank the current version against them.
* With 4 vCPUs per qube (12 runs per pacer), or at 800 Mbit/s (9 runs per pacer), neither the previous pacer nor earlier versions of the current one dropped any. The current version has not run these cases.

Not measured: a real protocol (QUIC, WireGuard), and qrexec's default 64 KiB buffers. CPU time is read from `/proc`: in nanoseconds on real hardware, in 10 ms ticks in the container.

<details><summary>Per-case numbers</summary>

| Case, 2 vCPUs unless said | Runs: previous pacer / earlier versions / current version | Lost, previous pacer | Lost, earlier versions | Lost, current version |
|---|---|---|---|---|
| 4 senders, 1,400 B, 1,050 Mbit/s | 11 / 8 / 2 | 0 | 0 | 0 |
| 4 senders, 1,400 B, 2,000 Mbit/s | 11 / 8 / 2 | 0 | 0 | 0 |
| 4 senders, 8,192 B, 1,050 Mbit/s | 11 / 8 / 2 | 0 | 0 | 0 |
| 4 senders, 65,507 B, 1,050 Mbit/s | 11 / 8 / 2 | 0 | 0 | 0 |
| 64 senders, 1,400 B, 1,050 Mbit/s | 11 / 8 / 2 | 0 | 0 | 0 |
| Replies, 1,400 B and 65,507 B | 11 / 8 / 2 each | 0 | 0 | 0 |
| 4 senders, 256 B, 800 Mbit/s, 2 or 4 vCPUs | 9 / 9 / 0 | 0 | 0 | - |
| 4 senders, 256 B, 1,050 Mbit/s, 4 vCPUs | 12 / 12 / 0 | 0 | 0 | - |
| 4 senders, 256 B, 1,050 Mbit/s | 99 / 99 / 8 | 588,128 of 75,537,875 | 1,684,188 of 75,920,140 | 52,085 of 5,952,721 |

Comparison builds, measured against an earlier version of this PR: 4 senders at 1,050 Mbit/s, 2 vCPUs per qube, 2 runs each.

* That version without pacing (one line added, `pacer.diag = None`) lost 3.1% at 1,400 bytes and 13% at 256 bytes, all at the receiving socket.
* Plain Python, below: lost 0.07% at 1,400 bytes and 37% at 256 bytes.

</details>

<details><summary>The plain-Python build (for the comparison only)</summary>

`qvm-connect-udp`:

```python
#!/usr/bin/python3
"""Lab-only comparison build: qvm-connect-udp in plain Python. Same command
line, same qrexec call and the same frames (32-bit id, 16-bit length,
payload) as the Rust listener, and the same socket buffers, but one system
call per datagram, no batching, no pacing, and no sender eviction or expiry.

Usage: qvm-connect-udp [--bind ADDRESS] [--max-senders N] LOCALPORT:QUBE:PORT"""
import socket
import struct
import subprocess
import sys
import threading

GNTALLOC_LIMIT = "/sys/module/xen_gntalloc/parameters/limit"


def options(args):
    bind, max_senders = "127.0.0.1", 256
    while args and args[0].startswith("--"):
        opt = args.pop(0)
        name, _, value = opt.partition("=")
        value = value or args.pop(0)
        if name == "--bind":
            bind = value
        elif name == "--max-senders":
            max_senders = int(value)
        else:
            sys.exit(f"qvm-connect-udp: unknown option {opt}")
    local, qube, port = args[0].split(":")
    return bind, int(local), qube, port, max_senders


def replies(call, udp, addresses):
    frames = call.makefile("rb", buffering=1 << 17)
    while True:
        head = frames.read(6)
        if len(head) < 6:
            return
        sid, length = struct.unpack(">IH", head)
        data = frames.read(length)
        address = addresses.get(sid)
        if address is not None:
            try:
                udp.sendto(data, address)
            except OSError:
                pass


def start_call(qube, port, udp, addresses):
    call, theirs = socket.socketpair()
    call.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 4 << 20)
    try:
        with open(GNTALLOC_LIMIT, encoding="ascii") as limit:
            large = int(limit.read()) >= 16384
    except (OSError, ValueError):
        large = False
    subprocess.Popen(["qrexec-client-vm", *(["--buffer-size=1048576"] if large else []), "--use-stdin-socket",
                      "--", qube, f"qubes.ConnectUDP+{port}"], stdin=theirs)
    theirs.close()
    threading.Thread(target=replies, args=(call, udp, addresses), daemon=True).start()
    return call


def main():
    bind, local, qube, port, max_senders = options(sys.argv[1:])
    udp = socket.socket(socket.AF_INET6 if ":" in bind else socket.AF_INET, socket.SOCK_DGRAM)
    udp.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 4 << 20)
    udp.bind((bind, local))
    print(f"Forwarding UDP {bind}:{local} to {qube}:{port}", file=sys.stderr, flush=True)
    ids, addresses, call = {}, {}, None
    while True:
        data, sender = udp.recvfrom(65535)
        sid = ids.get(sender)
        if sid is None:
            if len(ids) >= max_senders:
                continue
            sid = ids[sender] = len(ids) + 1
            addresses[sid] = sender
        if call is None:
            call = start_call(qube, port, udp, addresses)
        call.sendall(struct.pack(">IH", sid, len(data)) + data)


main()
```

`connect-udp-service` (for the real-hardware runs, with `sock.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 4 << 20)` added between `sock.bind(...)` and `sock.connect(target)`):

```python
#!/usr/bin/python3
"""Lab-only comparison build: qubes.ConnectUDP in plain Python. Same frames
as the Rust service (id 0 closes an association), one UDP socket per
association connected to 127.0.0.1:PORT, one system call per datagram, no
batching, no pacing.

Usage: connect-udp-service PORT (stdin and stdout: the qrexec call)"""
import os
import select
import socket
import struct
import sys
import threading


def main():
    target = ("127.0.0.1", int(sys.argv[1]))
    sockets, by_fd, lock = {}, {}, threading.Lock()
    poller = select.epoll()

    def write_frame(sid, data):
        frame = memoryview(struct.pack(">IH", sid, len(data)) + data)
        with lock:
            while frame:
                frame = frame[os.write(1, frame):]

    def replies():
        while True:
            for fd, _ in poller.poll():
                entry = by_fd.get(fd)
                if entry is None:
                    continue
                sid, sock = entry
                try:
                    data = sock.recv(65535)
                except OSError:
                    continue
                write_frame(sid, data)

    threading.Thread(target=replies, daemon=True).start()
    frames = os.fdopen(0, "rb", buffering=1 << 17)
    while True:
        head = frames.read(6)
        if len(head) < 6:
            return
        sid, length = struct.unpack(">IH", head)
        data = frames.read(length)
        if sid == 0:
            sock = sockets.pop(struct.unpack(">I", data[:4])[0], None)
            if sock is not None:
                by_fd.pop(sock.fileno(), None)
                poller.unregister(sock.fileno())
                sock.close()
            continue
        sock = sockets.get(sid)
        if sock is None:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.bind(("127.0.0.1", 0))
            sock.connect(target)
            sockets[sid] = sock
            by_fd[sock.fileno()] = (sid, sock)
            poller.register(sock.fileno(), select.EPOLLIN)
        try:
            sock.send(data)
        except OSError:
            pass


main()
```

</details>

Written with AI assistance.

### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:37Z path=archlinux/PKGBUILD.in line=36 in_reply_to=4836512792

Not much in Qubes' builder: CI runs `prepare()` and `build()` in one go. I followed Arch's Rust guidelines, which fetch in `prepare()` so that later steps can run offline. I don't know of an Arch tool that turns the crates into `source=()` entries. The crates and their checksums are pinned in `archlinux/Cargo.lock`: `prepare()` fetches with `--locked` and `build()` uses `--frozen`. I can list them as sources, or move the fetch into `build()`, if you prefer.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:37Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:39Z path=qubes-rpc/connect-udp/src/batch.rs line=189 in_reply_to=4836668881

Fair, that was needlessly clever. `probe()` now returns `io::Result<bool>`, its callers use `.unwrap_or_default()`, the comparison is a plain loop with `!=`, and the other two `matches!` with a guard are gone. The `matches!` left are plain pattern alternatives.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:39Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:40Z path=qubes-rpc/connect-udp/Cargo.toml line=20 in_reply_to=4836709795

tokio's default feature set is empty (`default = []` in Debian 12's 1.24 and in Fedora 44's 1.54), so this already built only the listed features. There is no `rt-multi-thread`, and both programs use the current-thread runtime. I've added `default-features = false` anyway, so that the manifest says so.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:40Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:42Z path=rpm_spec/core-agent.spec.in line=944 in_reply_to=4836727827

No good reason: the entries next to it are `%config(noreplace)`. Done; `rpm -qcp` now lists `/etc/qubes-rpc/qubes.ConnectUDP` next to `qubes.ConnectTCP`.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:42Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:44Z path=qubes-rpc/connect-udp/src/lib.rs line=188 in_reply_to=4836779789

That's gone: the pacer no longer yields or polls. While a receiver's buffer is full, it sleeps for as long as the receiver should take to make room, at the pace it has been reading. In one qube on real hardware, I fed the service from a local socket and let a receiver read one datagram every 10 ms: 150 datagrams, 3 runs per pacer. The service now wakes up 82 to 93 times instead of 318 to 325, and uses 3.9 to 4.3 ms of CPU instead of 21 to 24 ms.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:44Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:46Z path=qubes-rpc/connect-udp/src/lib.rs line=375 in_reply_to=4837154882

It keeps the code safe without another dependency. `libc` doesn't define `inet_diag_req_v2` or `inet_diag_msg`, and `netlink-packet-sock-diag` isn't packaged in Debian or Fedora. So they'd be our own `#[repr(C)]` structs, read and written with `unsafe` or with zerocopy or bytemuck. Writing the fields in order with `to_ne_bytes()` keeps padding and layout out of it, but I agree it reads worse. I can switch to named structs with explicit `to_bytes()`/`from_bytes()` if you prefer.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:46Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:47Z path=qubes-rpc/connect-udp/src/lib.rs line=361 in_reply_to=4837164058

Because nothing waits: an exact lookup (`SOCK_DIAG_BY_FAMILY` without `NLM_F_DUMP`) is answered within the `send()` call, so the `read()` after it returns at once. The 100 ms timeout only bounds a missing answer. Making it async would add an `AsyncFd` and a state machine without removing a wait. It is also much rarer now: an answer is reused for 200 µs per receiving socket, instead of asking before every run.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:47Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:49Z path=qubes-rpc/connect-udp/src/lib.rs line=190 in_reply_to=4837182315

That loop is gone. The pacer now sleeps for as long as the receiver should take to make room, at most 20 ms. A pause never lasts longer than the receiver would take to read half its buffer, or about 3 ms while its pace is unknown. So a receiver that reads again soon gets more. It still stops waiting for a receiver that reads nothing for 250 ms.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:49Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:50Z path=qubes-rpc/connect-udp/src/lib.rs line=251 in_reply_to=4837814475

I haven't measured a real protocol, only fixed-rate test traffic on real hardware, so I can't say how much it matters for QUIC or WireGuard. With four senders at about 1,050 Mbit/s, an earlier build without pacing lost 3.1% of 1,400-byte and 13% of 256-byte datagrams at the receiving socket, in 2 runs each. With the pacing on, no receiver dropped a datagram in 395 runs; at 256 bytes with 2 vCPUs per qube, the sending qube's listener dropped some instead. Across the versions measured, that was 0.8% to 2.2% of all sent; the benchmark comment has the runs behind each number. A plain Python forwarder with no pacing, sending one datagram per system call, lost 0.07% at 1,400 bytes in 2 runs. I haven't measured a build that isolates what makes that difference.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:50Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:52Z path=qubes-rpc/connect-udp/src/bin/qvm-connect-udp.rs line=305 in_reply_to=4837849119

It was there so that a call that fails at once isn't retried in a tight loop, but it also delayed the call after one that ended normally. Now calls start at most once a second: after a call that lasted longer, the next datagram starts a new one at once. `test_15a` and `test_15b` check both sides.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:52Z state=COMMENTED



### [review_comments] faycalbaklouti (NONE) at 2026-12-09T03:28:53Z path=qubes-rpc/connect-udp/src/batch.rs line=247 in_reply_to=4837865099

They're per call, and a call sends one run: a sender's consecutive datagrams. With a few busy senders a call carries many datagrams, while with many senders sending now and then it's often a single one. I haven't measured their cost on its own. On real hardware at about 1,050 Mbit/s of 1,400-byte datagrams, the whole service used 17 to 22% of one CPU with 4 senders and 30 to 33% with 64. That was in 8 runs each, with earlier versions of the current pacer. Keeping the vectors in the caller and reusing them is a small change; I can make it if you'd like.

Written with AI assistance.

### [reviews] faycalbaklouti (NONE) at 2026-12-09T03:28:53Z state=COMMENTED



### [issue_comments] faycalbaklouti (NONE) at 2026-12-09T05:17:35Z

@valpackett, I've reworked the pacing your comments asked about. It no longer yields or polls every millisecond: it sleeps until the receiver should have made room, and asks the kernel less often. The listener no longer wakes up every second while idle. With a slow receiver, the service uses 5 to 10 times less CPU on real hardware. One correction: I had written that this PR lost nothing with 256-byte datagrams at about 510,000 per second. With more runs it did lose some, with 2 vCPUs per qube, at the sending qube's listener. I've updated my answers in the threads, the description and the benchmark comment.

Written with AI assistance.
