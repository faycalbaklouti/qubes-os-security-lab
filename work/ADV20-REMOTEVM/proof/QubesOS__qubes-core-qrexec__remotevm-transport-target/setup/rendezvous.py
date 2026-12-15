#!/usr/bin/env python3
"""TCP rendezvous between the two private labs of lane ADV20-REMOTEVM.

Both labs use QEMU user-mode networking, so their qubes can open outbound TCP
connections to this host's loopback (10.0.2.2 inside the lab) but cannot be
reached from outside. The relay qube of the remote lab keeps one connection
parked on PORT_B with its sshd attached; each SSH client of the local lab's
relay qube connects to PORT_A and is joined to the parked connection.

Binds 127.0.0.1 only. Usage: rendezvous.py PORT_A PORT_B LOGFILE
"""
import asyncio
import sys
import time

PORT_A, PORT_B, LOG = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
parked: "asyncio.Queue" = asyncio.Queue()


def log(msg: str) -> None:
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(time.strftime("%Y-%m-%dT%H:%M:%SZ ", time.gmtime()) + msg + "\n")


async def pipe(reader, writer):
    try:
        while True:
            data = await reader.read(65536)
            if not data:
                break
            writer.write(data)
            await writer.drain()
    except (ConnectionError, OSError):
        pass
    finally:
        try:
            writer.close()
        except OSError:
            pass


async def on_b(reader, writer):
    log("remote relay parked a connection")
    await parked.put((reader, writer))


async def on_a(reader, writer):
    while True:
        b_reader, b_writer = await parked.get()
        if not b_writer.is_closing() and not b_reader.at_eof():
            break
    log("local relay connected; joined to a parked connection")
    await asyncio.gather(pipe(reader, b_writer), pipe(b_reader, writer))
    log("session closed")


async def main():
    a = await asyncio.start_server(on_a, "127.0.0.1", PORT_A)
    b = await asyncio.start_server(on_b, "127.0.0.1", PORT_B)
    log(f"listening A={PORT_A} B={PORT_B}")
    async with a, b:
        await asyncio.gather(a.serve_forever(), b.serve_forever())


asyncio.run(main())
