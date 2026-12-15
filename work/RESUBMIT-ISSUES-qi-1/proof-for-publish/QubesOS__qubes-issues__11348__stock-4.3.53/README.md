# Unnamed disposables left behind after a failed start (Qubes OS 4.3)

This is the run behind [QubesOS/qubes-issues#11348](https://github.com/QubesOS/qubes-issues/issues/11348). The fix, [QubesOS/qubes-core-admin#1005](https://github.com/QubesOS/qubes-core-admin/pull/1005), is merged into `release4.3`.

With the stock package `qubes-core-dom0-4.3.53-1.fc41` in dom0, two failed starts of a disposable left two halted disposables. One of them still had `auto_cleanup` on and an entry in `qubes.xml`. `qvm-volume list` still listed its private, root and volatile volumes, but `lvs` found none of them, and its directory was empty. Removing both with `qvm-remove -f` worked.

The commands ran once, on 14 Dec 2026, from a script run as the dom0 user of Qubes OS 4.3.2 in a virtual machine. Only `lvs` ran through `sudo`. KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0) and on in the host below it. Nothing here depends on memory sharing. [run.txt](run.txt) is the complete output.

Models used: run by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2.
