#!/usr/bin/python3
"""Check status_net() and the qubesd error entry of qubes-i3status.py."""
import asyncio
import contextlib
import importlib.machinery
import importlib.util
import io
import json
import sys
from pathlib import Path
from unittest import mock

import qubesadmin
from qubesadmin import exc as qadmin_exc

path = Path(sys.argv[1]) / "qubes-i3status.py"
with mock.patch.object(qubesadmin, "Qubes"):
    loader = importlib.machinery.SourceFileLoader("i3status", str(path))
    spec = importlib.util.spec_from_loader("i3status", loader)
    i3status = importlib.util.module_from_spec(spec)
    loader.exec_module(i3status)

failed = False


class Netvm:
    name = "sys-net"
    netvm = None
    provides_network = True

    @staticmethod
    def is_running():
        return True

    @staticmethod
    def run(command):
        if command.startswith("ip "):
            return b"2: wlan0    inet 10.0.0.2/24 brd 10.0.0.255\n", b""
        ssid = "Caf\u00e9 WiFi"
        return ("\tSSID: %s\n" % ssid).encode("utf-8"), b""


i3status.app = mock.Mock(domains=[Netvm()])
try:
    entries = i3status.status_net()
    text = entries[0]["full_text"]
    assert text == "sys-net: 10.0.0.2 Caf\u00e9 WiFi", text
    print("ok: status_net() reads a UTF-8 SSID")
except Exception as err:  # pylint: disable=broad-except
    print("FAIL: status_net() with a UTF-8 SSID: %r" % (err,))
    failed = True


class Stop(Exception):
    pass


async def stop_after_first_loop(_seconds):
    raise Stop()


def run_painter():
    output = io.StringIO()
    with contextlib.redirect_stdout(output), contextlib.ExitStack() as stack:
        stack.enter_context(mock.patch.object(
            i3status, "status_qubes",
            side_effect=qadmin_exc.QubesDaemonCommunicationError("no qubesd")))
        for name in ("status_bat", "status_load", "status_volume",
                     "status_time"):
            stack.enter_context(
                mock.patch.object(i3status, name, return_value=None))
        stack.enter_context(
            mock.patch.object(i3status, "sleep", stop_after_first_loop))
        with contextlib.suppress(Stop):
            asyncio.run(i3status.painter(None))
    return output.getvalue()


try:
    line = [l for l in run_painter().splitlines() if l.startswith(",")][0]
    assert json.loads(line[1:])[0]["name"] == "qubesd", line
    print("ok: connection failure is shown as the first entry")
except Exception as err:  # pylint: disable=broad-except
    print("FAIL: connection failure entry: %r" % (err,))
    failed = True

sys.exit(1 if failed else 0)
