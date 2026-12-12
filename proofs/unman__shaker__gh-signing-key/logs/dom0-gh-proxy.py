#!/usr/bin/python3
# Minimal HTTP/HTTPS CONNECT forward proxy on 127.0.0.1:18089 for throwaway e2e-k1b2-ghtpl
# over k1b2.UpdatesProxy so dnf reaches Fedora mirrors and cli.github.com via 127.0.0.1:8082.
import asyncio
import sys

LOG = open(sys.argv[1] if len(sys.argv) > 1 else "/dev/null", "a", buffering=1)


def allowed_port(port_str):
    try:
        return int(port_str) in (80, 443)
    except ValueError:
        return False


async def pipe(r, w):
    try:
        while data := await r.read(65536):
            w.write(data)
            await w.drain()
    except Exception:
        pass
    finally:
        try:
            w.close()
        except Exception:
            pass


async def handle(cr, cw):
    try:
        head = await cr.readuntil(b"\r\n\r\n")
    except Exception:
        cw.close()
        return
    line = head.split(b"\r\n", 1)[0].decode("latin1")
    parts = line.split(" ", 2)
    if len(parts) != 3:
        cw.close()
        return
    method, target, _ = parts
    if method == "CONNECT":
        host, port = target.rsplit(":", 1)
        rest = b""
    elif target.startswith("http://"):
        hostport = target[7:].split("/", 1)[0]
        host, port = (hostport.rsplit(":", 1) + ["80"])[:2]
        path = "/" + target[7:].split("/", 1)[1] if "/" in target[7:] else "/"
        rest = head.replace(target.encode(), path.encode(), 1)
    else:
        cw.close()
        return
    ok = allowed_port(port) and not host.startswith(("127.", "10.", "192.168.", "169.254.", "localhost"))
    LOG.write(f"{method} {host}:{port} {'ok' if ok else 'DENIED'}\n")
    if not ok:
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
    srv = await asyncio.start_server(handle, "127.0.0.1", 18089)
    async with srv:
        await srv.serve_forever()


asyncio.run(main())
