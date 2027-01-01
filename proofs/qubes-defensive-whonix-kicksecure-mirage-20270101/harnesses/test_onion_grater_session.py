"""Tests for the onion-grater session and handler, run against one tree.

TREE names a checkout of onion-grater. The real Tor control port is replaced
by a stand-in controller, and the client side is a socket pair, so nothing
connects to Tor.
"""
import importlib.machinery
import importlib.util
import os
import socket
import threading
from types import SimpleNamespace

import pytest

TREE = os.environ["TREE"]


@pytest.fixture(scope="module")
def og():
    loader = importlib.machinery.SourceFileLoader(
        "onion_grater_under_test", os.path.join(TREE, "usr/lib/onion-grater")
    )
    spec = importlib.util.spec_from_loader(loader.name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    mod.GLOBAL_ARGS = SimpleNamespace(
        debug=False,
        disable_filtering=False,
        print_requests=False,
        print_responses=False,
    )
    return mod


class Reply:
    def __init__(self, raw):
        self.raw = raw

    def raw_content(self):
        return self.raw


class FakeController:
    def __init__(self, alive=True):
        self.alive = alive
        self.closed = False

    def msg(self, line):
        return Reply("250-version=0.4.8\r\n250 OK\r\n")

    def get_version(self):
        return "0.4.8.10"

    def is_alive(self):
        return self.alive

    def close(self):
        self.closed = True


class RecordingWfile:
    def __init__(self):
        self.writes = []

    def write(self, data):
        self.writes.append(bytes(data))

    def flush(self):
        pass


def make_handler(controller, request, wfile, reconnect=None, commands=None):
    return SimpleNamespace(
        allowed_commands=commands or {},
        allowed_events={},
        client_address=("10.137.0.5", 40000),
        client_pid=None,
        controller=controller,
        debug_log=lambda *a, **k: None,
        filter_name="test",
        connect_to_real_control_port=reconnect,
        tor_browser_mode=False,
        request=request,
        server_address=("10.137.0.1", 951),
        wfile=wfile,
    )


def run_session(og, client_bytes, commands=None):
    """Serve client_bytes to a session and return what was written back."""
    request, client = socket.socketpair()
    request.settimeout(5)
    client.sendall(client_bytes)
    wfile = RecordingWfile()
    session = og.FilteredControlPortProxySession(
        make_handler(FakeController(), request, wfile, commands=commands)
    )
    session.handle()
    request.close()
    client.close()
    return wfile.writes


def test_reconnect_closes_the_replaced_controller(og):
    old, new = FakeController(), FakeController()
    request, client = socket.socketpair()
    handler = make_handler(old, request, RecordingWfile(), reconnect=lambda: new)
    session = og.FilteredControlPortProxySession(handler)
    session.recover_controller()
    assert session.controller is new
    assert old.closed
    assert not new.closed
    request.close()
    client.close()


def test_disconnect_closes_the_controller_after_a_reconnect(og):
    first = FakeController(alive=False)
    second = FakeController()
    request, client = socket.socketpair()
    # No request is waiting, so the first read times out, finds the
    # controller dead and reconnects. The stand-in reconnect then lets the
    # client quit.
    request.settimeout(0.05)

    def reconnect():
        client.sendall(b"QUIT\r\n")
        return second

    handler = og.FilteredControlPortProxyHandler.__new__(
        og.FilteredControlPortProxyHandler
    )
    handler.__dict__.update(
        vars(make_handler(None, request, request.makefile("wb", 0)))
    )
    handler.client_desc = "test"
    handler.filters = []
    handler.subscribed_event_listeners = []
    handler.connect_to_real_control_port = lambda: (
        first if handler.controller is None else reconnect()
    )
    handler.handle()
    assert second.closed
    request.close()
    client.close()


def test_concurrent_writes_do_not_interleave(og):
    class SlowWfile:
        def __init__(self):
            self.lock = threading.Lock()
            self.active = 0
            self.max_active = 0
            self.first = True
            self.second_inside = threading.Event()
            self.start_second = None

        def write(self, data):
            with self.lock:
                first, self.first = self.first, False
                self.active += 1
                self.max_active = max(self.max_active, self.active)
            if first:
                # While this write is in progress, let another writer try.
                # The wait is bounded: a lock makes the second writer wait
                # for this write, so the event is then never set.
                self.start_second()
                self.second_inside.wait(0.3)
            else:
                self.second_inside.set()
            with self.lock:
                self.active -= 1

        def flush(self):
            pass

    wfile = SlowWfile()
    request, client = socket.socketpair()
    session = og.FilteredControlPortProxySession(
        make_handler(FakeController(), request, wfile)
    )
    second = threading.Thread(target=session.respond, args=("650 BW 1 1",))
    wfile.start_second = second.start
    session.respond("250 OK")
    second.join(5)
    assert not second.is_alive()
    assert wfile.max_active == 1
    request.close()
    client.close()


def test_protocolinfo_answer_is_one_write(og):
    writes = run_session(og, b"PROTOCOLINFO 1\r\nQUIT\r\n")
    assert writes[0] == (
        b"250-PROTOCOLINFO 1\r\n250-AUTH METHODS=NULL\r\n"
        b'250-VERSION Tor="0.4.8.10"\r\n250 OK\r\n'
    )
    assert writes[1] == b"250 closing connection\r\n"


def test_line_that_is_not_a_command_gets_a_reply(og):
    writes = run_session(og, b" GETINFO version\r\nQUIT\r\n")
    assert writes == [b"510 Command filtered\r\n", b"250 closing connection\r\n"]


def test_filtered_command_still_gets_510(og):
    writes = run_session(og, b"GETINFO version\r\nQUIT\r\n")
    assert writes == [b"510 Command filtered\r\n", b"250 closing connection\r\n"]


def test_allowed_command_is_still_proxied(og):
    writes = run_session(
        og,
        b"GETINFO version\r\nQUIT\r\n",
        commands={"GETINFO": [{"pattern": "version"}]},
    )
    assert writes == [
        b"250-version=0.4.8\r\n250 OK\r\n",
        b"250 closing connection\r\n",
    ]
