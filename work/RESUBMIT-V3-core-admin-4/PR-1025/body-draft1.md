qubesd can't create a disposable from a disposable template that carries a `created-by-*` tag naming a removed qube. It fails with `KeyError`, and the tools print "Got empty response from qubesd". A restore with `qvm-backup-restore --paranoid-mode` leaves such a tag behind, because the disposable that restores the qubes is removed afterwards. `admin.vm.tag.Set` fails the same way for such a tag (QubesOS/qubes-issues#9256).

A new disposable copies its template's tags. When a `created-by-*` tag is added, the admin and gui extensions look up the creator to apply its features. That lookup raises `KeyError` once the creator is gone. With this change, both handlers skip the creator's features when the creator doesn't exist. Disposables still copy the tag, and both handlers still apply the creator's features while that qube exists.

The commit doesn't cherry-pick onto release4.3, because the lines around the change differ there.

<details><summary><strong>Testing and verification</strong></summary>

I ran the live test on Qubes OS 4.3.2 with the stock qubes-core-dom0 4.3.53, then the same version rebuilt with this change, then stock again. The test used a disposable template restored with `qvm-backup-restore --paranoid-mode`. On the stock package, `qvm-create --class DispVM`, `qvm-run --dispvm`, `admin.vm.CreateDisposable` and adding the tag with `qvm-tags` all failed with an empty response, and with the change all four worked. A creator that exists still passed on its `tag-created-vm-with` and `set-created-guivm` features, and ordinary tags and disposables of the default disposable template worked on both packages. The two new unit tests fail without the fix and pass with it, also with the branch merged into current main, and CI's commands gave the same failing tests on each commit as on main. The rebuilt package carried a backport to 4.3.53 with the same code lines, I didn't test Qubes OS 4.2, and the logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/README.md) and the [commit checks page](PROOF_URL).

</details>

<details><summary>Stock 4.3.53: a disposable of the restored disposable template</summary>

```text
### 2026-12-14T14:59:44Z $ qvm-create --class DispVM --template office-dvm --label red named-disp
app: Error creating VM: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=1
[...]
2026-12-14T14:59:44+00:00 dom0 qubesd[2695]: KeyError: 'disp-backup-restore'
[...]
### 2026-12-14T14:59:47Z $ timeout 600 qvm-run -p --no-gui --dispvm=office-dvm echo ok
@dispvm:office-dvm: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=255
```

</details>

<details><summary>With this change: the same</summary>

```text
### 2026-12-14T15:31:33Z $ qvm-create --class DispVM --template office-dvm --label red named-disp
### exit=0
[...]
### 2026-12-14T15:31:46Z $ timeout 600 qvm-run -p --no-gui --dispvm=office-dvm echo ok
ok
### exit=0
```

</details>

<details><summary>Unit tests test_563 and test_644 in qubes/tests/api_admin.py</summary>

```text
main's code with the final tests:
2 failed, 304 deselected, 1 warning in 1.33s
the final tree:
2 passed, 304 deselected, 1 warning in 0.57s
the final tree with the fix commit reverted:
2 failed, 304 deselected, 1 warning in 1.24s
```

</details>

Fixes QubesOS/qubes-issues#8618
Fixes QubesOS/qubes-issues#9963
Fixes QubesOS/qubes-issues#9256
