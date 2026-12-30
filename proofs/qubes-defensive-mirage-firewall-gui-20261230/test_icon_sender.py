#!/usr/bin/env python3
"""Tests for window-icon-updater/icon-sender of qubes-gui-agent-linux.

usage: test_icon_sender.py PATH_TO_ICON_SENDER

The X connection is replaced by small stand-ins, so no X server is needed.
"""
import importlib.machinery
import importlib.util
import struct
import sys
import types
import unittest
from types import SimpleNamespace

ATOM_NET_WM_ICON = 999
ATOM_WM_HINTS = 35
PIXMAP_ID = 101
MASK_ID = 102


def stub_xcffib():
    """Use the real xcffib if it is installed, otherwise a stand-in."""
    try:
        import xcffib  # pylint: disable=unused-import
        return
    except ImportError:
        pass
    xcffib = types.ModuleType("xcffib")
    xproto = types.ModuleType("xcffib.xproto")
    xproto.CW = SimpleNamespace(EventMask=1)
    xproto.EventMask = SimpleNamespace(PropertyChange=1, SubstructureNotify=2)
    xproto.Atom = SimpleNamespace(CARDINAL=6, WM_HINTS=ATOM_WM_HINTS)
    xproto.GetPropertyType = SimpleNamespace(Any=0)
    xproto.ImageFormat = SimpleNamespace(ZPixmap=2)
    for name in ("BadWindow", "WindowError", "AccessError", "DrawableError"):
        setattr(xproto, name, type(name, (Exception,), {}))
    for name in ("CreateNotifyEvent", "MapNotifyEvent", "PropertyNotifyEvent"):
        setattr(xproto, name, type(name, (), {}))
    xcffib.xproto = xproto
    xcffib.connect = lambda: None
    sys.modules["xcffib"] = xcffib
    sys.modules["xcffib.xproto"] = xproto


stub_xcffib()
LOADER = importlib.machinery.SourceFileLoader("icon_sender", sys.argv.pop(1))
SPEC = importlib.util.spec_from_loader("icon_sender", LOADER)
icon_sender = importlib.util.module_from_spec(SPEC)
LOADER.exec_module(icon_sender)


class Cookie:
    def __init__(self, value):
        self.value = value

    def reply(self):
        return self.value


class FakeCore:
    """The few X requests that icon-sender makes"""

    def __init__(self, net_wm_icon=None, hints=None, geometry=None, image=None):
        self.net_wm_icon = net_wm_icon
        self.hints = hints
        self.geometry = geometry or {}
        self.image = image or {}

    # pylint: disable=invalid-name,too-many-arguments,unused-argument
    def GetProperty(self, delete, w, prop, typ, offset, length):
        if prop == ATOM_NET_WM_ICON:
            if self.net_wm_icon is None:
                return Cookie(SimpleNamespace(format=0))
            raw = struct.pack("%dI" % len(self.net_wm_icon), *self.net_wm_icon)
            return Cookie(SimpleNamespace(
                format=32, bytes_after=0, value_len=len(self.net_wm_icon),
                value=SimpleNamespace(buf=lambda: raw)))
        return Cookie(SimpleNamespace(
            value_len=len(self.hints),
            value=SimpleNamespace(to_atoms=lambda: self.hints)))

    def GetGeometry(self, drawable):
        depth, width, height = self.geometry[drawable]
        return Cookie(SimpleNamespace(depth=depth, width=width, height=height))

    def GetImage(self, fmt, drawable, x, y, w, h, mask):
        return Cookie(SimpleNamespace(
            data=SimpleNamespace(raw=self.image[drawable])))


def retriever(**kwargs):
    ret = object.__new__(icon_sender.IconRetriever)
    ret.atom_net_wm_icon = ATOM_NET_WM_ICON
    ret.conn = SimpleNamespace(core=FakeCore(**kwargs))
    return ret


def read_frame(stream):
    """Read one icon the way icon-receiver does: the window id, the size,
    then width * height pixels of four bytes. Returns the rest too."""
    wid, size, rest = stream.split(b"\n", 2)
    width, height = (int(n) for n in size.split())
    length = width * height * 4
    assert len(rest) >= length, (
        "frame for %dx%d has %d of %d pixel bytes: the receiver would read "
        "into the next frame" % (width, height, len(rest), length))
    return int(wid), (width, height), rest[:length], rest[length:]


def alphas(pixels):
    """The alpha byte of every pixel of an RGBA icon"""
    return [pixels[i + 3] for i in range(0, len(pixels), 4)]


class NetWmIconTest(unittest.TestCase):
    def describe(self, words):
        return retriever(net_wm_icon=words).describe_icon(0x2001)

    def test_complete_icon(self):
        wid, size, pixels, rest = read_frame(
            self.describe([2, 2, 1, 2, 3, 4]))
        self.assertEqual((wid, size, len(pixels), rest),
                         (0x2001, (2, 2), 16, b""))

    def test_truncated_icon_sends_no_frame(self):
        self.assertIsNone(self.describe([64, 64, 1, 2, 3, 4]))

    def test_truncated_icon_after_a_complete_one(self):
        payload = self.describe([2, 2, 1, 2, 3, 4, 64, 64, 5, 6])
        _, size, pixels, rest = read_frame(payload)
        self.assertEqual((size, len(pixels), rest), ((2, 2), 16, b""))

    def test_single_word_after_a_complete_icon(self):
        payload = self.describe([2, 2, 1, 2, 3, 4, 7])
        _, size, pixels, rest = read_frame(payload)
        self.assertEqual((size, len(pixels), rest), ((2, 2), 16, b""))

    def test_empty_icon_is_skipped(self):
        payload = self.describe([0, 5, 2, 2, 1, 2, 3, 4])
        _, size, _, rest = read_frame(payload)
        self.assertEqual((size, rest), ((2, 2), b""))

    def test_only_empty_icon_sends_no_frame(self):
        self.assertIsNone(self.describe([0, 0]))


class LegacyIconTest(unittest.TestCase):
    """Icons from WM_HINTS, as set by xterm and other old programs"""

    def describe(self, mask_depth, mask_size, mask_raw, width=16, height=32):
        ret = retriever(
            hints=[(1 << 2) | (1 << 5), 0, 0, PIXMAP_ID, 0, 0, 0, MASK_ID, 0],
            geometry={PIXMAP_ID: (24, width, height),
                      MASK_ID: (mask_depth,) + mask_size},
            image={PIXMAP_ID: b"\x11\x22\x33\x00" * (width * height),
                   MASK_ID: mask_raw})
        return ret.describe_icon(0x3001)

    def test_one_bit_mask_of_a_tall_icon(self):
        # four bytes per row, the first four pixels of each row are opaque
        payload = self.describe(1, (16, 32), b"\x0f\x00\x00\x00" * 32)
        _, size, pixels, rest = read_frame(payload)
        self.assertEqual((size, rest), ((16, 32), b""))
        self.assertEqual(alphas(pixels), ([255] * 4 + [0] * 12) * 32)

    def test_one_bit_mask_of_a_wide_icon(self):
        payload = self.describe(1, (32, 16), b"\x0f\x00\x00\x00" * 16,
                                width=32, height=16)
        _, size, pixels, _ = read_frame(payload)
        self.assertEqual(size, (32, 16))
        self.assertEqual(alphas(pixels), ([255] * 4 + [0] * 28) * 16)

    def test_eight_bit_mask(self):
        payload = self.describe(8, (16, 32), b"\x80" * (16 * 32))
        _, size, pixels, _ = read_frame(payload)
        self.assertEqual(size, (16, 32))
        self.assertEqual(alphas(pixels), [0x80] * (16 * 32))

    def test_mask_of_another_size_is_ignored(self):
        payload = self.describe(1, (8, 8), b"\x00" * 8)
        _, size, pixels, rest = read_frame(payload)
        self.assertEqual((size, rest), ((16, 32), b""))
        self.assertEqual(alphas(pixels), [255] * (16 * 32))


if __name__ == "__main__":
    unittest.main(verbosity=2)
