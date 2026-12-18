import asyncio
import socket
import sys
import unittest.mock

sys.path.insert(0, sys.argv[1])
import qubes.api
import qubes.exc

SIZE = int(sys.argv[2])


class BigError:
    def __init__(self, app, src, method, dest, arg, send_event=None):
        pass

    async def execute(self, untrusted_payload):
        raise qubes.exc.QubesException("x" * SIZE)


async def main():
    app = unittest.mock.Mock()
    client, server = socket.socketpair()
    if len(sys.argv) > 3:
        server.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 4096)
        client.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 4096)
    loop = asyncio.get_running_loop()
    await loop.create_connection(
        lambda: qubes.api.QubesDaemonProtocol(BigError, app=app), sock=server
    )
    reader, writer = await asyncio.open_connection(sock=client)
    writer.write(b"mgmt.big+arg dom0 name dom0\0payload")
    writer.write_eof()
    data = await asyncio.wait_for(reader.read(), 10)
    expected = len(b"2\0QubesException\0\0") + SIZE + 1
    print(f"{SIZE}-byte message, {'4 KiB' if len(sys.argv) > 3 else 'default'} buffers: received {len(data)} of {expected} bytes, ends with NUL: {data.endswith(b'\0')}")


asyncio.run(main())
