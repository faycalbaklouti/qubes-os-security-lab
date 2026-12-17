# ben-grande's review of QubesOS/qubes-app-linux-usb-proxy#65, 17 Dec 2026 (verbatim)

Review 6388377284 body (09:30 UTC): "I have reviewed the commits. It is fine to squash the first and second commits together, so if something happens, Marek has to revert a single commit."

r4959885534 on qubesusbproxy/core3ext.py line 717 (commit 1408a04, attach handler, the except CalledProcessError branch): "Invalidate the cache in any exception that happens. `QubesVM.run_service` can raise `QubesVMNotRunningError` if domain is paused."

r4959889468 on line 756 (detach handler): link to r4959885534 (same comment).

r4959935515 on line 698 (the "update the cache before the call, to avoid sending duplicated events" lines): "I don't like that the cache changed before the attach/detach is really made. Can you avoid the duplicated events?"

Earlier: ben's review 6376499969 (16 Dec) said it is fine to continue on #65; marmarek (16 Dec) offered #65 as the fix if ben wants to restore the cache.
