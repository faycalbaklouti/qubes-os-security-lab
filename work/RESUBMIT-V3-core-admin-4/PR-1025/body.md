qubesd can't create a disposable when its template has a `created-by-*` tag naming a removed qube. It fails with `KeyError`, and the tools print "Got empty response from qubesd". `qvm-backup-restore --paranoid-mode` leaves such a tag behind when the restore disposable is removed. Setting that tag with `admin.vm.tag.Set` also fails (QubesOS/qubes-issues#9256).

A new disposable copies its template's tags. When a `created-by-*` tag is added, the admin and gui extensions look up the creator to apply its features. The lookup fails if the creator is gone. Both handlers now apply the creator's features only if it exists. Disposables still copy the tag.

The commit doesn't cherry-pick onto release4.3 because the surrounding lines differ.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with stock qubes-core-dom0 4.3.53, then a patched rebuild, then stock again. The test used a disposable template restored with `qvm-backup-restore --paranoid-mode`. On stock, `qvm-create --class DispVM` and `qvm-run --dispvm` returned empty responses. So did `admin.vm.CreateDisposable` and adding the tag with `qvm-tags`. All four worked with the fix. An existing creator still passed on `tag-created-vm-with` and `set-created-guivm`. Ordinary tags and disposables from the default template worked on both packages. Both new unit tests fail without the fix and pass with it, including after merging into current main. CI's commands showed the same failures on each commit as on main. The 4.3.53 backport used the same code lines. I didn't test Qubes OS 4.2. Logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/README.md) and the [commit checks page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1025-commits/README.md).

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

Written with AI assistance: users reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
