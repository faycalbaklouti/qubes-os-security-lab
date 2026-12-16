No, `domain-delete` doesn't need handling. qubesd removes only halted qubes, so `domain-shutdown` always runs first. It empties the backend's dict or resets entries pointing to the frontend to `None`. A qubesd restart rebuilds the cache on `domain-load`, and plug, unplug and port reuse come through `domain-qdb-change`.

`on_device_attach_usb` and `on_device_detach_usb` update the cache before calling qrexec and never undo the change on failure. A failed attach, for example when qubes-usb-proxy is missing, leaves the device listed as attached. A failed detach hides a device that is still attached, so a second `qvm-usb detach` is refused as "not connected". I've fixed both on a branch for this PR. test_031 to test_033 in TC_30_USBProxy_core3 fail on the reverted cache code and pass with the fixes. Logs: PROOF_URL

Written with AI assistance (cache review and tests by Claude Opus 5.5, reply drafted by Claude Opus 5.5, checked by GPT 6.3 Astra).
