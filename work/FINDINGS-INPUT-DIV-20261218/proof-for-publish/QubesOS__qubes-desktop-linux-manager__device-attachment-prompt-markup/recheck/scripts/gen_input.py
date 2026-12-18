#!/usr/bin/env python3
import ctypes, os, struct, sys, time

EV_SYN, EV_KEY, EV_REL, EV_ABS, EV_MSC, EV_SW, EV_LED = 0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x11
SYN_REPORT = 0
KEY_A, KEY_ENTER, KEY_LEFTCTRL, KEY_LEFTMETA, KEY_F1 = 30, 28, 29, 125, 59
BTN_LEFT, BTN_RIGHT, BTN_MIDDLE, BTN_SIDE = 0x110, 0x111, 0x112, 0x113
BTN_TOOL_PEN, BTN_TOUCH, BTN_STYLUS = 0x140, 0x14a, 0x14b
REL_X, REL_Y = 0x00, 0x01
ABS_X, ABS_Y, ABS_Z = 0x00, 0x01, 0x02
MSC_SCAN = 0x04
SW_HEADPHONE_INSERT = 0x02
LED_CAPSL = 0x01

BITS_PER_LONG = ctypes.sizeof(ctypes.c_ulong) * 8
def bits_to_longs(n): return (n + BITS_PER_LONG - 1) // BITS_PER_LONG

EV_CNT, KEY_CNT, REL_CNT, ABS_CNT = 0x20, 0x300, 0x10, 0x40
MSC_CNT, LED_CNT, SND_CNT, FF_CNT, SW_CNT, INPUT_PROP_CNT = 0x08, 0x10, 0x08, 0x80, 0x10, 0x20

class InputAbsinfo(ctypes.Structure):
    _fields_ = [
        ("value", ctypes.c_int32),
        ("minimum", ctypes.c_int32),
        ("maximum", ctypes.c_int32),
        ("fuzz", ctypes.c_int32),
        ("flat", ctypes.c_int32),
        ("resolution", ctypes.c_int32),
    ]

class DeviceCaps(ctypes.Structure):
    _fields_ = [
        ("propbit", ctypes.c_ulong * bits_to_longs(INPUT_PROP_CNT)),
        ("evbit",   ctypes.c_ulong * bits_to_longs(EV_CNT)),
        ("keybit",  ctypes.c_ulong * bits_to_longs(KEY_CNT)),
        ("relbit",  ctypes.c_ulong * bits_to_longs(REL_CNT)),
        ("absbit",  ctypes.c_ulong * bits_to_longs(ABS_CNT)),
        ("mscbit",  ctypes.c_ulong * bits_to_longs(MSC_CNT)),
        ("ledbit",  ctypes.c_ulong * bits_to_longs(LED_CNT)),
        ("sndbit",  ctypes.c_ulong * bits_to_longs(SND_CNT)),
        ("ffbit",   ctypes.c_ulong * bits_to_longs(FF_CNT)),
        ("swbit",   ctypes.c_ulong * bits_to_longs(SW_CNT)),
    ]

class DeviceCapsMsg(ctypes.Structure):
    _fields_ = [
        ("caps", DeviceCaps),
        ("name", ctypes.c_char * 128),
        ("absinfo", InputAbsinfo * ABS_CNT),
    ]

class Hello(ctypes.Structure):
    _fields_ = [
        ("version", ctypes.c_uint32),
        ("caps_size", ctypes.c_uint32),
    ]

def set_bit(arr, bit):
    arr[bit // BITS_PER_LONG] |= (1 << (bit % BITS_PER_LONG))

def write_ev(fd, typ, code, val):
    t = time.time()
    sec = int(t)
    usec = int((t - sec) * 1e6)
    os.write(fd, struct.pack("llHHi", sec, usec, typ, code, val))

mode = sys.argv[1]
hold_s = float(sys.argv[2]) if len(sys.argv) > 2 else 4.0

msg = DeviceCapsMsg()
for ev in (EV_SYN, EV_KEY, EV_REL, EV_ABS, EV_MSC, EV_SW, EV_LED):
    set_bit(msg.caps.evbit, ev)
for k in (KEY_A, KEY_ENTER, KEY_LEFTCTRL, KEY_LEFTMETA, KEY_F1, BTN_LEFT, BTN_MIDDLE, BTN_SIDE, BTN_TOOL_PEN, BTN_TOUCH, BTN_STYLUS):
    set_bit(msg.caps.keybit, k)
set_bit(msg.caps.relbit, REL_X)
set_bit(msg.caps.relbit, REL_Y)
for a in (ABS_X, ABS_Y, ABS_Z):
    set_bit(msg.caps.absbit, a)
msg.absinfo[ABS_X].minimum, msg.absinfo[ABS_X].maximum = 0, 32767
msg.absinfo[ABS_Y].minimum, msg.absinfo[ABS_Y].maximum = 0, 32767
msg.absinfo[ABS_Z].minimum, msg.absinfo[ABS_Z].maximum = 0, 0
set_bit(msg.caps.mscbit, MSC_SCAN)
set_bit(msg.caps.swbit, SW_HEADPHONE_INSERT)
set_bit(msg.caps.ledbit, LED_CAPSL)

msg.name = (f"e2e-ver-fake-{mode}").encode("ascii")

hello = Hello(version=1, caps_size=ctypes.sizeof(DeviceCapsMsg))
os.write(1, bytes(hello))
os.write(1, bytes(msg))
sys.stderr.write(f"sent hello+caps mode={mode} sizeof(DeviceCapsMsg)={ctypes.sizeof(DeviceCapsMsg)}\n")
sys.stderr.flush()

time.sleep(1.5)

sent = []
def emit(t, c, v):
    write_ev(1, t, c, v)
    sent.append((t, c, v))

if mode == "mouse":
    emit(EV_KEY, KEY_LEFTCTRL, 1); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_KEY, KEY_A, 1); emit(EV_KEY, KEY_A, 0); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_KEY, KEY_F1, 1); emit(EV_KEY, KEY_F1, 0); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_KEY, KEY_LEFTCTRL, 0); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_ABS, ABS_X, 5000); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_MSC, MSC_SCAN, 0x1e); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_SW, SW_HEADPHONE_INSERT, 1); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_LED, LED_CAPSL, 1); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_REL, REL_X, 4); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_REL, REL_X, -4); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_KEY, BTN_SIDE, 1); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_KEY, BTN_SIDE, 0); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_KEY, BTN_LEFT, 1); emit(EV_SYN, SYN_REPORT, 0)
elif mode == "tablet":
    emit(EV_KEY, KEY_LEFTMETA, 1); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_KEY, KEY_A, 1); emit(EV_KEY, KEY_A, 0); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_KEY, KEY_ENTER, 1); emit(EV_KEY, KEY_ENTER, 0); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_KEY, KEY_LEFTMETA, 0); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_MSC, MSC_SCAN, 0x1e); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_SW, SW_HEADPHONE_INSERT, 1); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_LED, LED_CAPSL, 1); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_ABS, ABS_Z, 100); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_ABS, ABS_X, 16000); emit(EV_ABS, ABS_Y, 12000)
    emit(EV_KEY, BTN_TOOL_PEN, 1); emit(EV_KEY, BTN_TOUCH, 1); emit(EV_SYN, SYN_REPORT, 0)
    emit(EV_ABS, ABS_X, 16500); emit(EV_ABS, ABS_Y, 12500); emit(EV_SYN, SYN_REPORT, 0)

sys.stderr.write(f"sent {len(sent)} events, sleeping {hold_s}s before EOF\n")
sys.stderr.flush()
time.sleep(hold_s)
sys.stderr.write("closing stream (EOF)\n")
sys.stderr.flush()
