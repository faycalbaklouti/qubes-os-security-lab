import asyncio, os, sys

sys.path.insert(0, "<lanes>/qubeswave/trees/r44/qubes-app-linux-split-gpg2")
import splitgpg2
from splitgpg2.stdiostream import StdoutWriterProtocol

async def run_pipe_backpressure_test(mode):
    loop = asyncio.get_running_loop()
    r_fd, w_fd = os.pipe()
    w_file = os.fdopen(w_fd, "wb", buffering=0)
    proto = StdoutWriterProtocol()
    transport, _ = await loop.connect_write_pipe(lambda: proto, w_file)
    client_reader = asyncio.StreamReader(loop=loop)
    client_writer = asyncio.StreamWriter(transport, proto, client_reader, loop)

    srv = splitgpg2.GpgServer(client_reader, client_writer, "untrusted-client")
    srv.config_loaded = True
    srv.agent_socket_path = "/tmp/fake-agent"

    try:
        if mode == "nop":
            n_cmds = 200000
            client_reader.feed_data(b"NOP\n" * n_cmds)
            client_reader.feed_eof()
            for _ in range(n_cmds):
                await srv.handle_command()
            buf_sz = transport.get_write_buffer_size()
            paused = proto._paused
            print(f"[Q44-G-0169-04 NOP flood x{n_cmds}] proto._paused={paused} write_buffer_bytes={buf_sz} ({buf_sz/1024:.1f} KiB)")
            return paused, buf_sz
        else:
            agent_reader = asyncio.StreamReader(loop=loop)
            n_lines = 6000
            payload_line = b"S KEYINFO " + (b"A" * 900) + b"\n"
            agent_reader.feed_data(payload_line * n_lines + b"OK\n")
            agent_reader.feed_eof()
            while await srv.handle_agent_response(agent_reader=agent_reader, expected_inquires={}):
                pass
            buf_sz = transport.get_write_buffer_size()
            paused = proto._paused
            print(f"[Q44-G-0170-03 handle_agent_response x{n_lines} S-lines] proto._paused={paused} write_buffer_bytes={buf_sz} ({buf_sz/(1024*1024):.2f} MiB)")
            return paused, buf_sz
    finally:
        transport.abort()
        os.close(r_fd)

async def main():
    p1, b1 = await run_pipe_backpressure_test("nop")
    p2, b2 = await run_pipe_backpressure_test("agent_resp")
    assert p1 and b1 > 500000
    assert p2 and b2 > 4 * 1024 * 1024
    print("VERDICT_0169_04_AND_0170_03: REPRODUCED (StdoutWriterProtocol._paused=True ignored; transport write buffer grew unboundedly past 64 KiB pipe limit to >500 KiB on NOP and >5 MiB on S-lines without ever awaiting drain())")

asyncio.run(main())
