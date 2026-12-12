#!/usr/bin/python3
# Minimal HTTP/HTTPS (CONNECT) forward proxy for the lab dom0 on 127.0.0.1:18082.
# Only used during the lane-M end-to-end tests so throwaway templates can reach package
# mirrors through the normal qubes.UpdatesProxy path; host allow-list below.
import asyncio
import sys

ALLOWED = ("deb.devuan.org", "pkgmaster.devuan.org", "mirrors.dotsrc.org",
           "dl-cdn.alpinelinux.org", "ayakael.net")
LOG = open(sys.argv[1] if len(sys.argv) > 1 else "/dev/null", "a", buffering=1)


def allowed(host):
    return any(host == a or host.endswith("." + a) for a in ALLOWED)


async def pipe(r, w):
    try:
        while data := await r.read(65536):
            w.write(data)
            await w.drain()
    except Exception:
        pass
    finally:
        w.close()


async def handle(cr, cw):
    try:
        head = await cr.readuntil(b"\r\n\r\n")
    except Exception:
        cw.close()
        return
    line = head.split(b"\r\n", 1)[0].decode("latin1")
    method, target, _ = line.split(" ", 2)
    if method == "CONNECT":
        host, port = target.rsplit(":", 1)
        rest = b""
    else:
        if not target.startswith("http://"):
            cw.close()
            return
        hostport = target[7:].split("/", 1)[0]
        host, port = (hostport.rsplit(":", 1) + ["80"])[:2]
        path = "/" + target[7:].split("/", 1)[1] if "/" in target[7:] else "/"
        rest = head.replace(target.encode(), path.encode(), 1)
    LOG.write(f"{method} {host}:{port} {'ok' if allowed(host) else 'DENIED'}\n")
    if not allowed(host):
        cw.write(b"HTTP/1.1 403 Forbidden\r\n\r\n")
        cw.close()
        return
    try:
        ur, uw = await asyncio.open_connection(host, int(port))
    except Exception:
        cw.write(b"HTTP/1.1 502 Bad Gateway\r\n\r\n")
        cw.close()
        return
    if method == "CONNECT":
        cw.write(b"HTTP/1.1 200 Connection established\r\n\r\n")
        await cw.drain()
    else:
        uw.write(rest)
        await uw.drain()
    await asyncio.gather(pipe(cr, uw), pipe(ur, cw))


async def main():
    srv = await asyncio.start_server(handle, "127.0.0.1", 18082)
    async with srv:
        await srv.serve_forever()

asyncio.run(main())
