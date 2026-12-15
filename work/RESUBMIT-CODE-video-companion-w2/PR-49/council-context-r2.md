# Context for the PR 49 revision (round 2), base main b9a06e9

## Revised PLAN.md (decisions after round 1)
# PLAN: QubesOS/qubes-video-companion#49, revision by its code author

## Problem

`qvm-device webcam list` fails in qubesd when a qube publishes malformed webcam data in its own QubesDB. The three reported values are: a parent without a colon (`ValueError` from unpacking `split(":", maxsplit=1)`), a parent that points back to the webcam itself (`webcam:video0`: the lookup builds the same `WebcamDevice` again and `vendor`/`name`/`device_id` recurse until `RecursionError`), and a format with non-ASCII bytes (`decode("ascii", errors="strict")` raises `UnicodeDecodeError`).

A fourth way follows from the same parsing. The parent identifier becomes a QubesDB path in the USB extension (`/qubes-usb-devices/<ident>`). The QubesDB client refuses a path with a character outside `[A-Za-z0-9_/.:@-]` or of 64 bytes or more (`verify_path()` in `client/qdb-client.c`, `QDB_MAX_PATH 64`). The Python binding then raises `qubesdb.Error` unless errno happens to be `ENOENT`. So `usb:2-1+x` or a very long identifier can break the listing too. This will be checked live.

## Owner note (qubes-code-quality C1.2)

1. Owner: `WebcamDevice._get_parent_device()` parses `/webcam-devices/<port>/parent`; the `formats` property parses `/formats/*`.
2. Existing pieces: the file's pattern for untrusted values used as identifiers is a full-match regex on the raw bytes, then decoding (`attachment` with `connected_to_re`, lines 131-148). `format_re` and its warning branch reject bad formats. `_sanitize()` has one caller, the parent parse.
3. Siblings: the sender (`scripts/udev-handler`) writes only `parent=usb:<sysfs name>` ("for now support only USB parent device"). The kernel names USB devices `"%d-%s"` from the bus number (below `USB_MAXBUS`, 64) and `devpath` (`char devpath[16]`, so at most 15 digits and dots). A USB device has no parent (usb-proxy `core3ext.py`: "A USB device has no parents.").
4. Places this patch changes: `_get_parent_device`, `formats`, the module's regex list, and the deletion of `_sanitize` and `import string`, which lose their only user.

## Options

A. The current head `8cc65e2` (+15 -5): `parent_re` allows `usb|pci` and `[A-Za-z0-9_.-]{1,64}`, so an identifier of 45 or more characters still makes an invalid path. It also adds a new warning, writes the format warning branch twice, and leaves `_sanitize` unused.
B. Round 1's plan: `partition(":")`, `parent_devclass != "usb"`, and `errors="replace"`. It fixes the three reported values but passes any `_sanitize`d identifier to the USB lookup, which keeps the fourth way open.
C. Validate the whole parent value with one bounded full-match bytes regex, `rb"\Ausb:[0-9]{1,2}-[0-9.]{1,15}\Z"`, then decode it as `attachment` does. Delete `_sanitize` and `import string`. Keep B's `errors="replace"` for formats, so the existing check and warning reject non-ASCII values. Measured: +8 -20.

## Trade-offs

- C validates once, with the file's own pattern for identifiers. The decoded value is exactly the matched value, with no lossy step. It adds no warning wording (an invalid parent returns `None` silently, as an empty one does today) and no second format handler.
- C deletes 14 lines of the maintainer's helper, but that helper has no caller once the parent is matched in full.
- C's one behaviour change beyond the crash: a parent that isn't a USB device name is ignored, and the webcam is listed without parent details. The sender in this repository never writes anything else.
- `errors="ignore"` would turn `\xff\xfe640x480x30` into an accepted format. `"replace"` leaves a character that `format_re` rejects.

## Maintainers' preference, with evidence

- The guide asks for "Strict, simple validation: full-match regexes for names from other qubes" (section 7, qubes-video-companion#42) and says each QubesDB value is "matched against name_re, device_re, connected_to_re or format_re" (section 2).
- Allow-lists over deny-lists: omeg on qubes-core-agent-windows#21. Small steps: qubes-video-companion#24.
- The original extension (`dcd9cdc`) used `_sanitize` then `split`. Nothing in its history asks to keep `_sanitize` for other uses.

## Tests

The repository has no unit tests. Its integration tests (`tests/qvctests/integ.py`) are `qubes.tests.SystemTestCase` classes run by openQA. They start their own qubesd (`qubes/tests/__init__.py:918`) and need QVC in the template, so they can't run on the shared bare-metal hosts. No contributor commit in this repository adds one.

The live test will be on Qubes OS 4.3.2 (perf3bm, KSM off). The dom0 package is built from `main` and from this commit, and three arms run: stock, patched, stock again. One throwaway backend qube writes each case alone:
- absent parent (control);
- a valid parent `usb:2-1` whose USB device exists in the backend's QubesDB (control: the parent's details must show);
- `webcam:video0`;
- `nocolon`;
- `usb:2-1+x`;
- a 60-digit identifier;
- mixed formats `640x480x30`, `\xff\xfe640x480x30` and `320x240x15`, where exactly the two valid formats must stay (read from `admin.vm.device.webcam.Available`).

The normal-use regression: a vivid webcam published by the real sender is listed with its formats. Then CI's shellcheck and pylint run on base and head.

## Choice

C, after round 1 (GPT 6.3 Astra chose C narrowed to USB; the QubesDB finding settles it). Commit `dc1cc656`, subject "Ignore malformed webcam parent and format entries" (unprefixed, capitalised, as marmarek's `core3ext` commits are), a two-sentence body, `Fixes QubesOS/qubes-issues#11381` last.

## core3ext/qvc/__init__.py after the commit, lines 1-170 (numbered)
```python
     1	# Copyright (C) 2025 Marek Marczykowski-Górecki
     2	#                               <marmarek@invisiblethingslab.com>
     3	# Licensed under the MIT License. See LICENSE file for details.
     4	import asyncio
     5	import contextlib
     6	import os
     7	import re
     8	import subprocess
     9	from typing import Optional, List
    10	
    11	import qubes.device_protocol
    12	import qubes.ext
    13	from qubes.device_protocol import DeviceInterface, Port
    14	from qubes.exc import QubesException
    15	from qubes.ext import utils
    16	from qubes.utils import sanitize_stderr_for_log
    17	
    18	name_re = re.compile(r"\A[a-z0-9-]{1,12}\Z")
    19	device_re = re.compile(r"\A[a-z0-9/-]{1,64}\Z")
    20	connected_to_re = re.compile(rb"^[a-zA-Z][a-zA-Z0-9_.-]*$")
    21	format_re = re.compile(r"\A^[1-9][0-9]{0,3}x[1-9][0-9]{0,3}x[1-9][0-9]{0,2}\Z")
    22	parent_re = re.compile(rb"\Ausb:[0-9]{1,2}-[0-9.]{1,15}\Z")
    23	
    24	class WebcamDevice(qubes.device_protocol.DeviceInfo):
    25	    def __init__(self, port: qubes.device_protocol.Port):
    26	        if port.devclass != "webcam":
    27	            raise qubes.exc.QubesValueError(
    28	                f"Incompatible device class for input port: {port.devclass}"
    29	            )
    30	
    31	        # init parent class
    32	        super().__init__(port)
    33	
    34	        self._qdb_path = f"/webcam-devices/{port.port_id}"
    35	
    36	        self._formats = None
    37	
    38	    @property
    39	    def interfaces(self) -> List[DeviceInterface]:
    40	        return [DeviceInterface("u0e0200")]
    41	
    42	    @property
    43	    def vendor(self) -> str:
    44	        if self.parent_device:
    45	            return self.parent_device.vendor
    46	        return "unknown"
    47	
    48	    @property
    49	    def manufacturer(self) -> str:
    50	        if self.parent_device:
    51	            return self.parent_device.manufacturer
    52	        return "unknown"
    53	
    54	    @property
    55	    def product(self) -> str:
    56	        if self.parent_device:
    57	            return self.parent_device.product
    58	        return "unknown"
    59	
    60	    @property
    61	    def name(self) -> str:
    62	        if self.parent_device:
    63	            return f"Camera ({self.parent_device.name})"
    64	        return "Camera"
    65	
    66	    @property
    67	    def description(self) -> str:
    68	        if self.parent_device:
    69	            return f"Camera ({self.parent_device.description})"
    70	        return "Camera"
    71	
    72	    @property
    73	    def serial(self) -> str:
    74	        if self.parent_device:
    75	            return self.parent_device.serial
    76	        return "unknown"
    77	
    78	    @property
    79	    def device_id(self) -> str:
    80	        if self.parent_device:
    81	            return self.parent_device.device_id
    82	        return super().device_id
    83	
    84	    def _get_parent_device(self, port: Port):
    85	        if not port.backend_domain or not port.backend_domain.is_running():
    86	            return None
    87	        untrusted_parent_info = port.backend_domain.untrusted_qdb.read(
    88	            f"/webcam-devices/{port.port_id}/parent"
    89	        )
    90	        if not untrusted_parent_info:
    91	            return None
    92	        if not parent_re.match(untrusted_parent_info):
    93	            return None
    94	        parent_devclass, parent_ident = untrusted_parent_info.decode(
    95	            "ascii"
    96	        ).split(":")
    97	        try:
    98	            return port.backend_domain.devices[parent_devclass][
    99	                parent_ident
   100	            ]
   101	        except KeyError:
   102	            return qubes.device_protocol.UnknownDevice(
   103	                qubes.device_protocol.Port(
   104	                    port.backend_domain, parent_ident,
   105	                    devclass=parent_devclass
   106	                )
   107	            )
   108	    @property
   109	    def parent_device(self) -> Optional[qubes.device_protocol.DeviceInfo]:
   110	        """
   111	        The parent device, if any.
   112	        """
   113	        if self._parent is None:
   114	            self._parent = self._get_parent_device(self.port)
   115	        return self._parent
   116	
   117	    @property
   118	    def attachment(self):
   119	        if not self.backend_domain.is_running():
   120	            return None
   121	        untrusted_connected_to = self.backend_domain.untrusted_qdb.read(
   122	            self._qdb_path + "/connected-to"
   123	        )
   124	        if not untrusted_connected_to:
   125	            return None
   126	        if not connected_to_re.match(untrusted_connected_to):
   127	            self.backend_domain.log.warning(
   128	                f"Device {self.port_id} has invalid chars in connected-to "
   129	                "property"
   130	            )
   131	            return None
   132	        untrusted_connected_to = untrusted_connected_to.decode(
   133	            "ascii", errors="strict"
   134	        )
   135	        try:
   136	            connected_to = self.backend_domain.app.domains[
   137	                untrusted_connected_to
   138	            ]
   139	        except KeyError:
   140	            self.backend_domain.log.warning(
   141	                f"Device {self.port_id} has invalid VM name in connected-to "
   142	                f"property: {untrusted_connected_to}"
   143	            )
   144	            return None
   145	        return connected_to
   146	
   147	    @property
   148	    def formats(self):
   149	        if self._formats is None:
   150	            untrusted_formats = self.backend_domain.untrusted_qdb.multiread(
   151	                self._qdb_path + "/formats/"
   152	            )
   153	            formats = []
   154	            for _, untrusted_format in untrusted_formats.items():
   155	                untrusted_format = untrusted_format.decode(
   156	                    "ascii", errors="replace"
   157	                )
   158	                if not format_re.match(untrusted_format):
   159	                    self.backend_domain.log.warning("Invalid format")
   160	                    continue
   161	                formats.append(untrusted_format)
   162	            self._formats = " ".join(formats)
   163	        return self._formats
   164	
   165	    @property
   166	    def data(self):
   167	        """Return extra attributes for serialization"""
   168	        return {
   169	            "formats": self.formats,
   170	        }
```

## scripts/udev-handler lines 27-39 (the sender writes the parent)
```sh
parent=

# for now support only USB parent device
if [ "${ID_BUS-}" = "usb" ]; then
    parent_devpath=$(readlink -f "/sys/$DEVPATH/device")
    parent_devid="${parent_devpath##*/}"
    parent_devid="${parent_devid%%:*}"
    parent="usb:$parent_devid"
fi

if [ -n "$parent" ]; then
    qubesdb-write "/webcam-devices/$portid/parent" "$parent"
fi
```

## qubes-core-qubesdb client/qdb-client.c qdb_list() start and daemon/db-cmds.c verify_path() (upstream 047c33f)
```c
char **qdb_list(qdb_handle_t h, char *path, unsigned int *list_len) {
    struct qdb_hdr hdr;
    struct path_list *plist = NULL;
    struct path_list *plist_tmp;
    int count = 0;
    char **ret;

    if (!h)
        return NULL;
    if (!verify_path(path))
        return NULL;

...
static int verify_path(char *path) {
    int i;
    int path_len;

    path_len = (int)strlen(path);
    if (path_len >= QDB_MAX_PATH)
        return 0;
    for (i = 0; i < path_len; i++) {
        if (path[i] == 0)
            break;
        if (path[i] >= 'a' && path[i] <= 'z')
            continue;
        if (path[i] >= 'A' && path[i] <= 'Z')
            continue;
        if (path[i] >= '0' && path[i] <= '9')
            continue;
        switch (path[i]) {
            case '-':
                if (i)
                    break;
                /* leading dash forbidden */
                return 0;
            case '_':
            case '/':
            case '.':
            case ':':
            case '@':
                break;
            default:
                /* forbidden character in path */
                return 0;
        }
    }
    return 1;
}
94:#define QDB_MAX_PATH 64
```

## qubes-app-linux-usb-proxy qubesusbproxy/core3ext.py device-get:usb handler and USBDevice.parent_device (upstream e15ab90)
```python
    @qubes.ext.handler("device-get:usb")
    def on_device_get_usb(self, vm, event, port_id):
        # pylint: disable=unused-argument
        if not vm.is_running():
            return

        if vm.untrusted_qdb.list(
            "/qubes-usb-devices/" + port_id.replace(".", "_")
        ):
            yield USBDevice(Port(vm, port_id, "usb"))

...
    @property
    def parent_device(self) -> Optional[DeviceInfo]:
        """
        The parent device, if any.

        A USB device has no parents.
        """
        return None
```

## Linux USB device names (torvalds/linux master): drivers/usb/core/usb.c usb_alloc_dev() builds devpath with snprintf(dev->devpath, sizeof(dev->devpath), "%s.%d", ...) and dev_set_name(&dev->dev, "%d-%s", bus->busnum, dev->devpath); include/linux/usb.h: char devpath[16]; drivers/usb/core/hcd.c: #define USB_MAXBUS 64, busnum = idr_alloc(&usb_bus_idr, bus, 1, USB_MAXBUS, GFP_KERNEL).

## Round 1 (plan) critique by GPT 6.3 Astra and the author's responses
# Responses, council RESUBMIT-CODE-video-companion-w2-49 round 1 (plan)

Author: Claude Opus 5.5 (writer gate; Fable 5.2 unavailable at lane start). The round is `incomplete`: GPT 6.3 Astra answered, and both Gemini critics (4 Neon, 4 Carbon) timed out at 900 s with empty answers, which counts as not done. Round 2 runs again with both other families.

`git diff --shortstat` against `main`:
- before the round: `1 file changed, 15 insertions(+), 5 deletions(-)` (PR head `8cc65e2`);
- after it: `1 file changed, 8 insertions(+), 20 deletions(-)` (commit `dc1cc656`, tree `0e9e7fc0`).

The file shrinks by 12 lines, and added lines drop from 15 to 8. The 15 extra deletions are `_sanitize` and `import string`, which lose their only user.

## GPT 6.3 Astra

BLOCKING
1. "B validates the parent class but not the parent identifier". Accepted, fixed in the owner (`_get_parent_device`) with no new branch: one bounded full-match bytes regex, `parent_re = rb"\Ausb:[0-9]{1,2}-[0-9.]{1,15}\Z"`, then decoding, as `attachment` does. New evidence makes this required rather than stylistic. The identifier becomes the QubesDB path `/qubes-usb-devices/<ident>` in the USB extension. qubes-core-qubesdb's client `qdb_list()` runs `verify_path()`, which rejects characters outside `[A-Za-z0-9_/.:@-]` and paths of `QDB_MAX_PATH` (64) bytes or more. The Python binding raises `qubesdb.Error` unless errno is `ENOENT`. The bounds follow the kernel's USB names, `"%d-%s"` from the bus number (below `USB_MAXBUS`, 64) and `char devpath[16]`: at most 18 characters, so the path stays at most 37 bytes. `_sanitize` and `import string` are deleted. Case B (`usb:2-1+x`, 60-digit identifier) is added to the live test.
2. "Add a focused listing regression test in the existing fixture". Rejected, with the reason. `tests/qvctests/integ.py` holds `qubes.tests.SystemTestCase` classes (through `ExtraTestCase`). They start their own qubesd servers (qubes-core-admin `qubes/tests/__init__.py:918`) and skip unless QVC is installed in the template, so a new test there couldn't be run on the shared bare-metal hosts. A test we can't run in its three arms isn't evidence (qubes-code-quality C4.2). Every commit under `tests/` in this repository is marmarek's (`git log -- tests/`), and no contributor fix carries one; C4.1 covers repositories without unit tests ("verified by ... testing the installed package"). The limitation is recorded, and the installed-package test runs in three arms.
3. "The regression check can miss lost formats". Accepted. Added: a mixed-format case (`640x480x30`, `\xff\xfe640x480x30`, `320x240x15`) whose retained list must be exactly `640x480x30 320x240x15`, read from qubesd's `admin.vm.device.webcam.Available` answer; an absent-parent control; and a valid `usb:2-1` parent whose USB device exists in the backend's QubesDB, whose details must show. Each case runs alone on the stock, patched and stock-again packages.

NON-BLOCKING
4. Keep both changes in the extension. Agreed.
5. USB only, no `pci`. Agreed (in `parent_re`).
6. Keep `errors="replace"` for formats. Agreed, kept.
7. No new parent warning. Agreed: an invalid parent returns `None` silently, as an empty one already does.
8. CI's shellcheck and pylint on both revisions. Accepted. CI's two commands run on base and head. Since CI's pylint doesn't cover `core3ext`, pylint also runs on `core3ext/qvc/__init__.py` with qubes-core-admin on the path, for information only.
9. "dead today, because split raises before it" is wrong. Fixed: the claim is gone from PLAN.md; the guard did catch `usb:`.
10. "The VM side" and "No sender writes another class". Fixed: "the sender in this repository never writes anything else".
11. The plan's opening. Fixed: PLAN.md opens with the listing failure.
12. "It is verified live". Fixed: "The live test will be on ...".
13. The `block.py` claim overstates. Fixed: PLAN.md says only that `dcd9cdc` used `_sanitize` then `split`.
14. Keep the unprefixed subject and `Fixes QubesOS/qubes-issues#11381`. Agreed.

CHOICE C narrowed to USB: adopted.
