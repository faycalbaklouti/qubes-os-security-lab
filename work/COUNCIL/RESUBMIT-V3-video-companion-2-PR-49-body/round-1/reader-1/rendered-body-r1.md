A webcam qube can make `qvm-device webcam list` in dom0 fail with "Failed to list 'webcam' devices" by publishing a malformed webcam entry in its own QubesDB. The udev handler never writes such entries, so this normally requires a broken or compromised webcam qube. Until the entry is removed, dom0 can't list that qube's webcams. Three values do it: a parent pointing to the webcam itself, a parent without a colon, and a format with non-ASCII bytes. Each logs an unhandled exception in qubesd's journal.

A parent must now fully match a USB port name, such as `usb:2-1`, before it is decoded. Invalid parents are treated like empty ones: the webcam is listed without parent details. The udev handler publishes only USB parents, and a USB device has no parent, so the lookup can't recurse. The length bounds keep the USB extension's QubesDB path below 64 bytes.  Bad parents are ignored silently to avoid repeated warnings during a listing.

Formats are decoded with `errors="replace"`. Non-ASCII formats now trigger the existing "Invalid format" warning. Valid formats stay listed. 

[collapsed: Testing and verification]

[collapsed: main]

[collapsed: This branch]

[collapsed: The new test, in-process]

Fixes QubesOS/qubes-issues#11381

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and the CI lint in containers, with nothing checked by hand.
