A non-hex character in an interface code reported by a USB qube breaks USB device listing in dom0. Every qube with a USB assignment from that backend also fails to start. Both failures persist until the USB qube writes a valid value or restarts.

Interface codes other than six lower-case hex digits now become unknown (`?******`). The device remains listed with its valid interfaces, and the qube starts.

Catching `ProtocolError` as suggested in the issue also handles non-hex values but misses length errors. Today an over-long value makes the client print "Invalid length of interfaces" and lose the device's vendor and product names. Short and upper-case codes, currently padded or accepted, also become unknown. The agent never writes them.

[collapsed: Testing and verification]

[collapsed: Stock qubes-usb-proxy-dom0 4.3.6]

[collapsed: With this change]

[collapsed: Unit test]

Fixes QubesOS/qubes-issues#11339

Written with AI assistance: AI models reproduced the bug, wrote the fix, test and text, and ran the tests, with nothing checked by hand.
