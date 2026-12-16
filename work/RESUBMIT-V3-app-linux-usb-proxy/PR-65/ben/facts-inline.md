Reply in a PR review thread on QubesOS/qubes-app-linux-usb-proxy#65, answering ben-grande (maintainer, author of the cache commit fbe494a "Query attachments from cache"). His comment on on_device_list_attached: "So we are missing a `domain-delete` handling for dropping the device from the cache? `domain-delete` and maybe other events also."

Facts (all verified from the code and tests):
- No domain-delete handling is needed. qubesd removes only a halted qube (VMCollection.__delitem__ in qubes-core-admin raises QubesVMNotHaltedError before firing domain-delete), so domain-shutdown always runs first.
- domain-shutdown already clears both sides: for a backend, device_list_change(self, {}, ...) empties its cache entry; for a frontend, detach_attached_devices_on_shutdown sets its entries to None. A deleted backend leaves only an empty dict under its name.
- A qubesd restart rebuilds the cache on domain-load; plug, unplug and port reuse come through domain-qdb-change. Those are covered.
- What the cache code does miss: on_device_attach_usb and on_device_detach_usb update the cache before the qrexec call and never undo it when the call fails. With attachments listed from the cache, a failed attach (for example to a qube without qubes-usb-proxy) leaves the device listed as attached to that qube, and a failed detach hides a device that is still attached, so a second qvm-usb detach is refused as "not connected". This comes on top of the frontend-in-Port bug this PR fixed.
- Three tests in TC_30_USBProxy_core3 (test_031 detach from backend, test_032 failed attach, test_033 failed detach) fail on the reverted cache code and pass with the fixes. Logs: PROOF_URL

Keep it to a short answer for a maintainer who knows this code: the answer first, then what is missing, then the proof link. No greeting, no recap, no bullet list with bold labels. Do not add a disclosure line; it is added afterwards.
