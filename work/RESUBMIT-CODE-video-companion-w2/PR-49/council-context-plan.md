# Context for PR 49 (QubesOS/qubes-video-companion), base main b9a06e9

## Current PR head 8cc65e2 diff against main
```diff
diff --git a/core3ext/qvc/__init__.py b/core3ext/qvc/__init__.py
index 263b7d5..d8e1d20 100644
--- a/core3ext/qvc/__init__.py
+++ b/core3ext/qvc/__init__.py
@@ -20,6 +20,7 @@ name_re = re.compile(r"\A[a-z0-9-]{1,12}\Z")
 device_re = re.compile(r"\A[a-z0-9/-]{1,64}\Z")
 connected_to_re = re.compile(rb"^[a-zA-Z][a-zA-Z0-9_.-]*$")
 format_re = re.compile(r"\A^[1-9][0-9]{0,3}x[1-9][0-9]{0,3}x[1-9][0-9]{0,2}\Z")
+parent_re = re.compile(rb"\A(usb|pci):([A-Za-z0-9_.-]{1,64})\Z")
 
 class WebcamDevice(qubes.device_protocol.DeviceInfo):
     def __init__(self, port: qubes.device_protocol.Port):
@@ -103,11 +104,14 @@ class WebcamDevice(qubes.device_protocol.DeviceInfo):
         )
         if not untrusted_parent_info:
             return None
-        parent_devclass, parent_ident = self._sanitize(
-            untrusted_parent_info
-        ).split(":", maxsplit=1)
-        if not parent_ident:
+        match = parent_re.match(untrusted_parent_info)
+        if not match:
+            port.backend_domain.log.warning(
+                f"Device {port.port_id} has invalid parent property"
+            )
             return None
+        parent_devclass = match.group(1).decode("ascii")
+        parent_ident = match.group(2).decode("ascii")
         try:
             return port.backend_domain.devices[parent_devclass][
                 parent_ident
@@ -166,7 +170,13 @@ class WebcamDevice(qubes.device_protocol.DeviceInfo):
             )
             formats = []
             for _, untrusted_format in untrusted_formats.items():
-                untrusted_format = untrusted_format.decode("ascii", errors="strict")
+                try:
+                    untrusted_format = untrusted_format.decode(
+                        "ascii", errors="strict"
+                    )
+                except UnicodeDecodeError:
+                    self.backend_domain.log.warning("Invalid format")
+                    continue
                 if not format_re.match(untrusted_format):
                     self.backend_domain.log.warning("Invalid format")
                     continue
```

## core3ext/qvc/__init__.py on main, lines 1-200 (numbered)
```python
     1	# Copyright (C) 2025 Marek Marczykowski-Górecki
     2	#                               <marmarek@invisiblethingslab.com>
     3	# Licensed under the MIT License. See LICENSE file for details.
     4	import asyncio
     5	import contextlib
     6	import os
     7	import re
     8	import string
     9	import subprocess
    10	from typing import Optional, List
    11	
    12	import qubes.device_protocol
    13	import qubes.ext
    14	from qubes.device_protocol import DeviceInterface, Port
    15	from qubes.exc import QubesException
    16	from qubes.ext import utils
    17	from qubes.utils import sanitize_stderr_for_log
    18	
    19	name_re = re.compile(r"\A[a-z0-9-]{1,12}\Z")
    20	device_re = re.compile(r"\A[a-z0-9/-]{1,64}\Z")
    21	connected_to_re = re.compile(rb"^[a-zA-Z][a-zA-Z0-9_.-]*$")
    22	format_re = re.compile(r"\A^[1-9][0-9]{0,3}x[1-9][0-9]{0,3}x[1-9][0-9]{0,2}\Z")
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
    84	    @staticmethod
    85	    def _sanitize(
    86	        untrusted_parent: bytes,
    87	        safe_chars: str = string.ascii_letters
    88	        + string.digits
    89	        + string.punctuation,
    90	    ) -> str:
    91	        untrusted_device_desc = untrusted_parent.decode(
    92	            "ascii", errors="ignore"
    93	        )
    94	        return "".join(
    95	            c if c in set(safe_chars) else "_" for c in untrusted_device_desc
    96	        )
    97	
    98	    def _get_parent_device(self, port: Port):
    99	        if not port.backend_domain or not port.backend_domain.is_running():
   100	            return None
   101	        untrusted_parent_info = port.backend_domain.untrusted_qdb.read(
   102	            f"/webcam-devices/{port.port_id}/parent"
   103	        )
   104	        if not untrusted_parent_info:
   105	            return None
   106	        parent_devclass, parent_ident = self._sanitize(
   107	            untrusted_parent_info
   108	        ).split(":", maxsplit=1)
   109	        if not parent_ident:
   110	            return None
   111	        try:
   112	            return port.backend_domain.devices[parent_devclass][
   113	                parent_ident
   114	            ]
   115	        except KeyError:
   116	            return qubes.device_protocol.UnknownDevice(
   117	                qubes.device_protocol.Port(
   118	                    port.backend_domain, parent_ident,
   119	                    devclass=parent_devclass
   120	                )
   121	            )
   122	    @property
   123	    def parent_device(self) -> Optional[qubes.device_protocol.DeviceInfo]:
   124	        """
   125	        The parent device, if any.
   126	        """
   127	        if self._parent is None:
   128	            self._parent = self._get_parent_device(self.port)
   129	        return self._parent
   130	
   131	    @property
   132	    def attachment(self):
   133	        if not self.backend_domain.is_running():
   134	            return None
   135	        untrusted_connected_to = self.backend_domain.untrusted_qdb.read(
   136	            self._qdb_path + "/connected-to"
   137	        )
   138	        if not untrusted_connected_to:
   139	            return None
   140	        if not connected_to_re.match(untrusted_connected_to):
   141	            self.backend_domain.log.warning(
   142	                f"Device {self.port_id} has invalid chars in connected-to "
   143	                "property"
   144	            )
   145	            return None
   146	        untrusted_connected_to = untrusted_connected_to.decode(
   147	            "ascii", errors="strict"
   148	        )
   149	        try:
   150	            connected_to = self.backend_domain.app.domains[
   151	                untrusted_connected_to
   152	            ]
   153	        except KeyError:
   154	            self.backend_domain.log.warning(
   155	                f"Device {self.port_id} has invalid VM name in connected-to "
   156	                f"property: {untrusted_connected_to}"
   157	            )
   158	            return None
   159	        return connected_to
   160	
   161	    @property
   162	    def formats(self):
   163	        if self._formats is None:
   164	            untrusted_formats = self.backend_domain.untrusted_qdb.multiread(
   165	                self._qdb_path + "/formats/"
   166	            )
   167	            formats = []
   168	            for _, untrusted_format in untrusted_formats.items():
   169	                untrusted_format = untrusted_format.decode("ascii", errors="strict")
   170	                if not format_re.match(untrusted_format):
   171	                    self.backend_domain.log.warning("Invalid format")
   172	                    continue
   173	                formats.append(untrusted_format)
   174	            self._formats = " ".join(formats)
   175	        return self._formats
   176	
   177	    @property
   178	    def data(self):
   179	        """Return extra attributes for serialization"""
   180	        return {
   181	            "formats": self.formats,
   182	        }
   183	
   184	    @data.setter
   185	    def data(self, data):
   186	        """Setter for 'data' attribute, to make DeviceInfo class happy"""
   187	        # not really used, but DeviceInfo constructor tries to set it,
   188	        # so accept (and ignore) empty value
   189	        if data == {}:
   190	            return
   191	        raise AttributeError("read-only attribute data")
   192	
   193	
   194	class QVCNotInstalled(QubesException):
   195	    pass
   196	
   197	
   198	@contextlib.contextmanager
   199	def allow_qrexec_call(service, arg, source, dest):
   200	    fname = f"/run/qubes/policy.d/10-qvc-{hash((service, arg, source, dest))}.policy"
```

## Other uses of format_re and _sanitize on main
```
8:import string
22:format_re = re.compile(r"\A^[1-9][0-9]{0,3}x[1-9][0-9]{0,3}x[1-9][0-9]{0,2}\Z")
85:    def _sanitize(
106:        parent_devclass, parent_ident = self._sanitize(
170:                if not format_re.match(untrusted_format):
338:                    if not format_re.match(value):
420:                    if not format_re.match(value):
```

## scripts/udev-handler on main (VM side that writes the parent)
```sh
     1	#!/bin/sh
     2	
     3	set -eu
     4	
     5	portid="dev-$(basename "${DEVPATH}")"
     6	
     7	if [ "$ACTION" = "remove" ]; then
     8	    # remove content and the entry itself
     9	    qubesdb-rm "/webcam-devices/$portid/" "/webcam-devices/$portid"
    10	    # trigger watch
    11	    qubesdb-write "/webcam-devices" ""
    12	    exit
    13	fi
    14	
    15	if [ "$ACTION" != "add" ] && [ "$ACTION" != "change" ]; then
    16	    echo "Unknown action '$ACTION'" >&2
    17	    exit 2
    18	fi
    19	
    20	if ! [ -e "/sys/$DEVPATH/device" ]; then
    21	    # ignore virtual devices created by QVC itself
    22	    if grep -q "^QVC -" "/sys/$DEVPATH/name"; then
    23	        exit
    24	    fi
    25	fi
    26	
    27	parent=
    28	
    29	# for now support only USB parent device
    30	if [ "${ID_BUS-}" = "usb" ]; then
    31	    parent_devpath=$(readlink -f "/sys/$DEVPATH/device")
    32	    parent_devid="${parent_devpath##*/}"
    33	    parent_devid="${parent_devid%%:*}"
    34	    parent="usb:$parent_devid"
    35	fi
    36	
    37	if [ -n "$parent" ]; then
    38	    qubesdb-write "/webcam-devices/$portid/parent" "$parent"
    39	fi
    40	if [ "$ACTION" = "add" ]; then
    41	    qubesdb-write "/webcam-devices/$portid/connected-to" ""
    42	fi
    43	python3 /usr/share/qubes-video-companion/sender/webcam_formats.py --portid="$portid" --device="$DEVNAME" publish
    44	
    45	# trigger watch
    46	qubesdb-write "/webcam-devices" ""
```

## qubes-core-admin qubes/ext/block.py lines 204-239 (upstream main 2f4ebb5d)
```python
    @property
    def parent_device(self) -> Optional[qubes.device_protocol.DeviceInfo]:
        """
        The parent device, if any.

        If the device is part of another device (e.g., it's a single
        partition of an usb stick), the parent device id should be here.
        """
        if self._parent is None:
            if not self.backend_domain or not self.backend_domain.is_running():
                return None
            untrusted_parent_info = self.backend_domain.untrusted_qdb.read(
                f"/qubes-block-devices/{self.port_id}/parent"
            )
            if untrusted_parent_info is None:
                return None
            # '4-4.1:1.0' -> parent_ident='4-4.1', interface_num='1.0'
            # 'sda' -> parent_ident='sda', interface_num=''
            parent_ident, sep, interface_num = self._sanitize(
                untrusted_parent_info
            ).partition(":")
            devclass = "usb" if sep == ":" else "block"
            if not parent_ident:
                return None
            try:
                self._parent = self.backend_domain.devices[devclass][
                    parent_ident
                ]
            except KeyError:
                self._parent = qubes.device_protocol.UnknownDevice(
                    qubes.device_protocol.Port(
                        self.backend_domain, parent_ident, devclass=devclass
                    )
                )
            self._interface_num = interface_num
        return self._parent
```

## qubes-core-admin qubes/devices.py DeviceCollection.__getitem__
```python
    def __getitem__(self, port_id):
        """Get device object with given port id.

        :returns: py:class:`DeviceInfo`

        If domain isn't running, it is impossible to check device validity,
        so return UnknownDevice object. Also do the same for non-existing
        devices - otherwise it will be impossible to detach already
        disconnected device.

        :raises AssertionError: when multiple devices with the same port_id are
        found
        """
        dev = self._vm.fire_event("device-get:" + self._bus, port_id=port_id)
        if dev:
            assert len(dev) == 1
            return dev[0]

        return UnknownDevice(Port(self._vm, port_id, devclass=self._bus))

```

## qubes-app-linux-usb-proxy qubesusbproxy/core3ext.py (upstream main e15ab90): USBDevice.parent_device and device-get:usb
```python
    @property
    def parent_device(self) -> Optional[DeviceInfo]:
        """
        The parent device, if any.

        A USB device has no parents.
        """
        return None
...
    @qubes.ext.handler("device-get:usb")
    def on_device_get_usb(self, vm, event, port_id):
        # pylint: disable=unused-argument
        if not vm.is_running():
            return

        if vm.untrusted_qdb.list(
            "/qubes-usb-devices/" + port_id.replace(".", "_")
        ):
            yield USBDevice(Port(vm, port_id, "usb"))

```

## Repository history of core3ext
```
4a1e540 Marek Marczykowski-Górecki 2025-11-19 Add format selection to qvm-device integration
dcd9cdc Marek Marczykowski-Górecki 2025-11-17 Implement base integration with qvm-device API
```

## The issue this fixes: QubesOS/qubes-issues#11381 (bug:low, P: minor; no maintainer comments). The PR has no review or comment.
