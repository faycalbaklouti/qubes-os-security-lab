"""Run with SDWDATE_GUI_CHECKOUT pointing at an sdwdate-gui checkout."""
import asyncio
import importlib
import os
import sys
import types

import pytest

PACKAGES = os.path.join(
    os.environ["SDWDATE_GUI_CHECKOUT"], "usr/lib/python3/dist-packages"
)


class RecordingWriter:
    def __init__(self):
        self.sent = []

    def write(self, data):
        self.sent.append(data[2:])

    async def drain(self):
        pass


@pytest.fixture
def client(monkeypatch):
    ## The shared module needs two libraries that the test host may lack.
    schema = types.ModuleType("schema")
    schema.Schema = lambda spec: spec
    schema.Optional = lambda key: key
    parser = types.ModuleType("strict_config_parser")
    parser.strict_config_parser = lambda *args, **kwargs: None
    monkeypatch.setitem(sys.modules, "schema", schema)
    monkeypatch.setitem(sys.modules, "strict_config_parser", parser)
    monkeypatch.syspath_prepend(PACKAGES)
    sys.modules.pop("sdwdate_gui.sdwdate_gui_client", None)
    return importlib.import_module("sdwdate_gui.sdwdate_gui_client")


def test_reconnect_sends_the_tor_status_again(client, monkeypatch):
    writer = RecordingWriter()
    client.GlobalData.sock_write = writer
    ## State left over from the connection to the server that went away.
    client.GlobalData.last_tor_status = "absent"

    async def open_connection():
        return True

    async def setup_connection():
        pass

    async def find_and_handle():
        await client.set_tor_status("absent")
        return False, True

    monkeypatch.setattr(client, "open_connection", open_connection)
    monkeypatch.setattr(client, "setup_connection", setup_connection)
    monkeypatch.setattr(
        client, "find_and_handle_tor_and_sdwdate_state", find_and_handle
    )
    client.GlobalData.watch_manager = object()

    assert asyncio.run(client.do_setup()) is True
    assert writer.sent == [b"set_tor_status absent"]
