"""Drive icon-receiver's retrieve/set path against a real X server (Xvfb)."""
import asyncio
import importlib.machinery
import importlib.util
import sys

import xcffib
import xcffib.xproto as xproto

loader = importlib.machinery.SourceFileLoader('icon_receiver', sys.argv[1])
spec = importlib.util.spec_from_loader('icon_receiver', loader)
mod = importlib.util.module_from_spec(spec)
loader.exec_module(mod)

conn = xcffib.connect()
root = conn.get_setup().roots[0].root
print('X server maximum request length (4-byte units):',
      conn.get_maximum_request_length())
receiver = mod.IconReceiver.__new__(mod.IconReceiver)
receiver.conn = conn
receiver.atom_net_wm_icon = conn.core.InternAtom(
    False, len('_NET_WM_ICON'), '_NET_WM_ICON').reply().atom


def window():
    wid = conn.generate_id()
    conn.core.CreateWindow(0, wid, root, 0, 0, 10, 10, 0,
                           xproto.WindowClass.InputOutput, 0, 0, [])
    return wid


async def receive(width, height):
    reader = asyncio.StreamReader(limit=1024)
    reader.feed_data('{} {}\n'.format(width, height).encode())
    reader.feed_data(b'\xff' * (width * height * 4))
    reader.feed_eof()
    return await receiver.retrieve_icon_for_window(reader, '0x73d216')


def x_alive():
    try:
        conn.core.GetInputFocus().reply()
        return 'X connection OK'
    except Exception as e:  # pylint: disable=broad-except
        return 'X connection LOST ({}: {})'.format(type(e).__name__, e)


# qube A sends the largest icons, then qube B sends an ordinary one
for qube, (w, h) in [('A', (2048, 2047)), ('A', (2048, 2048)),
                     ('B', (16, 16))]:
    try:
        receiver.set_icon_for_window(window(), asyncio.run(receive(w, h)))
        print('qube {} icon {}x{}: sent; {}'.format(qube, w, h, x_alive()))
    except ValueError as e:
        print('qube {} icon {}x{}: rejected ({}); {}'.format(
            qube, w, h, e, x_alive()))
    except Exception as e:  # pylint: disable=broad-except
        print('qube {} icon {}x{}: {}: {}; {}'.format(
            qube, w, h, type(e).__name__, e, x_alive()))
