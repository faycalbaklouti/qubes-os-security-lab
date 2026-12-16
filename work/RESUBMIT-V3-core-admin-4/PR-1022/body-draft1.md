A qube can stop `qvm-start-daemon` in dom0 with one `qubes.FeaturesRequest` call. Qubes started after that get no GUI daemon.

This happens because `admin.Events` forwards the internal `features-request` event and sends the features the qube requested as one field. That field can be larger than the 64 KiB limit of the event listener in qubesadmin. When it is, the listener exits with `LimitOverrunError`.

The event is meant for qubesd extensions. This change keeps it out of `admin.Events` by adding it to the filter that already holds `domain-is-fully-usable`. qubesd's own extensions still get it.

Clients of `admin.Events` will no longer see any `features-request` event. I found no code that listens for it in qubes-core-admin-client, qubes-desktop-linux-manager, qubes-manager or qubes-gui-daemon.

Qubes OS 4.3 is affected too. The fix commit cherry-picks onto release4.3 without a conflict.

<details><summary><strong>Testing and verification</strong></summary>

I ran the live test on Qubes OS 4.3.2, first with the stock qubes-core-dom0 4.3.53 and then with the same version rebuilt with this change. In each case a qube sent one features request with 24 values of 3000 bytes. On the stock package, `qvm-start-daemon` and a second `admin.Events` listener in dom0 both exited with `LimitOverrunError`. With the change, both kept running. qubesd's own features-request handler still ran, and a qube started afterwards got "Starting GUI" from `qvm-start-daemon`.

The new unit test fails without the fix and passes with it. It also passes on the branch merged into current main. CI's commands on main and on each commit gave the same failing tests as main.

That dom0 had no monitor, so `qvm-start-daemon` ran against a VNC display for the one test qube, and I didn't run the `qui-*` widgets. The logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b9992e0f1a5119f676c7867eb9b2ed9a76ee214/proofs/QubesOS__qubes-core-admin__features-request-events/README.md) and the [commit checks page](PROOF_URL).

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
e2e-u5v-atk: Starting GUI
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
