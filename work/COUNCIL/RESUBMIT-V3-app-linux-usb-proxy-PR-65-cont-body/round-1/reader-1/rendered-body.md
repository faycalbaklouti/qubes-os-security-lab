Restore fbe494a "Query attachments from cache" (reverted on main in 9d4e53d) with two fixes, as agreed with ben-grande.

With the cache commit alone, `qvm-usb detach` failed because the listed device named the frontend qube as its backend. A failed attach left the device listed as attached. A failed detach hid the still-attached device, preventing another detach.

The listed device now uses the cache entry's backend qube for detach and reads its description from that qube's QubesDB. The attach and detach handlers update the cache before calling qrexec and now restore the entry in the same port map if the call fails.

I see no other gaps: domain-shutdown clears entries before deletion, domain-load rebuilds the cache after a qubesd restart, and QubesDB reports plug, unplug and port reuse.

[collapsed: Testing and verification]

[collapsed: Cache restored without fixes (76f979f)]

[collapsed: With this PR]

[collapsed: Unit tests]

Related to QubesOS/qubes-issues#11379

Written with AI assistance: Claude Opus 5.5 reviewed the cache code, wrote the two fixes and the tests and ran them in unit tests and on bare-metal Qubes OS 4.3.2, Claude Fable 5.1 wrote this text, and GPT 6.3 Astra reviewed the code and the text, with nothing checked by hand.
