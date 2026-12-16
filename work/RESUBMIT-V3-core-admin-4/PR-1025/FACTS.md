# Facts for the description of QubesOS/qubes-core-admin#1025

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026, after the shape round said `ship` for the final tree 5faa4510 (two commits on main a9419362: the fix, then its tests). Sources: the final diff, the live run of 14 Dec (LIVE_URL below) and this lane's runs of CI's commands (PROOF_URL).

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (new: the fix commit's subject plus the tag; the old title named a second change that is no longer in the PR): `Tolerate created-by-* tags naming removed qubes [bug:mid]`

Kind: `bug` (user reports; no security claim).

## What breaks and why (V)

1. qubesd can't create a disposable from a disposable template that carries a `created-by-*` tag naming a removed qube. It fails with `KeyError`, and the tools print "Got empty response from qubesd".
2. A restore with `qvm-backup-restore --paranoid-mode` leaves such a tag, because the disposable that restores the qubes is removed afterwards. `admin.vm.tag.Set` fails the same way for such a tag (QubesOS/qubes-issues#9256).
3. Cause: a new disposable copies its template's tags. When a `created-by-*` tag is added, the admin and gui extensions look the creator up to apply its features, and that lookup raises `KeyError` once the creator is gone.
4. Change: both handlers skip the creator's features when the creator doesn't exist. Disposables still copy the tag, and both handlers still apply the creator's features while that qube exists.
5. The commit doesn't cherry-pick onto release4.3 (the lines around the change differ there); the live test used a backport with the same code lines.

## Testing and verification (T: these five short sentences, close to this wording; no semicolons)

6. The live test ran on Qubes OS 4.3.2 with the stock qubes-core-dom0 4.3.53, the same version rebuilt with this change, and stock again, on a disposable template restored with `qvm-backup-restore --paranoid-mode`.
7. On the stock package `qvm-create --class DispVM`, `qvm-run --dispvm`, `admin.vm.CreateDisposable` and adding the tag with `qvm-tags` all failed with an empty response, and with the change all four worked.
8. A creator that exists still passed on its `tag-created-vm-with` and `set-created-guivm` features, ordinary tags and disposables of the default disposable template worked on both packages.
9. The two new unit tests fail without the fix and pass with it, also on the branch merged into current main, and CI's commands on main and on each commit gave the same failing tests as main.
10. The rebuilt package carried a backport to 4.3.53 with the same code lines, Qubes OS 4.2 wasn't tested, and the logs are on the [live test page](LIVE_URL) and the [commit checks page](PROOF_URL).

LIVE_URL is https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/README.md (write it as this full URL). PROOF_URL stays as the literal word PROOF_URL; the publisher replaces it.

## Decisive lines (F: one plain fold each, the lines verbatim)

11. Fold "Stock 4.3.53: a disposable of the restored disposable template":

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

12. Fold "With this change: the same":

```text
### 2026-12-14T15:31:33Z $ qvm-create --class DispVM --template office-dvm --label red named-disp
### exit=0
[...]
### 2026-12-14T15:31:46Z $ timeout 600 qvm-run -p --no-gui --dispvm=office-dvm echo ok
ok
### exit=0
```

13. Fold "Unit tests test_563 and test_644 in qubes/tests/api_admin.py":

```text
main's code with the final tests:
2 failed, 304 deselected, 1 warning in 1.33s
the final tree:
2 passed, 304 deselected, 1 warning in 0.57s
the final tree with the fix commit reverted:
2 failed, 304 deselected, 1 warning in 1.24s
```

## Trailer (last lines, in this order)

14. `Fixes QubesOS/qubes-issues#8618`
15. `Fixes QubesOS/qubes-issues#9963`
16. `Fixes QubesOS/qubes-issues#9256`
17. Don't write an AI disclosure or a model list; the disclosure sentence is added after the text is written.

## Leave out (X)

- The dropped second commit (disposables no longer copying `created-by-*` tags) beyond fact 4's present-tense sentence; the PR's history.
- Lab, host, lane and model names; that the test system was nested; KSM.
