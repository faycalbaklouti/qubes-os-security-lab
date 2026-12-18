#!/usr/bin/python3
"""Minimal SOCKS5 (CONNECT, no auth) on 127.0.0.1 for the lab's throwaway
Whonix-Gateway, which reaches it via qubes.ConnectTCP. Only public IPv4
destinations on ports Tor relays use are allowed, so the gateway cannot reach
dom0's own services or the host's private networks through it."""
import asyncio
import ipaddress
import socket
import struct
import sys

LISTEN_PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 1080


def allowed(ip, port):
    addr = ipaddress.ip_address(ip)
    return addr.version == 4 and addr.is_global and port not in (22, 25)


async def pipe(reader, writer):
    try:
        while data := await reader.read(65536):
            writer.write(data)
            await writer.drain()
    except (ConnectionError, asyncio.CancelledError):
        pass
    finally:
        writer.close()


async def handle(reader, writer):
    try:
        ver, nmethods = await reader.readexactly(2)
        await reader.readexactly(nmethods)
        writer.write(b"\x05\x00")
        ver, cmd, _, atyp = await reader.readexactly(4)
        if atyp == 1:
            host = socket.inet_ntoa(await reader.readexactly(4))
        elif atyp == 3:
            n = (await reader.readexactly(1))[0]
            name = (await reader.readexactly(n)).decode()
            host = (await asyncio.get_running_loop().getaddrinfo(name, None, family=socket.AF_INET))[0][4][0]
        else:
            writer.write(b"\x05\x08\x00\x01" + b"\0" * 6)
            return writer.close()
        port, = struct.unpack(">H", await reader.readexactly(2))
        if cmd != 1 or not allowed(host, port):
            writer.write(b"\x05\x02\x00\x01" + b"\0" * 6)
            return writer.close()
        r2, w2 = await asyncio.wait_for(asyncio.open_connection(host, port), 20)
        writer.write(b"\x05\x00\x00\x01" + b"\0" * 6)
        await asyncio.gather(pipe(reader, w2), pipe(r2, writer))
    except (OSError, asyncio.IncompleteReadError, asyncio.TimeoutError, ValueError):
        writer.close()


async def main():
    server = await asyncio.start_server(handle, "127.0.0.1", LISTEN_PORT)
    async with server:
        await server.serve_forever()


asyncio.run(main())
