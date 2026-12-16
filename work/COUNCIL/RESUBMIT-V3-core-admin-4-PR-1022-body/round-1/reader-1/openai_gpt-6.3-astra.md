1. A qube can stop the daemon that starts GUI daemons for other qubes by sending an oversized features request. The fix keeps the request inside qubesd instead of forwarding it to external event listeners.

2. A single request can make `qvm-start-daemon` exit in dom0. Users then get no GUI daemon for any qube they start afterward. Qubes OS 4.3 is also affected.

3. The existing `admin.Events` filter excludes `features-request`. Extensions inside qubesd still receive it.

4. The event is intended for qubesd extensions. Filtering it avoids exceeding the external listener’s 64 KiB limit, and the author found no consumers in the four client repositories checked.

5. Is `features-request` part of the documented `admin.Events` API? Could third-party clients rely on it? I’d also check that extensions still process ordinary feature requests and that the GUI daemon starts for another qube after the oversized request.

6. I skimmed these sentences:
   - “`admin.Events` clients will no longer receive `features-request` events.”
   - “The fix commit cherry-picks cleanly onto release4.3.”
   - “Written with AI assistance: AI models found the bug in a code audit, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I’d want to see that the same request stops the daemon before the fix and leaves it running afterward, and that a subsequently started qube actually gets its GUI daemon.
