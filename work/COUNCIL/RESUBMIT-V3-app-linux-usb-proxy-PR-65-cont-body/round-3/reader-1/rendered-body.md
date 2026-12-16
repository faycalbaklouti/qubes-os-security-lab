`qvm-usb detach` failed because the cached attachment list named the frontend qube as the backend. A failed attach left the device listed as attached. A failed detach hid a still-attached device.

The first commit reverts 9d4e53d to restore fbe494a unchanged. Two fixes follow. The device now lists the cached backend, where dom0 sends the detach request and reads the description from QubesDB. The attach and detach handlers update the cache before calling qrexec and now restore the entry in the same port map if the service fails.

[collapsed: Testing and verification]

[collapsed: Cache restored without fixes (first commit only)]

[collapsed: With this PR]

[collapsed: Unit tests]

Related to QubesOS/qubes-issues#11379

Written with AI assistance: Claude Opus 5.5 wrote and tested the fixes on Qubes OS, Claude Fable 5.1 drafted this text, and GPT 6.3 Astra reviewed both, with nothing checked by hand.
