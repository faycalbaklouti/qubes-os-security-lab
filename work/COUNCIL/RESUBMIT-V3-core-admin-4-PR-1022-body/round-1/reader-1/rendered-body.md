A qube can stop `qvm-start-daemon` in dom0 with one `qubes.FeaturesRequest` call. Qubes started after that get no GUI daemon.

`admin.Events` forwards the internal `features-request` event with all requested features in one field. If that field exceeds the qubesadmin event listener's 64 KiB limit, the listener exits with `LimitOverrunError`.

The event is for qubesd extensions, which still receive it. The existing `admin.Events` filter now excludes it alongside `domain-is-fully-usable`.

`admin.Events` clients will no longer receive `features-request` events. I found no code that listens for it in qubes-core-admin-client, qubes-desktop-linux-manager, qubes-manager or qubes-gui-daemon.

Qubes OS 4.3 is affected too. The fix commit cherry-picks cleanly onto release4.3.

[collapsed: Testing and verification]

[collapsed: Stock 4.3.53: the features request, then a qube restarted]

[collapsed: With this change: the same request, then a qube restarted]

[collapsed: Unit test test_278_events_skip_features_request]

Written with AI assistance: AI models found the bug in a code audit, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
