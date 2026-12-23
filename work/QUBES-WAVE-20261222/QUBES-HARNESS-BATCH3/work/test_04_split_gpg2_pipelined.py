import asyncio, sys

sys.path.insert(0, "<lanes>/qubeswave/trees/r44/qubes-app-linux-split-gpg2")
import splitgpg2

class DummyTransport(asyncio.Transport):
    def __init__(self, proto=None):
        super().__init__()
        self.closed = False
        self.written = bytearray()
        self._proto = proto
    def set_protocol(self, proto):
        self._proto = proto
    def is_closing(self):
        return self.closed
    def close(self):
        if not self.closed:
            self.closed = True
            if self._proto is not None:
                self._proto.connection_lost(None)
    def write(self, data):
        self.written.extend(data)
    def get_write_buffer_size(self):
        return 0

class DummyProtocol(asyncio.StreamReaderProtocol):
    async def _drain_helper(self):
        return None

class TrackedGpgServer(splitgpg2.GpgServer):
    def __init__(self, reader, writer, client_domain):
        super().__init__(reader, writer, client_domain)
        self.notify_calls = []
        self.close_calls = []
        self.timer_calls = []

    async def connect_agent(self):
        loop = asyncio.get_running_loop()
        self.agent_reader = asyncio.StreamReader(loop=loop)
        ap = DummyProtocol(self.agent_reader, loop=loop)
        aw_t = DummyTransport(ap)
        self.agent_writer = asyncio.StreamWriter(aw_t, ap, self.agent_reader, loop)
        self.agent_reader.feed_eof()

    def close(self, reason, log_level=40):
        self.close_calls.append(reason)
        super().close(reason, log_level)

    def notify(self, msg):
        self.notify_calls.append(msg)

    def request_timer(self, name):
        self.timer_calls.append(name)
        raise splitgpg2.Filtered("timer prompt reached")

async def run_case(label, pipelined_bytes):
    loop = asyncio.get_running_loop()
    reader = asyncio.StreamReader(loop=loop)
    r_transport = DummyTransport()
    reader.set_transport(r_transport)
    reader.feed_data(pipelined_bytes)
    reader.feed_eof()

    w_proto = DummyProtocol(reader, loop=loop)
    w_transport = DummyTransport(w_proto)
    writer = asyncio.StreamWriter(w_transport, w_proto, reader, loop)

    srv = TrackedGpgServer(reader, writer, "untrusted-client")
    srv.config_loaded = True
    srv.agent_socket_path = "/tmp/fake-agent"

    await srv.run()
    print(f"[{label}] r_transport_closed={r_transport.closed} close_calls={len(srv.close_calls)} notify_calls={len(srv.notify_calls)} timer_calls={srv.timer_calls}")
    return len(srv.close_calls), len(srv.notify_calls), srv.timer_calls

async def main():
    c1, n1, _ = await run_case("5x_pipelined_BADCMD", b"BADCMD\n" * 5)
    c2, n2, t2 = await run_case("BADCMD_then_PKSIGN", b"BADCMD\nPKSIGN\n")
    assert c1 == 5 and n1 == 5, f"Expected 5 dispatches after close, got {c1}/{n1}"
    assert c2 == 2 and t2 == ["PKSIGN"], f"Expected trailing PKSIGN to invoke request_timer, got {c2}/{t2}"
    print("VERDICT_0169_03: REPRODUCED (run() kept dispatching pipelined commands after close_on_filtered_error(), firing 5/5 notify calls and reaching PKSIGN request_timer after BADCMD)")

asyncio.run(main())
