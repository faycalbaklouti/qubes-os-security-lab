`qvm-usb detach` failed because the cached attachment list named the frontend qube as the backend. A failed attach left the device listed as attached. A failed detach hid a still-attached device.

This restores fbe494a (reverted in 9d4e53d) with two fixes. The listed device now names the backend from the cache. dom0 sends the detach request there and reads the description from its QubesDB. The attach and detach handlers update the cache before calling qrexec. If the service exits with an error, they now restore the entry in the same port map.

[collapsed: Testing and verification]

[collapsed: Cache restored without fixes (76f979f)]

[collapsed: With this PR]

[collapsed: Unit tests]

Related to QubesOS/qubes-issues#11379

Written with AI assistance: Claude Opus 5.5 wrote and tested the fixes on Qubes OS, Claude Fable 5.1 drafted this text, and GPT 6.3 Astra reviewed both, with nothing checked by hand.
