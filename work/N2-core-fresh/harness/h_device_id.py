#!/usr/bin/env python3
"""N2 harness: device_id <-> qrexec-argument encoding in qubes/device_protocol.py.

Run with PYTHONPATH=<tree>:<tree>/test-packages on the pre tree (e27c86b6) and the
post tree (d6f47cb4). Real code, no mocks of the code under test.

Property P1 (post only): if repr_for_qarg accepts a device_id, then
from_qarg(repr_for_qarg) gives back the same port and device_id.
"""
import itertools
import json
import random
import sys

import qubes.device_protocol as dp
from qubes.device_protocol import Port, VirtualDevice


class FakeVM:
    def __init__(self, name):
        self.name = name

    def __str__(self):
        return self.name

    def __hash__(self):
        return hash(self.name)

    def __eq__(self, other):
        return getattr(other, "name", None) == self.name


vm = FakeVM("vm")
domains = {"vm": vm}
HAS_CHECK = hasattr(VirtualDevice, "check_device_id_for_qarg")

ALPHA_SMALL = "a_:+*?.-"
ALPHA_BIG = "aZ09-_.:+*? /\u00e9'\"\\$"


def roundtrip(device_id):
    dev = VirtualDevice(Port(vm, "4-1", "usb"), device_id)
    try:
        qarg = dev.repr_for_qarg
    except dp.UnexpectedDeviceProperty:
        return "rejected", None
    parsed = VirtualDevice.from_qarg(qarg, "usb", domains)
    ok = parsed.port == dev.port and parsed.device_id == dev.device_id
    return ("ok" if ok else "LOSSY"), (qarg, parsed.device_id)


def main():
    res = {"has_check": HAS_CHECK, "counts": {}, "lossy_examples": []}
    counts = res["counts"]

    def record(device_id):
        status, detail = roundtrip(device_id)
        counts[status] = counts.get(status, 0) + 1
        if status == "LOSSY" and len(res["lossy_examples"]) < 12:
            res["lossy_examples"].append(
                {"device_id": device_id, "qarg": detail[0], "parsed": detail[1]}
            )

    # exhaustive, short ids over the characters the encoding treats specially
    n = 0
    for length in range(0, 6):
        for tup in itertools.product(ALPHA_SMALL, repeat=length):
            record("".join(tup))
            n += 1
    # ids around the 7-char "unknown interface" token
    for pre, mid, post in itertools.product(
        ("", "a", "_", ":"), ("_" * k for k in range(5, 16)), ("", "b", "_", ":")
    ):
        record(pre + mid + post)
        n += 1
    for pre, post in itertools.product(("", "a:", "_"), ("", ":b", "_", "*")):
        record(pre + "?******" + post)
        n += 1
    # random longer ids, wider alphabet (non-ASCII, quotes, spaces)
    rnd = random.Random(20261212)
    for _ in range(200000):
        record("".join(rnd.choice(ALPHA_BIG) for _ in range(rnd.randint(1, 24))))
        n += 1
    res["total"] = n

    # named cases
    named = {}
    for device_id in (
        "03eb:2403:v1.2.2+dev:u030000",  # qubes-issues#11143
        "0000:0000::?******",
        "0000:0000::?******:_______",
        "a_______b",
        "",
        "*",
        "_",
        "\u0430bc",  # Cyrillic a
    ):
        status, detail = roundtrip(device_id)
        named[device_id] = {"status": status, "detail": detail}
    res["named"] = named
    json.dump(res, sys.stdout, indent=1, ensure_ascii=True)
    print()


if __name__ == "__main__":
    main()
