# FACTS: reply to ben-grande's review comment r4959885534 on QubesOS/qubes-app-linux-usb-proxy#65

Where it goes: inside his review thread on qubesusbproxy/core3ext.py, at the attach handler's `except subprocess.CalledProcessError` branch. Reader: ben-grande.
His comment, verbatim: "Invalidate the cache in any exception that happens. `QubesVM.run_service` can raise `QubesVMNotRunningError` if domain is paused."

What changed (first commit of the PR now, "q-dev: update the cache after attach or detach succeeds"):
- The attach handler no longer changes the cache before calling qubes.USBAttach. It sets the entry only after the call succeeds. So any exception, QubesVMNotRunningError for a paused qube included, leaves the cache as it was. The except-branch undo that his comment was on is gone.
- If QubesDB showed a change of that port during a call that then failed, that change goes through the usual comparison when the call ends. The cache then matches QubesDB.
- Test: test_032 covers a failed attach, with exit code 127 and with a paused qube.
- Live on bare-metal Qubes OS 4.3.2: with the PR head before this change, an attach to a paused qube failed but listed the device as attached, and after unpausing, attach was refused as already attached. With this revision, the failed attach is not listed and attach works after unpausing.
- Proof page: PROOF_URL

Length: answer first, one to three short sentences, then the proof link. One reference, no recap of the other threads, no account of the other changes.
The lane adds the disclosure line after the text; don't write one.
