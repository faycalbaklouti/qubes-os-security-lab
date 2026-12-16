A qube can stop `qvm-start-daemon` in dom0 with one `qubes.FeaturesRequest` call. Qubes started after that get no GUI daemon.

`admin.Events` forwards the internal `features-request` event with all requested features in one field. If that field exceeds the qubesadmin event listener's 64 KiB limit, the listener exits with `LimitOverrunError`.

The event is for qubesd extensions, which still receive it. The existing `admin.Events` filter now excludes it alongside `domain-is-fully-usable`.

`admin.Events` clients will no longer receive `features-request` events. I found no code that listens for it in qubes-core-admin-client, qubes-desktop-linux-manager, qubes-manager or qubes-gui-daemon.

Qubes OS 4.3 is affected too. The fix commit cherry-picks cleanly onto release4.3.

<details><summary><strong>Testing and verification</strong></summary>

I tested Qubes OS 4.3.2 with stock qubes-core-dom0 4.3.53, then with the same version rebuilt with this change. In each case a qube sent one features request with 24 values of 3000 bytes. On the stock package, `qvm-start-daemon` and a second `admin.Events` listener in dom0 both exited with `LimitOverrunError`. With the change, both kept running. qubesd's own features-request handler still ran, and a qube started afterwards got "Starting GUI" from `qvm-start-daemon`.

The new unit test fails without the fix and passes with it, including after merging the branch into current main. CI's commands failed the same tests on main and each commit.

That dom0 had no monitor, so `qvm-start-daemon` ran against a VNC display for the one test qube, and I didn't run the `qui-*` widgets. The logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b9992e0f1a5119f676c7867eb9b2ed9a76ee214/proofs/QubesOS__qubes-core-admin__features-request-events/README.md) and the [commit checks page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1022-commits/README.md).

</details>

<details><summary>Stock 4.3.53: the features request, then a qube restarted</summary>

```text
### [stock] clients after normal use
qvm-start-daemon (115744): EXITED
admin.Events listener (115747): EXITED
[...]
### [stock] qvm-start-daemon log
[...]
asyncio.exceptions.LimitOverrunError: Separator is found, but chunk is longer than limit
```

</details>

<details><summary>With this change: the same request, then a qube restarted</summary>

```text
### [core-fix] clients after normal use
qvm-start-daemon (116673): RUNNING
admin.Events listener (116676): RUNNING

### [core-fix] qvm-start-daemon log
test-qube: Starting GUI
```

</details>

<details><summary>Unit test test_278_events_skip_features_request</summary>

```text
main's code with the final test:
1 failed, 303 deselected, 1 warning in 0.73s
the final tree:
1 passed, 303 deselected, 1 warning in 0.58s
the final tree with the fix commit reverted:
1 failed, 303 deselected, 1 warning in 0.54s
```

</details>

Written with AI assistance: AI models found the bug in a code audit, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
