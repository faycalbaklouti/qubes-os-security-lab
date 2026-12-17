# FACTS: reply to ben-grande's review comment r4959935515 on QubesOS/qubes-app-linux-usb-proxy#65

Where it goes: inside his review thread on qubesusbproxy/core3ext.py, at the old "update the cache before the call, to avoid sending duplicated events" lines of the attach handler. Reader: ben-grande.
His comment, verbatim: "I don't like that the cache changed before the attach/detach is really made. Can you avoid the duplicated events?"

What changed (first commit, "q-dev: update the cache after attach or detach succeeds"):
- Yes. The cache now changes only after the call succeeds.
- While a call runs, the QubesDB watch keeps that port's cached value. So it sends no attach or detach event for that port, and the caller of the handler sends the only one.
- When the call ends, changes held back meanwhile go through the usual comparison. Examples: a device that a failed detach still disconnected, or one that was unplugged during the call.
- A second attach or detach of the same port is refused while one runs, so two calls can't share the hold.
- Why the hold is needed: the backend writes connected-to to QubesDB before qubes.USBAttach in the frontend exits, so the watch usually runs during the call.
- Live on bare-metal Qubes OS 4.3.2, 5 attach and detach cycles: the frontend got 5 device-attach and 5 device-detach events. The same branch without the hold gave 10 device-attach events.
- Tests: test_034 to test_037 in TC_30_USBProxy_core3.
- Proof page: PROOF_URL

Length: answer first, one to three short sentences, then the proof link. One reference, no recap of the other threads, no account of the other changes.
The lane adds the disclosure line after the text; don't write one.
