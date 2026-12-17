# FACTS: reply to ben-grande's review comment r4959889468 on QubesOS/qubes-app-linux-usb-proxy#65

Where it goes: inside his review thread on qubesusbproxy/core3ext.py, at the detach handler's `except subprocess.CalledProcessError` branch. Reader: ben-grande.
His comment is a link to his comment on the attach handler, which reads, verbatim: "Invalidate the cache in any exception that happens. `QubesVM.run_service` can raise `QubesVMNotRunningError` if domain is paused."

What changed (same commit, "q-dev: update the cache after attach or detach succeeds"):
- The detach handler sets the entry to "not attached" only after qubes.USBDetach succeeds. So any exception, a paused backend included, leaves the device listed as attached.
- Test: test_033 covers a failed detach, with exit 1 and with a paused backend.
- Live on bare-metal Qubes OS 4.3.2: with the PR head before this change, a detach from a paused backend failed and hid the device, which was still attached. After unpausing, detach was refused as not attached. With this revision, the device stays listed and detach works after unpausing.
- Proof page: PROOF_URL

Length: answer first, one to three short sentences, then the proof link. One reference, no recap of the other threads, no account of the other changes.
The lane adds the disclosure line after the text; don't write one.
