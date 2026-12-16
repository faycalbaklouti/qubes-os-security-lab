qubesd can't create a disposable when its template has a `created-by-*` tag naming a removed qube. It fails with `KeyError`, and the tools print "Got empty response from qubesd". `qvm-backup-restore --paranoid-mode` leaves such a tag behind when the restore disposable is removed. Setting that tag with `admin.vm.tag.Set` also fails (QubesOS/qubes-issues#9256).

A new disposable copies its template's tags. When a `created-by-*` tag is added, the admin and gui extensions look up the creator to apply its features. The lookup fails if the creator is gone. Both handlers now apply the creator's features only if it exists. Disposables still copy the tag.

The commit doesn't cherry-pick onto release4.3 because the surrounding lines differ.

[collapsed: Testing and verification]

[collapsed: Stock 4.3.53: a disposable of the restored disposable template]

[collapsed: With this change: the same]

[collapsed: Unit tests test_563 and test_644 in qubes/tests/api_admin.py]

Fixes QubesOS/qubes-issues#8618
Fixes QubesOS/qubes-issues#9963
Fixes QubesOS/qubes-issues#9256

Written with AI assistance: users reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
