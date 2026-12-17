This restores fbe494a, reverted by 9d4e53d, with two fixes.

Each cached Port named the frontend as its backend. So `qvm-usb detach` looked for the device in the frontend and failed, and dom0 read the device description from the frontend's QubesDB. This is QubesOS/qubes-issues#11379.

The attach and detach handlers updated the cache before calling qrexec to prevent duplicate events from the QubesDB watch. Failed calls left incorrect entries visible in the listing:

- If an attach to a paused qube fails, the device is listed as attached anyway. After unpausing, attach is refused as "already attached".
- If a detach from a paused backend fails, the device is still attached but no longer listed. After unpausing, detach is refused as "not attached".

- Update the cache only after attach or detach succeeds. During the call, the QubesDB watch defers changes to that port so only the caller reports the attach or detach. After the call, the usual comparison reports a detach once even if the call failed after detaching the device. Concurrent attaches or detaches on the same port are refused.
- Restore fbe494a with the correct backend in the listed Port, in one commit so it can be reverted separately.
- Add tests for cached attachment listings to TC_30_USBProxy_core3.

[collapsed: Testing and verification]

[collapsed: PR head before this revision (227e4ad)]

[collapsed: This branch]

[collapsed: Unit tests]

Related to QubesOS/qubes-issues#11379

Written with AI assistance: Claude Opus 5.5 wrote the code and this text and ran the tests on Qubes OS, and GPT 6.3 Astra reviewed both, with nothing checked by hand.
