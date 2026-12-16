# Tracker note (not for submission): qvm-appmenus `appicons_create()` races on `os.makedirs`

Seen in the end-to-end run for QubesOS/qubes-desktop-linux-common#83 on 2026-12-16 (bare-metal Qubes OS 4.3.2, dom0 as
GUI qube, packages built from `main` 992d022c). It happens on `main` too, and the #83 change doesn't touch this path.

What happens: when a named disposable is created and started, the qubesd appmenus extension asks for two menu updates
for it close together (journal: two `Updating appmenus for 'e2e-rv3dlc-nd' in 'dom0'` lines before
`Starting qube e2e-rv3dlc-nd` at 05:04:33). Both `qvm-appmenus --update` runs reach `appicons_create()`. The first creates `apps.icons`, and the second
fails in `os.makedirs(dstdir)` with `FileExistsError: [Errno 17] File exists: '.../e2e-rv3dlc-nd/apps.icons'`. qubesd
logs `ERROR: Failed to update appmenus for 'e2e-rv3dlc-nd' in 'dom0'` with the traceback. The qube still gets its 5
menu files from the other run, so no user-visible effect was seen.

Arms: in `main` and in the #83 revision it failed once each. In `main` again it didn't fail (timing).
Evidence: proof folder `e2e/journal-errors.txt` and `e2e/run-pr83.log` (proofs/QubesOS__qubes-desktop-linux-common__83-revision).

The likely fix is `os.makedirs(dstdir, exist_ok=True)` (or the same check other create functions use) in
`appicons_create()`. Not tested. No user report is known: a non-security bug found by testing stays in the tracker.
