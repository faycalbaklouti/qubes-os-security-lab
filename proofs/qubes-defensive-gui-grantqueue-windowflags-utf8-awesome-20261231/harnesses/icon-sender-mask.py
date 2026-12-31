#!/usr/bin/env python3
"""Run the real IconRetriever.get_icons() of icon-sender on legacy WM_HINTS
icons, with a fake X connection.

usage: icon-sender-mask.py PATH-TO-icon-sender

Expected: base FAIL, fixed PASS.
"""
import importlib.machinery
import importlib.util
import struct
import sys
import types

MODULE = None
ICON_PIXMAP = 0x10
ICON_MASK = 0x11
WM_HINTS = 35
NET_WM_ICON_ATOM = 1


def load_icon_sender(path):
    """Import icon-sender with a stand-in for the xcffib module."""
    xcffib = types.ModuleType('xcffib')
    xproto = types.ModuleType('xcffib.xproto')

    class XprotoError(Exception):
        pass

    for name in ('BadWindow', 'WindowError', 'AccessError', 'DrawableError'):
        setattr(xproto, name, type(name, (XprotoError,), {}))
    xproto.Atom = types.SimpleNamespace(CARDINAL=6, WM_HINTS=WM_HINTS)
    xproto.GetPropertyType = types.SimpleNamespace(Any=0)
    xproto.ImageFormat = types.SimpleNamespace(ZPixmap=2)
    xproto.CW = types.SimpleNamespace(EventMask=2048)
    xproto.EventMask = types.SimpleNamespace(PropertyChange=4194304)
    xcffib.xproto = xproto
    xcffib.connect = lambda: None
    sys.modules['xcffib'] = xcffib
    sys.modules['xcffib.xproto'] = xproto

    loader = importlib.machinery.SourceFileLoader('icon_sender', path)
    spec = importlib.util.spec_from_loader('icon_sender', loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class Reply:
    def __init__(self, **kwargs):
        self.__dict__.update(kwargs)


class Cookie:
    def __init__(self, reply):
        self._reply = reply

    def reply(self):
        return self._reply


class FakeCore:
    """Answers the requests get_icons() makes for a legacy icon."""

    def __init__(self, pixmap, mask):
        # (depth, width, height, raw image data)
        self.drawables = {ICON_PIXMAP: pixmap, ICON_MASK: mask}

    def GetProperty(self, delete, window, atom, prop_type, offset, length):
        if atom == NET_WM_ICON_ATOM:
            return Cookie(Reply(format=0, value_len=0, bytes_after=0))
        hints = [0b100 | 0b100000, 0, 0, ICON_PIXMAP, 0, 0, 0, ICON_MASK, 0]
        return Cookie(Reply(
            value_len=len(hints),
            value=types.SimpleNamespace(to_atoms=lambda: hints)))

    def GetGeometry(self, drawable):
        depth, width, height, _ = self.drawables[drawable]
        return Cookie(Reply(depth=depth, width=width, height=height))

    def GetImage(self, fmt, drawable, x, y, width, height, plane_mask):
        raw = self.drawables[drawable][3]
        return Cookie(Reply(data=types.SimpleNamespace(raw=raw)))


def get_icons(pixmap, mask):
    retriever = object.__new__(MODULE.IconRetriever)
    retriever.atom_net_wm_icon = NET_WM_ICON_ATOM
    retriever.conn = types.SimpleNamespace(core=FakeCore(pixmap, mask))
    return retriever.get_icons(1)


def one_bit_rows(width, height, cleared):
    """Rows padded to 32 bits, all bits set except the (x, y) in cleared."""
    row = (width + 31) // 32 * 4
    data = bytearray(b'\xff' * (row * height))
    for x, y in cleared:
        data[y * row + x // 8] &= ~(1 << (x % 8)) & 0xff
    return bytes(data)


def check_one_bit_mask(width, height):
    clear = (width - 1, height - 1)
    pixmap = (1, width, height, one_bit_rows(width, height, []))
    mask = (1, width, height, one_bit_rows(width, height, [clear]))
    icons = get_icons(pixmap, mask)
    pixels = icons[(width, height)]
    index = clear[0] + clear[1] * width
    assert len(pixels) == width * height, len(pixels)
    assert pixels[index] == 0x007f7f7f, \
        'pixel %d is 0x%08x, expected 0x007f7f7f' % (index, pixels[index])
    others = [i for i, p in enumerate(pixels) if p != 0xff7f7f7f]
    assert others == [index], 'masked pixels: %r' % others[:8]


def check_eight_bit_mask():
    width, height = 8, 4
    colors = struct.pack('%dI' % (width * height), *[0x00112233] * (width * height))
    pixmap = (24, width, height, colors)
    mask = (8, width, height, bytes(range(width * height)))
    pixels = get_icons(pixmap, mask)[(width, height)]
    for index, pixel in enumerate(pixels):
        expected = (index << 24) | 0x00112233
        assert pixel == expected, \
            'pixel %d is 0x%08x, expected 0x%08x' % (index, pixel, expected)


def check_mismatched_mask():
    pixmap = (1, 16, 16, one_bit_rows(16, 16, []))
    mask = (1, 32, 32, one_bit_rows(32, 32, []))
    try:
        get_icons(pixmap, mask)
    except MODULE.NoIconError:
        return
    raise AssertionError('an icon with a larger mask was accepted')


def main():
    global MODULE  # pylint: disable=global-statement
    MODULE = load_icon_sender(sys.argv[1])
    cases = [
        ('1-bit mask of a 16x32 icon (taller than wide)',
         lambda: check_one_bit_mask(16, 32)),
        ('1-bit mask of a 32x16 icon (wider than tall)',
         lambda: check_one_bit_mask(32, 16)),
        ('1-bit mask of a 32x32 icon', lambda: check_one_bit_mask(32, 32)),
        ('8-bit mask of an 8x4 icon', check_eight_bit_mask),
        ('mask larger than the icon is skipped', check_mismatched_mask),
    ]
    failed = False
    for name, case in cases:
        try:
            case()
        except Exception as err:  # pylint: disable=broad-except
            failed = True
            print('  FAIL: %s (%s: %s)' % (name, type(err).__name__, err))
        else:
            print('  PASS: %s' % name)
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
